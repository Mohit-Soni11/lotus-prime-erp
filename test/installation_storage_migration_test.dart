import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/storage_layout.dart';
import 'package:lotus_erp/core/storage/storage_layout_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_file_safety.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/installation_storage_migration.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'backup_restore_test_support.dart';

void main() {
  late Directory sandbox, install, source, target;
  late BackupFixture fixture;
  late InstallationStorageMigration migration;
  late StorageLayoutStore store;
  const id = 'verified-storage-id';
  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('lotus-upgrade-');
    install = await Directory(p.join(sandbox.path, 'Lotus ERP')).create();
    source = Directory('${install.path} Data');
    target = Directory(p.join(install.path, 'Business Data'));
    fixture = BackupFixture(sandbox);
    await fixture.seed();
    final initial = Directory(p.join(sandbox.path, 'Data'));
    await copyBackupTree(initial.path, source.path);
    final photo = p.join(source.path, 'Photos', 'item.jpg');
    final db = sqlite3.open(p.join(source.path, 'business.sqlite'));
    db.execute('UPDATE bills SET photo_path=?', [photo]);
    db.dispose();
    fixture.preferences.values['profile'] = photo;
    final locations = BackupLocations(root: fixture.locations.root, resources: [
      for (final r in fixture.locations.resources)
        BackupResource(r.id, p.join(source.path, p.basename(r.path)),
            schemaVersion: r.schemaVersion)
    ]);
    store =
        StorageLayoutStore(File(p.join(sandbox.path, 'storage-layout.json')));
    final original =
        StorageLayout(installationId: id, defaultDataRoot: source.path);
    await File(p.join(source.path, StorageLayoutStore.markerName))
        .writeAsString(id);
    await store.save(original);
    final backup = p.join(locations.root.path, 'before-update');
    await copyBackupTree(source.path, p.join(backup, 'Data'));
    await File(p.join(backup, 'backup-complete.txt')).writeAsString('Verified');
    await File(p.join(sandbox.path, 'storage-migration.txt'))
        .writeAsString('${target.path}\n$backup');
    migration = InstallationStorageMigration(
        install, locations, fixture.preferences,
        protectedTemporaryDirectories: const []);
  });
  tearDown(() async => sandbox.delete(recursive: true));

  test('system drive default moves inside the per-user install folder',
      () async {
    final local = Directory(p.join(sandbox.path, 'Local'));
    final app = await Directory(p.join(local.path, 'Programs', 'Lotus ERP'))
        .create(recursive: true);
    final metadata = Directory(p.join(local.path, 'Lotus ERP'));
    final old = p.join(metadata.path, 'Data');
    final localFixture = BackupFixture(metadata);
    await localFixture.seed();
    await File(p.join(old, StorageLayoutStore.markerName)).writeAsString(id);
    final backupRoot = Directory(p.join(metadata.path, 'Backups'));
    final saved = p.join(backupRoot.path, 'before-release');
    await copyBackupTree(old, p.join(saved, 'Data'));
    await File(p.join(saved, 'backup-complete.txt')).writeAsString('Verified');
    final manifest =
        StorageLayoutStore(File(p.join(metadata.path, 'storage-layout.json')));
    await manifest
        .save(StorageLayout(installationId: id, defaultDataRoot: old));
    final next = p.join(app.path, 'Business Data');
    await File(p.join(metadata.path, 'storage-migration.txt'))
        .writeAsString('$next\n$saved');
    final transfer = InstallationStorageMigration(
        app, localFixture.locations, localFixture.preferences,
        protectedTemporaryDirectories: const []);
    expect(await transfer.apply(), isTrue);
    expect((await manifest.read())!.defaultDataRoot, next);
    expect(localFixture.preferences.values['profile'],
        p.join(next, 'Photos', 'item.jpg'));
    expect(await File(p.join(next, 'business.sqlite')).exists(), isTrue);
    expect(
        await File(p.join(app.path, 'Recovery', 'Previous-$id', 'shop.sqlite'))
            .exists(),
        isTrue);
  });

  test('verified transfer keeps bills, photo links and original recovery copy',
      () async {
    final hash =
        await backupFileHash(File(p.join(source.path, 'business.sqlite')));
    expect(await migration.apply(), isTrue);
    expect(await migration.apply(), isFalse);
    expect((await store.read())!.defaultDataRoot, target.path);
    final db = sqlite3.open(p.join(target.path, 'business.sqlite'),
        mode: OpenMode.readOnly);
    try {
      final bill = db.select('SELECT * FROM bills').single;
      expect(bill['amount'], 125);
      final path = bill['photo_path'] as String;
      expect(path, p.join(target.path, 'Photos', 'item.jpg'));
      expect(fixture.preferences.values['profile'], path);
      expect(await File(path).readAsBytes(), [1, 2, 3, 4]);
    } finally {
      db.dispose();
    }
    expect(
        await backupFileHash(File(p.join(
            install.path, 'Recovery', 'Previous-$id', 'business.sqlite'))),
        hash);
  });
  test(
      'encrypted backup from migrated data restores to a different shop folder',
      () async {
    expect(await migration.apply(), isTrue);
    final locations =
        BackupLocations(root: fixture.locations.root, protectedFolders: [
      target.path
    ], resources: [
      for (final resource in fixture.locations.resources)
        BackupResource(
            resource.id, p.join(target.path, p.basename(resource.path)),
            schemaVersion: resource.schemaVersion)
    ]);
    final key = BackupCipher.generate();
    final archive = await BackupArchiveService(locations, key: key)
        .create(locations.local.path, await fixture.preferences.read());
    final saved = File(archive.localPath!);
    expect(await BackupCipher.protected(saved), isTrue);
    final restored =
        BackupFixture(Directory(p.join(sandbox.path, 'another-install')));
    await restored.seed(amount: 987);
    final restore = BackupRestoreService(
        restored.locations, restored.preferences,
        key: BackupCipher.generate(), clearSession: () async {});
    await restore.prepare(saved, recoveryKey: key, expectedId: archive.id);
    expect(restored.amount(), 987);
    expect(await restore.applyPending(), isTrue);
    expect(restored.amount(), 125);
    final photo = restored.preferences.values['profile'] as String;
    expect(p.isWithin(restored.directory.path, photo), isTrue);
    expect(await File(photo).readAsBytes(), [1, 2, 3, 4]);
    expect(await backupFileHash(saved), archive.sha256);
    expect(
        await File(p.join(
                install.path, 'Recovery', 'Previous-$id', 'business.sqlite'))
            .exists(),
        isTrue);
  });

  test('failed preference write can resume after manifest publication',
      () async {
    fixture.preferences.failOnce = true;
    await expectLater(migration.apply(), throwsStateError);
    expect(await source.exists(), isTrue);
    expect(await migration.apply(), isTrue);
    expect(fixture.preferences.values['profile'],
        p.join(target.path, 'Photos', 'item.jpg'));
  });
  test('missing database cannot turn a backed-up shop into an empty one',
      () async {
    final db = File(p.join(source.path, 'business.sqlite'));
    await db.rename(p.join(source.path, 'temporarily-unavailable'));
    await expectLater(migration.apply(), throwsStateError);
    expect(await target.exists(), isFalse);
    expect((await store.read())!.defaultDataRoot, source.path);
  });

  test('existing destination is preserved', () async {
    await target.create();
    final file =
        await File(p.join(target.path, 'sentinel')).writeAsString('keep');
    await expectLater(migration.apply(), throwsStateError);
    expect(await file.readAsString(), 'keep');
    expect((await store.read())!.defaultDataRoot, source.path);
    expect(await source.exists(), isTrue);
  });
  test('corrupt database leaves original and manifest alone', () async {
    final file = File(p.join(source.path, 'business.sqlite'));
    await file.writeAsString('invalid');
    await expectLater(migration.apply(), throwsA(anything));
    expect(await file.readAsString(), 'invalid');
    expect((await store.read())!.defaultDataRoot, source.path);
    expect(await target.exists(), isFalse);
  });
}
