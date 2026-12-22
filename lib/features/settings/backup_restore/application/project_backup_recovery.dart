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
  ProjectBackupRecovery._(this.file, this.record);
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
    final file = File(p.join(root.path, 'Local', record.name));
    if (!p.equals(file.path, record.localPath!) || !await file.exists()) {
      return null;
    }
    await requireNoLinks(file.path);
    return ProjectBackupRecovery._(file, record);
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
