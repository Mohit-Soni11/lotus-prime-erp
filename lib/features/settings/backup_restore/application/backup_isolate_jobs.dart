import 'dart:io';
import 'package:path/path.dart' as p;
import '../data/backup_cipher.dart';
import '../data/backup_file_safety.dart';

import '../data/backup_archive_service.dart';
import '../data/backup_locations.dart';
import '../data/backup_movement.dart';
import '../data/backup_restore_service.dart';
import '../data/backup_store.dart';
import '../domain/backup_record.dart';

// Isolate jobs carry only data. Bound methods avoid capturing the coordinator,
// its UI listeners, and platform services through a nested closure.
class BackupJobLocations {
  BackupJobLocations(BackupLocations locations)
      : rootPath = locations.root.path,
        protectedFolders = locations.protectedFolders,
        legacyIssuedInvoicesPath = locations.legacyIssuedInvoicesPath,
        resources = [
          for (final resource in locations.resources)
            (resource.id, resource.path, resource.schemaVersion),
        ];

  final String rootPath;
  final List<String> protectedFolders;
  final String? legacyIssuedInvoicesPath;
  final List<(String, String, int?)> resources;

  BackupLocations materialize() => BackupLocations(
        root: Directory(rootPath),
        protectedFolders: protectedFolders,
        legacyIssuedInvoicesPath: legacyIssuedInvoicesPath,
        resources: [
          for (final (id, path, schemaVersion) in resources)
            BackupResource(id, path, schemaVersion: schemaVersion),
        ],
      );
}

class CreateLocalBackupJob {
  CreateLocalBackupJob(BackupLocations locations, this.folder, this.preferences,
      {this.key, this.previous, this.verifiedDrive})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String folder;
  final BackupRecord? previous, verifiedDrive;
  final String? key;
  final Map<String, Object> preferences;

  Future<BackupRecord> call() =>
      BackupArchiveService(locations.materialize(), key: key).create(
          folder, preferences,
          previous: previous, verifiedDrive: verifiedDrive);
}

class CheckLogoutBackupJob {
  CheckLogoutBackupJob(BackupLocations locations, this.record, this.preferences,
      {this.key, required this.trustDrive})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final BackupRecord record;
  final Map<String, Object> preferences;
  final String? key;
  final bool trustDrive;

  Future<bool> call() async => await matches() ?? false;

  // An unavailable baseline is not evidence that the business has changed.
  Future<bool?> matches() async {
    final paths = locations.materialize();
    final movement = BackupMovement(paths, key ?? 'local');
    var baseline = record.movementId;
    final legacy =
        baseline != null && !baseline.startsWith(BackupMovement.version);
    // Older Drive-only records have no local archive to re-evaluate. Keep
    // accepting an exact match without downloading anything during exit.
    if (legacy &&
        trustDrive &&
        baseline == await movement.current(preferences, legacy: true)) {
      return true;
    }
    if (!trustDrive || baseline == null || legacy) {
      final path = record.localPath;
      if (path == null) return legacy && trustDrive ? false : null;
      await requireNoLinks(path);
      final file = File(path);
      if (!await file.exists() ||
          await file.length() != record.size ||
          await backupFileHash(file) != record.sha256) {
        return null;
      }
      // Compare both sides using the same rules, even if the saved ID
      // included session markers. Never change the existing archive.
      if (baseline == null || legacy) {
        final checked =
            await BackupArchiveService(paths, key: key).verify(file);
        try {
          if (checked.id != record.id) return null;
          baseline = await movement.saved(checked);
        } finally {
          await deleteBackupEntity(checked.directory.path);
        }
      }
    }
    return baseline == await movement.current(preferences);
  }
}

class VerifyLocalBackupJob {
  VerifyLocalBackupJob(BackupLocations locations, this.filePath,
      {this.key, this.encryptedOnly = false})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String filePath;
  final String? key;

  final bool encryptedOnly;

  Future<VerifiedBackup> call() async {
    final paths = locations.materialize();
    await requireNoLinks(paths.work.path);
    await paths.work.create(recursive: true);
    final scratch = await paths.work.createTemp('preview-');
    try {
      // The source can be removable media. Hash and inspect the same bytes.
      final copy = await File(filePath)
          .copy(p.join(scratch.path, 'archive.lotusbackup'));
      if (encryptedOnly && !await BackupCipher.protected(copy)) {
        throw StateError(
            'Select an encrypted .lotusbackup file from your original PC.');
      }
      final digest = await backupFileHash(copy);
      final checked = await BackupArchiveService(paths, key: key).verify(copy);
      return VerifiedBackup(checked.directory, checked.manifest,
          sourceDigest: digest);
    } finally {
      await deleteBackupEntity(scratch.path);
    }
  }
}

class PrepareLocalRestoreJob {
  PrepareLocalRestoreJob(BackupLocations locations, this.filePath,
      {this.key,
      this.recoveryKey,
      this.expectedId,
      this.expectedHash,
      this.syncId,
      this.currentFingerprint,
      this.emptyOnly = false})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String filePath;
  final String? key;

  final String? recoveryKey;
  final String? expectedId;
  final String? expectedHash;
  final String? syncId;
  final String? currentFingerprint;
  final bool emptyOnly;
  Future<void> call() => BackupRestoreService(
        locations.materialize(),
        SharedBusinessPreferences(),
        clearSession: () async {},
        key: key,
      ).prepare(File(filePath),
          recoveryKey: recoveryKey,
          expectedId: expectedId,
          expectedHash: expectedHash,
          syncId: syncId,
          currentFingerprint: currentFingerprint,
          emptyOnly: emptyOnly);
}
