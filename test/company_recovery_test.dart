import 'dart:io';
import 'package:drift/native.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/restore_review.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/scheduled_backup_worker.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/windows_backup_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:lotus_erp/features/company_sync/data/company_snapshot.dart';
import 'package:lotus_erp/features/company_sync/application/company_sync.dart';
import 'support/test_memory_cloud.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/company_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'backup_restore_test_support.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/project_backup_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/mobile_recovery.dart';

void main() {
  late Directory root;
  late BackupFixture original, target;
  late File source;
  late String key;
  late CompanyRecovery recovery;
  late BackupRestoreService service;
  void update(BackupFixture fixture, int index, String sql) {
    final db = sqlite3.open(fixture.locations.resources[index].path);
    try {
      db.execute(sql);
    } finally {
      db.dispose();
    }
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('lotus-fresh-recovery-');
    original = BackupFixture(Directory('${root.path}/original'));
    target = BackupFixture(Directory('${root.path}/target'));
    await original.seed(amount: 10000);
    await target.seed();
    update(original, 1,
        "ALTER TABLE local_owner_account ADD COLUMN firebase_uid TEXT; UPDATE local_owner_account SET firebase_uid='owner'");
    update(target, 1, 'DELETE FROM local_owner_account');
    update(target, 0, 'DELETE FROM bills');
    await File('${target.locations.resources[2].path}/item.jpg').delete();
    key = BackupCipher.generate();
    final record = await BackupArchiveService(original.locations, key: key)
        .create(original.locations.local.path, original.preferences.values);
    source = File(record.localPath!);
    recovery = CompanyRecovery(target.locations);
    service = BackupRestoreService(target.locations, target.preferences,
        key: BackupCipher.generate(), clearSession: () async {});
  });
  tearDown(() async => root.delete(recursive: true));

  test(
      'project import checks account, phone, Google subject and hash before staging a separate copy',
      () async {
    update(original, 1,
        "ALTER TABLE local_owner_account ADD COLUMN mobile TEXT; ALTER TABLE local_owner_account ADD COLUMN recovery_google_subject TEXT; UPDATE local_owner_account SET mobile='9000000001', recovery_google_subject='original-google'");
    final record = await BackupArchiveService(original.locations, key: key)
        .create(original.locations.local.path, original.preferences.values);
    final store = BackupStore(original.locations);
    await store.put(record);
    final candidate =
        (await ProjectBackupRecovery.latest(original.locations.root))!;
    final before = await candidate.file.readAsBytes();
    final automatic = await recovery.preview(candidate.file, key,
        ownerId: 'owner', verifiedSubject: 'original-google');
    expect(automatic.id, record.id);
    await expectLater(
        recovery.preview(candidate.file, key,
            ownerId: 'owner', verifiedSubject: 'other-google'),
        throwsStateError);
    await expectLater(
        recovery.preview(candidate.file, key,
            ownerId: 'other', verifiedSubject: 'original-google'),
        throwsStateError);
    Future<RecoveryPreview> check(
            {String? archiveKey,
            String owner = 'owner',
            String subject = 'original-google',
            String phone = '9000000001'}) =>
        candidate.verify(recovery, archiveKey ?? key, owner, subject, phone);
    await expectLater(check(phone: '9000000002'), throwsStateError);
    await expectLater(check(subject: 'other-google'), throwsStateError);
    await expectLater(check(owner: 'other'), throwsStateError);
    await expectLater(
        check(archiveKey: BackupCipher.generate()), throwsStateError);
    expect(await service.pending.exists(), isFalse);
    final review = await check();
    expect(review.review.savedBills, 1);
    expect(review.review.digest, record.sha256);
    await service.prepare(candidate.file,
        recoveryKey: key,
        expectedId: review.id,
        expectedHash: review.review.digest,
        emptyOnly: true);
    expect(await service.applyPending(), isTrue);
    expect(await service.applyPending(), isFalse);
    expect(target.amount(), 10000);
    expect(await candidate.file.readAsBytes(), before);
    await expectLater(check(), throwsStateError);
  });

  test(
      'verified empty recovery retires only the orphaned grant and survives restart',
      () async {
    FlutterSecureStorage.setMockInitialValues({'unrelated': 'keep'});
    const bindings = WindowsBindingStore();
    final previous =
        SyncBinding.first('oldOwner').change(BillingAccess.active, 3);
    await bindings.save(previous);
    final sync = CompanySync(
        CompanySnapshot(target.locations, target.preferences, () async => key),
        bindings);
    final remote = TestMemoryCloud('owner');
    expect(await sync.open(remote, fresh: true), OpenCompany.local);
    final review = await recovery.preview(source, key, ownerId: 'owner');
    await service.prepare(source,
        recoveryKey: key,
        expectedId: review.id,
        expectedHash: review.review.digest,
        emptyOnly: true);
    expect((await bindings.read())!.encode(), previous.encode());
    var interrupted = true;
    final startup = BackupRestoreService(target.locations, target.preferences,
        key: service.key,
        clearSession: () async {}, onFreshRestore: (id) async {
      if (interrupted) throw StateError('Vault busy after commit');
      await bindings.retireAfterFreshRestore(id);
    });
    await expectLater(startup.applyPending(), throwsStateError);
    expect(await startup.journal.exists(), isTrue);
    interrupted = false;
    expect(await startup.applyPending(), isTrue);
    expect(await startup.applyPending(), isFalse);
    expect(await bindings.read(), isNull);
    final kept = await const FlutterSecureStorage().readAll();
    expect(kept['unrelated'], 'keep');
    expect(kept.values, contains(previous.encode()));
    expect(await sync.open(remote, fresh: false), OpenCompany.local);
    expect(await sync.local.needsReview(), isTrue);
    expect(target.amount(), 10000);
    expect((await remote.current()).head, isNull);
  });

  test(
      'fresh restore adopts only a matching writable project folder and records the source once',
      () async {
    final folder = Directory(p.join(root.path, 'project-custom'));
    final record = await BackupArchiveService(original.locations, key: key)
        .create(folder.path, original.preferences.values);
    final store = BackupStore(original.locations);
    await store.saveSettings(BackupSettings(localFolder: folder.path));
    await store.put(record);
    final candidate =
        (await ProjectBackupRecovery.latest(original.locations.root))!;
    expect(await candidate.matchingFolder('other', record.sha256), isNull);
    expect(await candidate.matchingFolder(record.id, 'wrong'), isNull);
    final before = await candidate.file.readAsBytes();
    final installed = BackupStore(target.locations);
    final restore = BackupRestoreService(target.locations, target.preferences,
        key: BackupCipher.generate(),
        clearSession: () async {},
        projectFolderFor: candidate.matchingFolder);
    final download =
        await candidate.file.copy(p.join(root.path, 'download.lotusbackup'));
    await restore.prepare(download,
        recoveryKey: key,
        expectedId: record.id,
        expectedHash: record.sha256,
        emptyOnly: true);
    expect((await installed.settings()).restoredFrom, isNull);
    await restore.applyPending();
    final settings = await installed.settings();
    expect(settings.localFolder, folder.path);
    expect(settings.restoredFrom!.isAtSameMomentAs(record.createdAt), isTrue);
    expect(settings.schedule.isDue(settings.schedule.startedAt!.toLocal()),
        isFalse);
    expect(await installed.records(), isEmpty);
    expect(await candidate.file.readAsBytes(), before);
    expect(target.amount(), 10000);
    expect(await restore.applyPending(), isFalse);
  });

  test('schedule starts on recovery day and keeps a chosen installed folder',
      () async {
    final store = BackupStore(target.locations);
    final now = DateTime(2026, 12, 26, 15, 40);
    await store.afterFreshRestore(now.subtract(const Duration(hours: 4)), now,
        projectFolder: p.join(root.path, 'missing'));
    final settings = await store.settings();
    expect(settings.localFolder, target.locations.local.path);
    expect(settings.schedule.isDue(now), isFalse);
    expect(settings.schedule.nextRun(now), DateTime(2026, 12, 26, 18));
    expect(settings.schedule.isDue(DateTime(2026, 12, 26, 18)), isTrue);
    final existing = p.join(root.path, 'existing');
    await store.saveSettings(settings.copyWith(localFolder: existing));
    await store.afterFreshRestore(now, now, projectFolder: root.path);
    expect((await store.settings()).localFolder, existing);
  });

  test('project discovery accepts a backup in the saved custom folder',
      () async {
    final folder = Directory('${root.path}/custom');
    final record = await BackupArchiveService(original.locations, key: key)
        .create(folder.path, original.preferences.values);
    final store = BackupStore(original.locations);
    await store.put(record);
    await store.saveSettings(BackupSettings(localFolder: folder.path));
    final found = await ProjectBackupRecovery.latest(original.locations.root);
    expect(found?.record.id, record.id);
    expect(p.equals(found!.file.path, record.localPath!), isTrue);
    await store.saveSettings(BackupSettings(localFolder: '${root.path}/other'));
    expect(await ProjectBackupRecovery.latest(original.locations.root), isNull);
  });

  test('project migration refuses external paths and leaves the source alone',
      () async {
    final record = await BackupArchiveService(original.locations, key: key)
        .create(Directory('${root.path}/external').path,
            original.preferences.values);
    await BackupStore(original.locations).put(record);
    expect(await ProjectBackupRecovery.latest(original.locations.root), isNull);
    expect(await File(record.localPath!).exists(), isTrue);
  });
  test('a new Drift database can receive an owner backup', () async {
    final file = File(target.locations.resources.first.path);
    await file.delete();
    final db = AppDatabase.forTesting(NativeDatabase(file));
    try {
      await db.customSelect('SELECT 1').get();
      await RestoreReview.requireEmptyWorkspace(target.locations);
    } finally {
      await db.close();
    }
  });
  test('scheduled work requires the installed owner and valid storage identity',
      () async {
    final shop = original.locations.resources[1].path;
    update(original, 1,
        "ALTER TABLE local_owner_account ADD COLUMN recovery_google_subject TEXT; ALTER TABLE local_owner_account ADD COLUMN email TEXT; UPDATE local_owner_account SET email='owner@example.com'");
    expect(ScheduledBackupWorker.readOwner(shop)?.id, 'owner');
    final marker = File('${original.directory.path}/storage-id.txt');
    await marker.writeAsString('not valid');
    await expectLater(
        WindowsBackupTask.identity(original.locations), throwsStateError);
    await marker.writeAsString('12345678-abcd-1234-abcd');
    expect(await WindowsBackupTask.identity(original.locations),
        '12345678-abcd-1234-abcd');
    expect(await WindowsBackupTask.enabled(original.locations), isFalse);
  });
  test('offline recovery verifies the owner and rebinds to the new PC vault',
      () async {
    final opened = await openWithRecoveryKeys([BackupCipher.generate(), key],
        (candidate) => recovery.preview(source, candidate, ownerId: 'owner'));
    expect(opened.key, key);
    final preview = opened.value;
    expect(preview.review.savedBills, 1);
    await service.prepare(source,
        recoveryKey: key,
        expectedHash: preview.review.digest,
        expectedId: preview.id,
        emptyOnly: true);
    expect(await service.applyPending(), isTrue);
    expect(target.amount(), 10000);
    await expectLater(recovery.preview(source, key), throwsStateError);
  });
  test(
      'wrong owner, key, changed package and orphaned bills cannot be restored over',
      () async {
    await expectLater(
        recovery.preview(source, key, ownerId: 'other'), throwsStateError);
    await expectLater(recovery.preview(source, BackupCipher.generate()),
        throwsA(isA<BackupKeyRequired>()));
    await expectLater(
        service.prepare(source,
            recoveryKey: key, expectedHash: 'other', emptyOnly: true),
        throwsStateError);
    update(target, 0, "INSERT INTO bills(id,amount) VALUES (1,90)");
    await expectLater(recovery.preview(source, key), throwsStateError);
    expect(target.amount(), 90);
  });
  test('an entry saved between preview and restart cancels replacement',
      () async {
    await service.prepare(source, recoveryKey: key, emptyOnly: true);
    update(target, 0, "INSERT INTO bills(id,amount) VALUES (1,200)");
    await expectLater(service.applyPending(), throwsStateError);
    expect(target.amount(), 200);
  });
}
