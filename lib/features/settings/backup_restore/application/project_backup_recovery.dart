import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../../../core/storage/app_storage_paths.dart';
import '../../../../core/storage/company_workspace.dart';
import '../../../authentication/application/auth_service.dart';
import '../data/backup_cipher.dart';
import '../data/backup_file_safety.dart';
import '../data/google_drive_backup_service.dart';
import '../domain/backup_record.dart';
import 'backup_key_store.dart';
import 'company_recovery.dart';

/// Explicit one-way import into an empty installed workspace. The source
/// catalog, project files and Windows keys are never updated by this path.
class ProjectBackupRecovery {
  ProjectBackupRecovery._(this.file, this.record, this.customFolder);
  final String? customFolder;

  Future<String?> matchingFolder(String id, String digest) async {
    if (customFolder == null || id != record.id || digest != record.sha256) {
      return null;
    }
    await requireNoLinks(file.path);
    return await backupFileHash(file) == digest ? customFolder : null;
  }

  static Future<String?> folderFor(String id, String digest) async {
    final project = await discover();
    return project?.matchingFolder(id, digest);
  }

  final File file;
  final BackupRecord record;

  static Future<ProjectBackupRecovery?> discover() async {
    final local = Platform.environment['LOCALAPPDATA'];
    if (!kReleaseMode ||
        !Platform.isWindows ||
        local == null ||
        local.isEmpty) {
      return null;
    }
    return latest(Directory(CompanyWorkspace.active.path(p.join(
        local, '${AppStoragePaths.productionFolder} Development', 'Backups'))));
  }

  static Future<ProjectBackupRecovery?> latest(Directory root) async {
    final catalog = File(p.join(root.path, 'catalog.json'));
    if (!await catalog.exists()) return null;
    await requireNoLinks(catalog.path);
    final rows = jsonDecode(await catalog.readAsString()) as List;
    final records = rows
        .map((row) => BackupRecord.fromJson(row as Map<String, dynamic>))
        .where((item) => item.localPath != null)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (records.isEmpty) return null;
    final record = records.first;
    if (record.name != p.basename(record.name) ||
        !record.name.endsWith('.lotusbackup')) {
      return null;
    }
    final path = record.localPath!;
    if (!p.isAbsolute(path) ||
        p.split(path).any((part) => part == '.' || part == '..') ||
        p.basename(path) != record.name) {
      return null;
    }
    final file = File(p.normalize(path));
    final folder = p.dirname(file.path);
    final custom = !p.equals(folder, p.join(root.path, 'Local'));
    if (custom) {
      // Do not follow arbitrary paths from a catalog. Only the explicitly
      // configured backup folder on a local volume can be discovered.
      final settings = File(p.join(root.path, 'settings.json'));
      await requireNoLinks(settings.path);
      if (!await settings.exists()) return null;
      final saved = jsonDecode(await settings.readAsString()) as Map;
      final selected = saved['localFolder'];
      if (selected is! String ||
          !p.isAbsolute(selected) ||
          !p.equals(folder, selected) ||
          (Platform.isWindows &&
              !RegExp(r'^[A-Za-z]:[\\/]').hasMatch(folder))) {
        return null;
      }
    }
    await requireNoLinks(file.path);
    if (!await file.exists() || await file.length() != record.size) {
      return null;
    }
    return ProjectBackupRecovery._(file, record, custom ? folder : null);
  }

  Future<({RecoveryPreview value, String key})> open(CompanyRecovery recovery,
      GoogleDriveBackupService drive, String ownerId, String number) async {
    final session =
        await AuthService().backupAuthorization(freshOwner: ownerId);
    return CompanyRecovery.withVerifiedDrive(drive, session.email, () async {
      final subject = drive.auth.subject;
      if (subject == null || subject.isEmpty) {
        throw StateError('Verify the original Google account.');
      }
      await AuthService().backupAuthorization(freshOwner: ownerId);
      final key = await BackupKeyStore().existingProjectKey();
      if (key == null) {
        throw StateError(
            'Windows no longer has this project key. If the original company still opens, create a new local backup there and reopen recovery. Otherwise use the original recovery key or an enrolled backup.');
      }
      final verified = await verify(recovery, key, ownerId, subject, number);
      return (value: verified, key: key);
    }, retainVerified: true);
  }

  Future<RecoveryPreview> verify(CompanyRecovery recovery, String key,
      String ownerId, String subject, String number) async {
    await requireNoLinks(file.path);
    if (await file.length() != record.size) {
      throw const FormatException('The project backup size has changed.');
    }
    try {
      final preview = await recovery.preview(file, key,
          ownerId: ownerId, projectOwner: (subject: subject, mobile: number));
      if (preview.id != record.id || preview.review.digest != record.sha256) {
        throw const FormatException(
            'The project backup changed. Reopen recovery and check the latest backup.');
      }
      return preview;
    } on BackupKeyRequired {
      throw StateError(
          'The saved project key cannot open this copy. Create a new local backup from the original company on this PC.');
    }
  }
}
