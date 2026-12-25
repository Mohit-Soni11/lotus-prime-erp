import 'dart:io';
import 'dart:isolate';
import 'package:sqlite3/sqlite3.dart';
import '../../../../core/storage/app_temporary_files.dart';
import '../../../../database/db/app_database.dart';
import '../data/backup_file_safety.dart';
import '../data/backup_locations.dart';
import '../data/restore_review.dart';
import '../data/google_drive_backup_service.dart';
import '../domain/backup_record.dart';
import 'backup_isolate_jobs.dart';
import 'backup_key_store.dart';

class RecoveryPreview {
  const RecoveryPreview(this.review, this.id, this.created, this.missing);
  final RestoreReview review;
  final String id;
  final DateTime created;
  final int missing;
}

/// A replacement PC has no owner session. Only encrypted packages are
/// accepted here and we recheck that the destination is still empty at boot.
class CompanyRecovery {
  CompanyRecovery(this.locations);
  final BackupLocations locations;

  static Future<CompanyRecovery> open() async {
    await AppDatabase().customSelect('SELECT 1').get();
    final locations = await BackupLocations.discover();
    await Isolate.run(() => RestoreReview.requireEmptyWorkspace(locations));
    return CompanyRecovery(locations);
  }

  Future<RecoveryPreview> preview(File file, String key,
      {String? ownerId,
      String? verifiedSubject,
      ({String subject, String mobile})? projectOwner}) async {
    final snapshot = await Isolate.run(VerifyLocalBackupJob(
            locations, file.path,
            key: key, encryptedOnly: true)
        .call);
    try {
      if (projectOwner != null || verifiedSubject != null) {
        final shop = locations.resources.singleWhere((r) => r.id == 'shop');
        final db =
            sqlite3.open(snapshot.resourcePath(shop), mode: OpenMode.readOnly);
        try {
          db.execute('PRAGMA trusted_schema=OFF');
          final row = db
              .select('SELECT * FROM local_owner_account WHERE id=1')
              .singleOrNull;
          if (verifiedSubject != null &&
              (verifiedSubject.isEmpty ||
                  ownerId == null ||
                  row?['firebase_uid'] != ownerId ||
                  row?['recovery_google_subject'] != verifiedSubject)) {
            throw StateError(
                'The backup belongs to a different owner or Google account.');
          }
          if (projectOwner != null &&
              (ownerId == null ||
                  ownerId.isEmpty ||
                  projectOwner.subject.isEmpty ||
                  !RegExp(r'^[0-9]{10}$').hasMatch(projectOwner.mobile) ||
                  row?['firebase_uid'] != ownerId ||
                  row?['recovery_google_subject'] != projectOwner.subject ||
                  row?['mobile'] != projectOwner.mobile)) {
            throw StateError(
                'The project backup does not match this owner, Google account and registered number. No records were changed.');
          }
        } finally {
          db.dispose();
        }
      }
      final review = await RestoreReview.read(locations, snapshot, file,
          verifiedOwnerId: ownerId, fresh: true);
      final missing = ['missingMedia', 'missingIssuedDocuments'].fold<int>(0,
          (sum, key) => sum + ((snapshot.manifest[key] as List?)?.length ?? 0));
      return RecoveryPreview(review, snapshot.id, snapshot.createdAt, missing);
    } finally {
      await deleteBackupEntity(snapshot.directory.path);
    }
  }

  Future<void> stage(File file, String key, RecoveryPreview preview) async {
    final targetKey = await BackupKeyStore().load();
    await Isolate.run(PrepareLocalRestoreJob(locations, file.path,
            key: targetKey,
            recoveryKey: key,
            expectedId: preview.id,
            expectedHash: preview.review.digest,
            emptyOnly: true)
        .call);
  }

  static Future<File?> fromDrive(GoogleDriveBackupService drive, String email,
          Future<BackupRecord?> Function(List<BackupRecord>) choose,
          {bool retainVerified = false}) =>
      withVerifiedDrive(drive, email, () async {
        final records = await drive.list();
        if (records.isEmpty) {
          throw StateError('No Lotus ERP backups found in this Drive account.');
        }
        final selected = await choose(records);
        if (selected == null) return null;
        final cache = await AppTemporaryFiles()
            .createSession(AppTemporaryFiles.cloudDownloads);
        return drive.download(selected, cache);
      }, retainVerified: retainVerified);

  static Future<T> withVerifiedDrive<T>(
      GoogleDriveBackupService drive, String email, Future<T> Function() action,
      {bool retainVerified = false}) async {
    final connected = drive.auth.connected;
    var keep = connected;
    try {
      if (!connected) await drive.auth.signInFor(email);
      final identity = await drive.auth.verifiedIdentity();
      if (identity.email.trim().toLowerCase() != email.trim().toLowerCase()) {
        throw StateError(
            'Select the Google account that matches your verified email.');
      }
      // A retained grant belongs to the verified recovery dialog until
      // staging succeeds. Retry and changing backup sources share the grant.
      keep = connected || retainVerified;
      return await action();
    } finally {
      if (!keep) await drive.auth.forgetLocalConnection();
    }
  }
}
