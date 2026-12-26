import 'dart:io';
import 'dart:isolate';
import 'package:sqlite3/sqlite3.dart';
import 'backup_archive_validator.dart';
import 'backup_locations.dart';
import 'backup_file_safety.dart';
import 'restore_balances.dart';

/// Summary from the verified snapshot. Row counts are not a freshness proof.
class RestoreReview {
  const RestoreReview(
      this.company, this.ownerId, this.current, this.saved, this.digest);
  final String company;
  final String ownerId;
  final RestoreBalances current;
  final RestoreBalances saved;
  int get currentBills => current.bills;
  int get savedBills => saved.bills;
  bool get differs => current.fingerprint != saved.fingerprint;
  final String digest;

  static Future<RestoreReview> read(
          BackupLocations locations, VerifiedBackup backup, File source,
          {String? verifiedOwnerId,
          String? verifiedSubject,
          bool fresh = false}) =>
      Isolate.run(() async {
        final shop = locations.resources.singleWhere((r) => r.id == 'shop');
        final business =
            locations.resources.singleWhere((r) => r.id == 'business');
        final saved = _owner(backup.resourcePath(shop));
        final current = _owner(shop.path);
        final savedId = saved?['firebase_uid'] as String? ?? '';
        final currentId = current?['firebase_uid'] as String?;
        if (verifiedSubject != null &&
            (verifiedSubject.isEmpty ||
                current?['recovery_google_subject'] != verifiedSubject ||
                saved?['recovery_google_subject'] != verifiedSubject ||
                savedId.isEmpty ||
                savedId != currentId)) {
          throw StateError(
              'The backup belongs to a different owner or Google account.');
        }
        if (fresh) {
          await requireEmptyWorkspace(locations);
          if (savedId.isEmpty ||
              (verifiedOwnerId != null && verifiedOwnerId != savedId)) {
            throw StateError(
                'Select an encrypted company backup belonging to the verified account.');
          }
        } else if (current == null ||
            saved == null ||
            current['uid'] != saved['uid'] ||
            (currentId != null && savedId.isNotEmpty && currentId != savedId)) {
          throw StateError(
              'This file belongs to another company. The current records are unchanged.');
        }
        return RestoreReview(
            saved?['registration_company_name'] as String? ?? 'Company backup',
            savedId,
            RestoreBalances.read(business.path, shopPath: shop.path),
            RestoreBalances.read(backup.resourcePath(business),
                shopPath: backup.resourcePath(shop)),
            backup.sourceDigest ?? await backupFileHash(source));
      });

  static Map<String, Object?>? _owner(String path) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      final rows = db.select('SELECT * FROM local_owner_account WHERE id=1');
      return rows.isEmpty ? null : Map<String, Object?>.from(rows.single);
    } finally {
      db.dispose();
    }
  }

  /// No account does not necessarily mean there are no business records.
  static Future<void> requireEmptyWorkspace(BackupLocations locations,
      {bool allowUnopenedBusiness = false}) async {
    for (final resource in locations.resources) {
      await requireNoLinks(resource.path);
      if (resource.isDatabase) {
        // Drift may not have created the business DB yet at sign-in. The
        // actual preview, staging and restart still require both databases.
        if (allowUnopenedBusiness &&
            resource.id == 'business' &&
            await FileSystemEntity.type(resource.path, followLinks: false) ==
                FileSystemEntityType.notFound) {
          for (final suffix in ['-wal', '-shm', '-journal']) {
            if (await FileSystemEntity.type('${resource.path}$suffix',
                    followLinks: false) !=
                FileSystemEntityType.notFound) {
              throw StateError('Unresolved database files found.');
            }
          }
          continue;
        }
        final db = sqlite3.open(resource.path, mode: OpenMode.readOnly);
        try {
          final tables = db.select(
              "SELECT name FROM sqlite_master WHERE type='table' AND name NOT GLOB 'sqlite_*'");
          for (final table in tables) {
            final name = (table['name'] as String).replaceAll('"', '""');
            if (db.select('SELECT 1 FROM "$name" LIMIT 1').isNotEmpty) {
              throw StateError(
                  'This PC already has records. Recovery from the sign-in screen requires an empty workspace.');
            }
          }
        } finally {
          db.dispose();
        }
      } else {
        final folder = Directory(resource.path);
        if (await folder.exists() &&
            !await folder
                .list(recursive: true, followLinks: false)
                .where((entry) => entry is! Directory)
                .isEmpty) {
          throw StateError(
              'Existing company documents found. Restore from a clean workspace.');
        }
      }
    }
  }
}
