import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:lotus_erp/core/storage/company_workspace.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_application_lease.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_key_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_file_safety.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/restore_review.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Explicit local-only snapshot of the original project after loss of the
/// device vault. Never replace a key or rotate previous backup files.
Future<void> _snapshot(BackupLocations locations) async {
  final lease = BackupApplicationLease();
  await requireNoLinks(locations.root.path);
  await lease.acquire(locations);
  try {
    for (final resource in locations.resources.where((r) => r.isDatabase)) {
      await requireNoLinks(resource.path);
      if (await File(resource.path).length() == 0) {
        throw StateError('Empty database');
      }
    }
    final catalog = File(p.join(locations.root.path, 'catalog.json'));
    await requireNoLinks(catalog.path);
    for (final path in [
      '${catalog.path}.pending',
      p.join(locations.root.path, 'restore-pending.json'),
      p.join(locations.root.path, 'restore-journal.json'),
      p.join(locations.root.path, 'restore-cleanup-pending.json')
    ]) {
      if (await FileSystemEntity.type(path, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw StateError('Pending operation');
      }
    }
    final original = await catalog.readAsString();
    final entries = jsonDecode(original) as List;
    if (entries.isEmpty) throw StateError('Project catalog required');
    for (final row in entries) {
      BackupRecord.fromJson(row as Map<String, dynamic>);
    }
    final vault = BackupKeyStore();
    if (await vault.existing() != null) throw StateError('Existing key');
    final service = BackupArchiveService(locations, key: await vault.load());
    final record = await service.create(
        locations.local.path, await SharedBusinessPreferences().read());
    final file = File(record.localPath!);
    final verified = await service.verify(file);
    try {
      final review = await RestoreReview.read(locations, verified, file);
      if (review.differs ||
          review.ownerId.isEmpty ||
          review.digest != record.sha256 ||
          record.id != verified.id) {
        throw StateError('Unexpected company snapshot');
      }
      final shop = locations.resources.singleWhere((r) => r.id == 'shop');
      final db =
          sqlite3.open(verified.resourcePath(shop), mode: OpenMode.readOnly);
      try {
        db.execute('PRAGMA trusted_schema=OFF');
        final linked = db.select(
            "SELECT 1 FROM local_owner_account WHERE id=1 AND length(recovery_google_subject)>0 AND length(mobile)=10 AND mobile NOT GLOB '*[^0-9]*'");
        if (linked.length != 1) throw StateError('Missing owner link');
      } finally {
        db.dispose();
      }
      if (await catalog.readAsString() != original) {
        throw StateError('Catalog updated');
      }
      await writeBackupJson(catalog, [record.toJson(), ...entries]);
      debugPrintSynchronously(
          'Verified encrypted backup ${record.size} bytes. Owner linked and business fingerprint matched. Missing attachments: ${record.missingMediaCount}.');
    } finally {
      await deleteBackupEntity(verified.directory.path);
    }
  } finally {
    await lease.release();
  }
}

/// Opt-in project diagnostics. Verify existing archives through the regular
/// Windows storage and archive APIs. Never display keys or business records.
Future<void> main() async {
  if (!Platform.isWindows ||
      !kProfileMode ||
      Platform.environment['LOTUS_CHECK_PROJECT_BACKUPS'] != '1') {
    exit(2);
  }
  WidgetsFlutterBinding.ensureInitialized();
  var status = 1;
  try {
    await CompanyWorkspace.initialize();
    if (CompanyWorkspace.active.secondary) exit(8);
    final locations = await BackupLocations.discover();
    if (Platform.environment['LOTUS_CREATE_RECOVERY_COPY'] == '1') {
      await _snapshot(locations);
      exit(0);
    }
    final key = await BackupKeyStore().existing();
    if (key == null) {
      debugPrintSynchronously('Project archive key unavailable.');
      exit(3);
    }
    final files = await locations.local
        .list(followLinks: false)
        .where((e) => e is File && p.extension(e.path) == '.lotusbackup')
        .cast<File>()
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    if (files.isEmpty) exit(4);
    var checked = 0;
    for (final file in files.take(2)) {
      await requireNoLinks(file.path);
      if (!await BackupCipher.protected(file)) exit(5);
      final verified =
          await BackupArchiveService(locations, key: key).verify(file);
      try {
        final review = await RestoreReview.read(locations, verified, file);
        if (review.ownerId.isEmpty) throw StateError('Missing owner.');
        checked++;
        debugPrintSynchronously(
            'Verified encrypted backup ${await file.length()} bytes. Project owner matches. Same business fingerprint: ${!review.differs}.');
      } finally {
        await deleteBackupEntity(verified.directory.path);
      }
    }
    status = checked == 2 ? 0 : 6;
  } on BackupKeyRequired {
    status = 7;
  } catch (e) {
    debugPrintSynchronously('Verification stopped (${e.runtimeType}).');
  }
  exit(status);
}
