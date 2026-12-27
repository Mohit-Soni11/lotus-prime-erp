import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../../../../../config/app_config.dart';
import '../domain/backup_record.dart';
import 'backup_file_safety.dart';
import 'backup_cipher.dart';
import 'backup_locations.dart';
import 'backup_store.dart';
import 'backup_media_inventory.dart';
import 'backup_movement.dart';
import 'backup_archive_validator.dart';
import 'backup_database_snapshot.dart';
import 'backup_issued_document_inventory.dart';
export 'backup_archive_validator.dart' show VerifiedBackup;

class BackupArchiveService {
  const BackupArchiveService(this.locations, {this.key});
  final String? key;
  final BackupLocations locations;
  static const maxFiles = BackupArchiveValidator.maxFiles;
  static const maxBytes = BackupArchiveValidator.maxBytes;

  /// Capture once for either an independent archive or an incremental upload.
  Future<Map<String, dynamic>> capturePayload(Directory workspace,
      Map<String, Object> preferences, String id, DateTime at) async {
    await BackupDatabaseSnapshot.capture(locations, workspace);
    for (final resource in locations.resources.where((r) => !r.isDatabase)) {
      await copyBackupTree(
          resource.path, p.join(workspace.path, 'payload', resource.id));
    }
    final missingIssuedDocuments = await const BackupIssuedDocumentInventory()
        .capture(locations, workspace);
    await writeBackupJson(
        File(p.join(workspace.path, 'preferences.json')), preferences);
    final media = BackupMediaInventory();
    await media.capture(locations, workspace, preferences);
    final files = <Map<String, dynamic>>[];
    var total = 0;
    await for (final entity
        in workspace.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final name = p
          .relative(entity.path, from: workspace.path)
          .replaceAll(p.separator, '/');
      validateArchivePath(name);
      final size = await entity.length();
      total += size;
      if (total > maxBytes || files.length >= maxFiles) {
        throw StateError('The backup exceeds the supported archive size.');
      }
      files.add(
          {'path': name, 'size': size, 'sha256': await backupFileHash(entity)});
    }
    final manifest = {
      'format': 'lotus-erp-backup',
      'version': 1,
      'id': id,
      'createdAt': at.toIso8601String(),
      'appVersion': AppConfig.semanticVersion,
      'externalMedia': media.external,
      'missingMedia': media.missing.toList(),
      'missingIssuedDocuments': missingIssuedDocuments,
      'roots': {
        for (final resource in locations.resources) resource.id: resource.path
      },
      'schemas': {
        for (final resource in locations.resources.where((r) => r.isDatabase))
          resource.id: BackupDatabaseSnapshot.version(File(p.join(
              workspace.path, 'payload', resource.id, 'database.sqlite')))
      },
      'files': files
    };
    return manifest;
  }

  Future<BackupRecord> create(String folder, Map<String, Object> preferences,
      {BackupRecord? previous, BackupRecord? verifiedDrive}) async {
    locations.validateDestination(folder);
    await requireNoLinks(folder);
    final id = const Uuid().v4();
    final at = DateTime.now().toUtc();
    final workspace = Directory(p.join(locations.work.path, 'create-$id'));
    final name =
        'Lotus-ERP-${at.toIso8601String().replaceAll(':', '-')}-$id.lotusbackup';
    final output = File(p.join(folder, name));
    final pending = File('${output.path}.pending');
    final zip = key == null ? pending : File('${workspace.path}.zip');
    await workspace.create(recursive: true);
    try {
      final manifest = await capturePayload(workspace, preferences, id, at);
      final digest = contentIdentity(manifest, key ?? 'local');
      if (verifiedDrive?.driveId != null &&
          verifiedDrive?.contentId == digest) {
        return verifiedDrive!;
      }
      if (previous != null &&
          await _matchesPrevious(folder, previous, manifest)) {
        return previous;
      }
      await writeBackupJson(
          File(p.join(workspace.path, 'manifest.json')), manifest);
      await output.parent.create(recursive: true);
      final outputStream = OutputFileStream(zip.path);
      final encoder = ZipFileEncoder();
      try {
        encoder.createWithStream(outputStream);
        await encoder.addDirectory(workspace,
            includeDirName: false, followLinks: false);
        await encoder.close();
      } finally {
        await outputStream.close();
      }
      // Read the completed archive back before publishing it as a usable backup.
      if (key != null) await BackupCipher.encrypt(zip, pending, key!);
      final checked = await verify(pending);
      final String movement;
      try {
        movement =
            await BackupMovement(locations, key ?? 'local').saved(checked);
      } finally {
        await deleteBackupEntity(checked.directory.path);
      }
      await renameBackupEntity(pending.path, output.path);
      return BackupRecord(
          id: id,
          contentId: digest,
          movementId: movement,
          name: name,
          createdAt: at,
          size: await output.length(),
          sha256: await backupFileHash(output),
          missingMediaCount: (manifest['missingMedia'] as List).length +
              (manifest['missingIssuedDocuments'] as List).length,
          localPath: output.path);
    } finally {
      await deleteBackupEntity(workspace.path);
      if (await pending.exists()) await pending.delete();
      if (key != null && await zip.exists()) await zip.delete();
    }
  }

  // Compare the complete verified contents, never just timestamps or amounts.
  Future<bool> _matchesPrevious(String folder, BackupRecord previous,
      Map<String, dynamic> manifest) async {
    final path = previous.localPath;
    if (path == null ||
        !p.equals(p.dirname(path), folder) ||
        (!previous.localRequested && previous.cloudError == null)) {
      return false;
    }
    final file = File(path);
    VerifiedBackup? snapshot;
    try {
      if (!await file.exists() ||
          await file.length() != previous.size ||
          await BackupCipher.protected(file) != (key != null) ||
          await backupFileHash(file) != previous.sha256) {
        return false;
      }
      snapshot = await verify(file);
      return snapshot.id == previous.id &&
          canonicalContents(snapshot.manifest) == canonicalContents(manifest);
    } on Exception {
      return false;
    } on StateError {
      return false;
    } finally {
      if (snapshot != null) await deleteBackupEntity(snapshot.directory.path);
    }
  }

  static String contentIdentity(Map<String, dynamic> manifest, String key) =>
      Hmac(sha256, utf8.encode(key))
          .convert(utf8.encode(canonicalContents(manifest)))
          .toString();

  static String canonicalContents(Map<String, dynamic> manifest) {
    final files = (manifest['files'] as List).cast<Map>().toList()
      ..sort((a, b) => (a['path'] as String).compareTo(b['path'] as String));
    return jsonEncode({...manifest, 'files': files}
      ..remove('createdAt')
      ..remove('id'));
  }

  Future<VerifiedBackup> verify(File file) async {
    final validator = BackupArchiveValidator(locations);
    if (!await file.exists() || !await BackupCipher.protected(file)) {
      return validator.verify(file);
    }
    await locations.work.create(recursive: true);
    final zip =
        File(p.join(locations.work.path, 'open-${const Uuid().v4()}.zip'));
    try {
      await BackupCipher.decrypt(file, zip, key);
      return await validator.verify(zip);
    } finally {
      if (await zip.exists()) await zip.delete();
    }
  }
}
