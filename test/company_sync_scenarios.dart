import 'dart:io';
import 'dart:math';
import 'package:lotus_erp/features/authentication/domain/cloud_auth_gateway.dart';
import 'package:lotus_erp/features/company_sync/application/sync_runtime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/company_sync/data/company_snapshot.dart';
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:lotus_erp/features/company_sync/data/sync_drive.dart';
import 'package:lotus_erp/features/company_sync/application/company_sync.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'backup_restore_test_support.dart';

class _Vault implements BindingStore {
  SyncBinding? value;
  @override
  Future<void> save(SyncBinding binding) async {
    value = SyncBinding.decode(binding.encode());
  }

  @override
  Future<SyncBinding?> read() async => value;
}

class _Laptop {
  _Laptop(this.shop);
  final BackupFixture shop;
  final key = BackupCipher.generate();
  final vault = _Vault();
  late final sync = CompanySync(
      CompanySnapshot(shop.locations, shop.preferences, () async => key),
      vault);
  void write(String sql, {int index = 0}) {
    final db = sqlite3.open(shop.locations.resources[index].path);
    try {
      db.execute(sql);
    } finally {
      db.dispose();
    }
  }

  Future<void> restart() async {
    final restore = BackupRestoreService(shop.locations, shop.preferences,
        clearSession: () async {}, key: key);
    expect(await restore.applyPending(), isTrue);
    expect(await restore.applyPending(), isFalse);
  }

  Future<void> seed(String uid, {bool empty = false}) async {
    await shop.seed(amount: 10000);
    write(
        "ALTER TABLE local_owner_account ADD COLUMN firebase_uid TEXT; UPDATE local_owner_account SET firebase_uid='$uid'",
        index: 1);
    if (empty) {
      write('DELETE FROM local_owner_account', index: 1);
      write('DELETE FROM bills');
      await File('${shop.locations.resources[2].path}/item.jpg').delete();
    } else {
      write("""
        CREATE TABLE stock_item_units(tag TEXT PRIMARY KEY,status TEXT);
        INSERT INTO stock_item_units VALUES('RING-1','Available');
        CREATE TABLE payments(id INTEGER PRIMARY KEY,amount INTEGER);
        INSERT INTO payments VALUES(1,5000);
      """);
    }
  }
}

class _Drive implements SyncDrive {
  final files = <String, List<int>>{};
  bool fail = false, corruptRead = false;
  @override
  Future<bool> available(SyncHead head) async => head.chain
      .where(DriveReference.matches)
      .every((part) => files.containsKey(part.copy));
  @override
  Future<void> put(SyncHead part, File payload) async {
    if (fail) throw const SyncFailure('Drive unavailable');
    files[part.copy] = await payload.readAsBytes();
  }

  @override
  Future<File> fetch(SyncHead part, Directory scratch) async {
    final data = files[part.copy];
    if (data == null) throw const SyncFailure('Missing file');
    return File('${scratch.path}/${part.copy}.bin')
        .writeAsBytes(corruptRead ? [1, 2] : data);
  }

  @override
  Future<void> retire(Set<String> copies) async {
    files.removeWhere((id, _) => copies.contains(id));
  }
}

class _UnreliableCloud implements RealtimeStore {
  _UnreliableCloud(this.delegate);
  final RealtimeStore delegate;
  bool loseReply = false, corrupt = false, interrupt = false;
  bool failBeforeCommit = false;
  bool shortGrant = false;
  void Function()? afterUpload;
  @override
  String get uid => delegate.uid;
  @override
  Future<RemoteVersion> current() => delegate.current();
  @override
  Future<void> commit(String tag, SyncHead next) async {
    if (failBeforeCommit) throw const SyncFailure('Interrupted before commit');
    if (shortGrant) {
      next = next.published(
          next.savedAt, DateTime.now().millisecondsSinceEpoch + 3500);
    }
    await delegate.commit(tag, next);
    if (loseReply) throw const SyncFailure('Simulated lost confirmation');
  }

  @override
  Future<void> upload(String copy, File source) async {
    await delegate.upload(copy, source);
    afterUpload?.call();
    if (interrupt) throw const SyncFailure('Simulated disconnect');
  }

  @override
  Future<void> download(SyncHead head, File target) async {
    await delegate.download(head, target);
    if (corrupt) await target.writeAsBytes([0, 1, 2]);
  }

  final discarded = <String>{};
  bool failCleanup = false;
  @override
  Future<void> discard(String copy) async {
    if (failCleanup) throw const SyncFailure('Interrupted cleanup');
    await delegate.discard(copy);
    discarded.add(copy);
  }

  @override
  void close() => delegate.close();
}

void syncScenarios(RealtimeStore Function(String uid) connect) {
  late _Laptop a, b;
  setUp(() async {
    final root = await Directory.systemTemp.createTemp('lotus-sync-test-');
    addTearDown(() => root.delete(recursive: true));
    a = _Laptop(BackupFixture(Directory('${root.path}/counter-a')));
    b = _Laptop(BackupFixture(Directory('${root.path}/counter-b')));
  });
  test('reinstall with old billing metadata can reach verified backup recovery',
      () async {
    const uid = 'freshInstall';
    final remote = connect(uid);
    await b.seed(uid, empty: true);
    final business = File(b.shop.locations.resources.first.path);
    await business.delete(); // Drift is lazy on the sign-in screen.
    for (final prior in ['previousOwner', uid]) {
      final old = SyncBinding.first(prior).change(BillingAccess.active, 9);
      await b.vault.save(old);
      expect(await b.sync.open(remote, fresh: true), OpenCompany.local);
      expect(b.vault.value!.encode(), old.encode());
      expect((await remote.current()).head, isNull);
      expect(await business.exists(), isFalse);
      await expectLater(
          b.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    }
  });

  test('recovery cannot ignore bills, documents or a pending restore',
      () async {
    const uid = 'protectedInstall';
    final remote = connect(uid);
    await b.seed(uid, empty: true);
    final old =
        SyncBinding.first('previousOwner').change(BillingAccess.active, 3);
    await b.vault.save(old);
    Future<void> blocked() async {
      await expectLater(
          b.sync.open(remote, fresh: true), throwsA(isA<SyncFailure>()));
      expect(b.vault.value!.encode(), old.encode());
      expect((await remote.current()).head, isNull);
    }

    b.write('INSERT INTO bills(id,amount) VALUES(1, 10000)');
    await blocked();
    expect(b.shop.amount(), 10000);
    b.write('DELETE FROM bills');
    final doc = File('${b.shop.locations.resources[2].path}/bill.pdf');
    await doc.writeAsString('keep');
    await blocked();
    expect(await doc.readAsString(), 'keep');
    await doc.delete();
    final pending = b.sync.local.restore.pending;
    await pending.create(recursive: true);
    await blocked();
    expect(await pending.exists(), isTrue);
  });

  test('empty reinstall with another owner link still requires cloud handover',
      () async {
    const uid = 'freshTransfer';
    final remote = connect(uid);
    await a.seed(uid);
    await b.seed(uid, empty: true);
    await a.sync.publish(remote, enable: true);
    await b.vault
        .save(SyncBinding.first('old').change(BillingAccess.active, 99));
    await expectLater(
        b.sync.open(remote, fresh: true), throwsA(isA<RecoveryRequired>()));
    expect(b.vault.value!.uid, 'old');
    await a.sync.publish(remote, release: true);
    expect(await b.sync.open(remote, fresh: true), OpenCompany.restart);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false), OpenCompany.active);
    expect(b.vault.value!.uid, uid);
    expect(b.shop.amount(), 10000);
  });

  test(
      'verified current backup compacts a 50000 sale once, preserving stock and rejecting stale receipts',
      () async {
    const uid = 'checkpointSale';
    final remote = _UnreliableCloud(connect(uid));
    final drive = _Drive();
    await a.seed(uid);
    await b.seed(uid, empty: true);
    final random = Random(7);
    await File('${a.shop.locations.resources[2].path}/item.jpg')
        .writeAsBytes(List.generate(95000, (_) => random.nextInt(256)));
    final archive = BackupArchiveService(a.shop.locations, key: a.key);
    final folder = '${a.shop.directory.path}/receipts';
    await a.sync.publish(remote, enable: true, drive: drive);
    final base = (await remote.current()).head!;
    final old = await archive.create(folder, await a.shop.preferences.read());
    a.write(
        "BEGIN; UPDATE bills SET amount=50000; UPDATE stock_item_units SET status='Sold'; COMMIT;");
    await a.sync.publish(remote, drive: drive);
    final sale = (await remote.current()).head!;
    expect(sale.parents.single.copy, base.copy);
    expect(sale.bytes, greaterThan(DriveReference.length));
    final copy = await archive.create(folder, await a.shop.preferences.read());
    expect(copy.verifiedSyncContent, isNull);
    expect(copy.uploadFailed('pending').verifiedSyncContent, isNull);
    final partial =
        BackupRecord.fromJson({...copy.toJson(), 'missingMediaCount': 1});
    expect(partial.uploaded('partial').verifiedSyncContent, isNull);
    final verified = copy.uploaded('verified').verifiedSyncContent;
    expect(verified, isNotNull);
    Future<void> send(String? receipt) =>
        a.sync.publish(remote, drive: drive, verifiedContent: receipt);
    await send(old.uploaded('older').verifiedSyncContent);
    expect((await remote.current()).head!.copy, sale.copy);
    drive.corruptRead = true;
    await expectLater(send(verified), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).head!.copy, sale.copy);
    expect(remote.discarded, isNot(contains(sale.copy)));
    drive.corruptRead = false;
    remote.failBeforeCommit = true;
    await expectLater(send(verified), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).head!.copy, sale.copy);
    expect(remote.discarded, isNot(contains(sale.copy)));
    remote.failBeforeCommit = false;
    remote.failCleanup = true;
    await send(verified);
    final compact = (await remote.current()).head!;
    expect(compact.bytes, DriveReference.length);
    expect(compact.parents, isEmpty);
    expect(remote.discarded, isNot(contains(sale.copy)));
    remote.failCleanup = false;
    final restarted = CompanySync(a.sync.local, a.vault);
    await restarted.renew(remote, drive: drive);
    expect(remote.discarded, containsAll([base.copy, sale.copy]));
    expect(await a.sync.local.pendingCleanup(uid), isEmpty);
    expect(remote.discarded, isNot(contains(compact.copy)));
    await send(verified);
    expect((await remote.current()).head!.copy, compact.copy);
    a.write("INSERT INTO payments VALUES(2,45000)");
    await send(verified);
    expect((await remote.current()).head!.parents.single.copy, compact.copy);
    await a.sync.publish(remote, release: true, drive: drive);
    final version = await remote.current();
    expect(
        await b.sync
            .open(remote, fresh: true, drive: drive, recoverTag: version.tag),
        OpenCompany.restart);
    await b.restart();
    expect(b.shop.amount(), 50000);
    final db = sqlite3.open(b.shop.locations.resources.first.path);
    try {
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
      expect(
          db
              .select('SELECT SUM(amount) AS total FROM payments')
              .single['total'],
          50000);
    } finally {
      db.dispose();
    }
    expect(await File(copy.localPath!).exists(), isTrue);
  });

  test(
      'Drive checkpoint with Firebase payment and Drive photo restores once on the next PC',
      () async {
    const uid = 'driveTransfer';
    final remote = connect(uid);
    final drive = _Drive();
    await a.seed(uid);
    await b.seed(uid, empty: true);
    final original = File('${a.shop.locations.resources[2].path}/item.jpg');
    final rng = Random(71);
    final photo = List.generate(180000, (_) => rng.nextInt(256));
    await original.writeAsBytes(photo);
    await a.sync.publish(remote, enable: true, drive: drive);
    final first = (await remote.current()).head!;
    expect(first.bytes, DriveReference.length);
    expect(drive.files[first.copy]!.length, greaterThan(170000));
    a.write(
        "BEGIN; UPDATE stock_item_units SET status='Sold'; INSERT INTO payments VALUES(2,5000); COMMIT;");
    await a.sync.publish(remote, drive: drive);
    final update = (await remote.current()).head!;
    expect(update.parents.single.copy, first.copy);
    expect(update.bytes, inInclusiveRange(33, 30000));
    expect(drive.files.length, 1);
    photo[0] ^= 1;
    await original.writeAsBytes(photo);
    drive.fail = true;
    await expectLater(
        a.sync.publish(remote, drive: drive), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).head!.copy, update.copy);
    drive.fail = false;
    await a.sync.publish(remote, drive: drive);
    expect((await remote.current()).head!.bytes, DriveReference.length);
    await a.sync.publish(remote, drive: drive, release: true);
    final released = await remote.current();
    await expectLater(b.sync.open(remote, fresh: true, drive: drive),
        throwsA(isA<DriveRestoreRequired>()));
    expect(b.vault.value, isNull);
    final id = released.head!.chain.first.copy;
    final bytes = drive.files.remove(id)!;
    Future<OpenCompany> restore() => b.sync
        .open(remote, fresh: true, drive: drive, recoverTag: released.tag);
    await expectLater(restore(), throwsA(isA<SyncFailure>()));
    drive.files[id] = [0, 1, 2];
    await expectLater(restore(), throwsA(isA<SyncFailure>()));
    expect(b.vault.value, isNull);
    expect((await remote.current()).tag, released.tag);
    drive.files[id] = bytes;
    expect(await restore(), OpenCompany.restart);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false, drive: drive),
        OpenCompany.active);
    expect(await a.sync.offlineAllowed(uid), isFalse);
    final db = sqlite3.open(b.shop.locations.resources.first.path);
    try {
      expect(
          db.select('SELECT SUM(amount) AS paid FROM payments').single['paid'],
          10000);
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
      expect(db.select('SELECT * FROM bills').length, 1);
    } finally {
      db.dispose();
    }
    expect(
        await File('${b.shop.locations.resources[2].path}/item.jpg')
            .readAsBytes(),
        photo);
    await b.sync.publish(remote, drive: drive);
    expect(drive.files.keys, [(await remote.current()).head!.copy]);
  });

  test(
      'legacy sync migrates only after Drive succeeds and repairs a missing base',
      () async {
    const uid = 'driveMigration';
    final remote = connect(uid);
    final drive = _Drive()..fail = true;
    await a.seed(uid);
    await a.sync.publish(remote, enable: true);
    final old = await remote.current();
    await expectLater(
        a.sync.publish(remote, drive: drive), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).tag, old.tag);
    drive.fail = false;
    await a.sync.publish(remote, drive: drive);
    final migrated = (await remote.current()).head!;
    expect(migrated.parents, isEmpty);
    expect(migrated.bytes, DriveReference.length);
    await a.sync.publish(remote, drive: drive);
    expect((await remote.current()).head!.copy, migrated.copy);
    drive.files.clear();
    await a.sync.publish(remote, drive: drive);
    final repaired = (await remote.current()).head!;
    expect(repaired.copy, isNot(migrated.copy));
    expect(repaired.parents, isEmpty);
    expect(drive.files.keys, [repaired.copy]);
  });
  test(
      'device recovery waits for the previous grant and restores the last committed delta once',
      () async {
    const id = 'failedPC';
    final remote = _UnreliableCloud(connect(id))..shortGrant = true;
    await a.seed(id);
    await b.seed(id, empty: true);
    final original = File('${a.shop.locations.resources[2].path}/item.jpg');
    final rng = Random(15);
    final content = List.generate(180000, (_) => rng.nextInt(256));
    await original.writeAsBytes(content);
    await a.sync.publish(remote, enable: true);
    final baseline = await remote.current();
    a.write(
        "BEGIN; UPDATE stock_item_units SET status='Sold'; INSERT INTO payments VALUES(2,5000); COMMIT;");
    await a.sync.publish(remote);
    final updated = await remote.current();
    expect(updated.head!.parents.single.copy, baseline.head!.copy);
    expect(updated.head!.bytes, lessThan(baseline.head!.bytes ~/ 4));
    remote.shortGrant = false;
    // Simulate a disk reset where the prior device binding survived.
    await b.vault.save(a.vault.value!);
    await expectLater(
        b.sync.open(remote, fresh: true), throwsA(isA<RecoveryRequired>()));
    await expectLater(
        b.sync.freeze(remote, baseline.tag), throwsA(isA<SyncFailure>()));
    final frozen = await b.sync.freeze(remote, updated.tag);
    expect(frozen.head.frozen, isTrue);
    await expectLater(b.sync.open(remote, fresh: true, recoverTag: frozen.tag),
        throwsA(isA<RecoveryRequired>()));
    await expectLater(a.sync.renew(remote), throwsA(isA<BillingRevoked>()));
    expect(await a.sync.offlineAllowed(id), isFalse);
    final delay =
        frozen.head.until - DateTime.now().millisecondsSinceEpoch + 250;
    if (delay > 0) await Future<void>.delayed(Duration(milliseconds: delay));
    expect(await b.sync.open(remote, fresh: true, recoverTag: frozen.tag),
        OpenCompany.restart);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false), OpenCompany.active);
    expect(b.vault.value!.device, isNot(a.vault.value!.device));
    expect(await b.sync.offlineAllowed(id), isTrue);
    final db = sqlite3.open(b.shop.locations.resources[0].path);
    try {
      expect(db.select('SELECT * FROM bills').length, 1);
      expect(
          db.select('SELECT SUM(amount) AS paid FROM payments').single['paid'],
          10000);
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
      db.execute("INSERT INTO bills(id,amount) VALUES(2,9000)");
    } finally {
      db.dispose();
    }
    expect(
        await File('${b.shop.locations.resources[2].path}/item.jpg')
            .readAsBytes(),
        content);
    await b.sync.publish(remote);
    final received = await remote.current();
    await expectLater(a.sync.publish(remote), throwsA(isA<SyncFailure>()));
    await expectLater(
        a.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).tag, received.tag);
  });

  test(
      'incremental layers reproduce growth, deleted photos, changed page offsets and new receipts',
      () async {
    const id = 'pageChanges';
    final remote = connect(id);
    await a.seed(id);
    await b.seed(id, empty: true);
    final photo = File('${a.shop.locations.resources[2].path}/item.jpg');
    final extra = File('${photo.parent.path}/later.jpg');
    final rng = Random(12);
    await photo.writeAsBytes(List.generate(180000, (_) => rng.nextInt(256)));
    await extra.writeAsBytes([12, 23]);
    a.write(
        'CREATE TABLE ledger(id INTEGER PRIMARY KEY, value BLOB); INSERT INTO ledger VALUES(1,randomblob(100000));');
    await a.sync.publish(remote, enable: true);
    a.write(
        "INSERT INTO ledger VALUES(2,randomblob(25000)); UPDATE bills SET amount=15000;");
    await extra.delete();
    await a.sync.publish(remote);
    a.write(
        "DELETE FROM ledger WHERE id=2; VACUUM; UPDATE bills SET amount=17890;");
    await a.sync.publish(remote);
    final current = await remote.current();
    expect(current.head!.parents, hasLength(2));
    await a.sync.publish(remote, release: true);
    expect(await b.sync.open(remote, fresh: true), OpenCompany.restart);
    await b.restart();
    expect(b.shop.amount(), 17890);
    expect(
        await File('${b.shop.locations.resources[2].path}/later.jpg').exists(),
        isFalse);
  });
  test(
      'offline sale transfers as one invoice, sold tag and exact receipts in both directions',
      () async {
    const id = 'owner';
    final remote = connect(id);
    await a.seed(id);
    await b.seed(id, empty: true);
    await a.sync.publish(remote, enable: true);
    expect(await a.sync.offlineAllowed(id), isTrue);
    await expectLater(
        b.sync.open(remote, fresh: true), throwsA(isA<SyncFailure>()));
    a.write(
        "BEGIN; UPDATE stock_item_units SET status='Sold'; INSERT INTO payments VALUES(2,5000); COMMIT;");
    await a.sync.publish(remote);
    await a.sync.publish(remote, release: true);
    expect(await a.sync.offlineAllowed(id), isFalse);
    expect(await b.sync.open(remote, fresh: true), OpenCompany.restart);
    expect(await b.sync.offlineAllowed(id), isFalse);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false), OpenCompany.active);
    expect(await b.sync.offlineAllowed(id), isTrue);
    await expectLater(a.sync.publish(remote), throwsA(isA<SyncFailure>()));
    await expectLater(
        a.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    expect(b.shop.amount(), 10000);
    final db = sqlite3.open(b.shop.locations.resources[0].path);
    try {
      expect(db.select('SELECT * FROM bills').length, 1);
      expect(
          db.select('SELECT SUM(amount) AS paid FROM payments').single['paid'],
          10000);
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
    } finally {
      db.dispose();
    }
    b.write('UPDATE bills SET amount=12500');
    await b.sync.publish(remote, release: true);
    expect(await a.sync.open(remote, fresh: false), OpenCompany.restart);
    await a.restart();
    expect(await a.sync.open(remote, fresh: false), OpenCompany.active);
    expect(a.shop.amount(), 12500);
  }, timeout: const Timeout(Duration(minutes: 2)));
  test(
      'two simultaneous claims have exactly one winner, the live copy cannot be deleted',
      () async {
    final remote = connect('race');
    await a.seed('race');
    await a.sync.publish(remote, enable: true);
    await a.sync.publish(remote, release: true);
    final before = await remote.current();
    Future<bool> claim(String id) async {
      try {
        await remote.commit(before.tag, before.head!.claim(id));
        return true;
      } on SyncFailure {
        return false;
      }
    }

    final results = await Future.wait([
      claim(SyncBinding.first('race').device),
      claim(SyncBinding.first('race').device)
    ]);
    expect(results.where((won) => won).length, 1);
    await expectLater(
        remote.discard(before.head!.copy), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).head!.copy, before.head!.copy);
  });
  test('owner mismatch and pre-existing records are never overwritten',
      () async {
    final remote = connect('existing');
    await a.seed('existing');
    await b.seed('another');
    await expectLater(
        b.sync.publish(remote, enable: true), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).head, isNull);
    await a.sync.publish(remote, enable: true);
    await expectLater(
        b.sync.open(remote, fresh: false),
        throwsA(isA<SyncFailure>().having((e) => e.message, 'reason',
            contains('different business history'))));
    await a.sync.publish(remote, release: true);
    await expectLater(
        b.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    expect(b.shop.amount(), 10000);
  });
  test(
      'interrupted upload leaves the previous complete version usable and retryable',
      () async {
    final remote = _UnreliableCloud(connect('offline'));
    await a.seed('offline');
    await a.sync.publish(remote, enable: true);
    final last = await remote.current();
    await a.sync.publish(remote);
    expect((await remote.current()).tag, last.tag);
    a.write("UPDATE bills SET amount=12000");
    remote.interrupt = true;
    await expectLater(a.sync.publish(remote), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).tag, last.tag);
    expect(a.shop.amount(), 12000);
    expect(await a.sync.offlineAllowed('offline'), isTrue);
    remote.interrupt = false;
    await a.sync.publish(remote);
    expect((await remote.current()).head!.revision, 2);
  });
  test('a lost commit receipt does not repeat a payment after reconnection',
      () async {
    const id = 'receipt';
    final remote = _UnreliableCloud(connect(id));
    await a.seed(id);
    await b.seed(id, empty: true);
    await a.sync.publish(remote, enable: true);
    await a.sync.renew(remote, reserve: const Duration(hours: 24));
    final reserved = (await remote.current()).head!.until;
    expect(
        reserved,
        greaterThan(DateTime.now()
            .add(const Duration(hours: 23))
            .millisecondsSinceEpoch));
    a.write(
        "BEGIN; INSERT INTO payments VALUES(2,5000); UPDATE stock_item_units SET status='Sold'; COMMIT;");
    remote.loseReply = true;
    await expectLater(a.sync.publish(remote), throwsA(isA<SyncFailure>()));
    remote.loseReply = false;
    final acknowledged = await remote.current();
    expect(acknowledged.head!.until, reserved);
    expect(await a.sync.open(remote, fresh: false), OpenCompany.active);
    expect((await remote.current()).tag, acknowledged.tag);
    await a.sync.publish(remote, release: true);
    expect(await b.sync.open(remote, fresh: true), OpenCompany.restart);
    await b.restart();
    final db = sqlite3.open(b.shop.locations.resources.first.path);
    try {
      expect(
          db.select('SELECT SUM(amount) AS paid FROM payments').single['paid'],
          10000);
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
    } finally {
      db.dispose();
    }
  });
  test(
      'lost PC recovery from Drive waits for the grant and verifies the original owner',
      () async {
    const uid = 'driveLostPC';
    final remote = _UnreliableCloud(connect(uid))..shortGrant = true;
    final drive = _Drive();
    await a.seed(uid);
    await b.seed(uid, empty: true);
    await a.sync.publish(remote, enable: true, drive: drive);
    final version = await remote.current();
    remote.shortGrant = false;
    final frozen = await b.sync.freeze(remote, version.tag);
    await expectLater(
        b.sync.open(remote, fresh: true, drive: drive, recoverTag: frozen.tag),
        throwsA(isA<RecoveryRequired>()));
    await expectLater(a.sync.renew(remote), throwsA(isA<BillingRevoked>()));
    final remaining =
        frozen.head.until - DateTime.now().millisecondsSinceEpoch + 250;
    if (remaining > 0) {
      await Future<void>.delayed(Duration(milliseconds: remaining));
    }
    await expectLater(
        b.sync
            .open(remote, fresh: true, drive: _Drive(), recoverTag: frozen.tag),
        throwsA(isA<SyncFailure>()));
    expect(b.vault.value, isNull);
    expect(
        await b.sync
            .open(remote, fresh: true, drive: drive, recoverTag: frozen.tag),
        OpenCompany.restart);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false, drive: drive),
        OpenCompany.active);
    expect(b.shop.amount(), 10000);
  });
  test(
      'an interrupted Drive release is fenced before the billing PC signs in again',
      () async {
    const uid = 'releaseInterrupted';
    final remote = _UnreliableCloud(connect(uid));
    final drive = _Drive();
    await a.seed(uid);
    await a.sync.publish(remote, enable: true, drive: drive);
    final original = await remote.current();
    remote.failBeforeCommit = true;
    await expectLater(a.sync.publish(remote, release: true, drive: drive),
        throwsA(isA<SyncFailure>()));
    expect(a.vault.value!.access, BillingAccess.releasing);
    expect(await a.sync.offlineAllowed(uid), isFalse);
    remote.failBeforeCommit = false;
    expect(await a.sync.open(remote, fresh: false), OpenCompany.active);
    final accepted = await remote.current();
    expect(accepted.tag, isNot(original.tag));
    expect(accepted.head!.copy, original.head!.copy);
    expect(await a.sync.offlineAllowed(uid), isTrue);
    await expectLater(remote.commit(original.tag, original.head!),
        throwsA(isA<SyncFailure>()));
  });
  test('lost release reply cannot let the first laptop bill offline', () async {
    final remote = _UnreliableCloud(connect('lost'));
    await a.seed('lost');
    await b.seed('lost', empty: true);
    await a.sync.publish(remote, enable: true);
    remote.loseReply = true;
    await expectLater(
        a.sync.publish(remote, release: true), throwsA(isA<SyncFailure>()));
    expect(await a.sync.offlineAllowed('lost'), isFalse);
    remote.loseReply = false;
    expect(await b.sync.open(remote, fresh: true), OpenCompany.restart);
    await b.restart();
    expect(await b.sync.open(remote, fresh: false), OpenCompany.active);
    await expectLater(
        a.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
  });
  test('manual recovery cannot silently replace the newer cloud company',
      () async {
    final remote = connect('manual');
    await a.seed('manual');
    final copy = await BackupArchiveService(a.shop.locations, key: a.key)
        .create(a.shop.locations.local.path, a.shop.preferences.values);
    a.write('UPDATE bills SET amount=15000');
    await a.sync.publish(remote, enable: true);
    final latest = await remote.current();
    final restore = BackupRestoreService(a.shop.locations, a.shop.preferences,
        clearSession: () async {}, key: a.key);
    await restore.prepare(File(copy.localPath!));
    await a.restart();
    expect(a.shop.amount(), 10000);
    await expectLater(a.sync.publish(remote), throwsA(isA<SyncFailure>()));
    await expectLater(
        a.sync.publish(remote, release: true), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).tag, latest.tag);
    await a.sync.publish(remote, approveRestore: true);
    expect(await a.sync.local.needsReview(), isFalse);
    expect((await remote.current()).head!.revision, 2);
  });
  test(
      'shop changes during release keep billing and previous cloud version on A',
      () async {
    const uid = 'shopDuringRelease';
    final remote = _UnreliableCloud(connect(uid));
    await a.seed(uid);
    await a.sync.publish(remote, enable: true);
    final initial = await remote.current();
    remote.afterUpload = () =>
        a.write("UPDATE local_owner_account SET username='changed'", index: 1);
    await expectLater(
        a.sync.publish(remote, release: true), throwsA(isA<SyncFailure>()));
    expect((await remote.current()).tag, initial.tag);
    expect(await a.sync.offlineAllowed(uid), isTrue);
    remote.afterUpload = null;
    await a.sync.publish(remote, release: true);
    expect(await a.sync.offlineAllowed(uid), isFalse);
  });

  test('shop-only changes since release prevent a silent overwrite', () async {
    const uid = 'shopAfterRelease';
    final remote = connect(uid);
    await a.seed(uid);
    await a.sync.publish(remote, enable: true);
    await a.sync.publish(remote, release: true);
    a.write("UPDATE local_owner_account SET username='changed'", index: 1);
    await expectLater(
        a.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    expect(await a.sync.local.restore.pending.exists(), isFalse);
    expect((await remote.current()).head!.writer, SyncHead.released);
  });

  test(
      'timer retries an offline payment without manual sync or duplicate posting',
      () async {
    const uid = 'autoRetry';
    final initial = connect(uid);
    final drive = _Drive();
    await a.seed(uid);
    final random = Random(92);
    await File('${a.shop.locations.resources[2].path}/item.jpg')
        .writeAsBytes(List.generate(60000, (_) => random.nextInt(256)));
    await b.seed(uid, empty: true);
    await a.sync.publish(initial, enable: true, drive: drive);
    final baseline = (await initial.current()).head!;
    final runtime = SyncRuntime.isolated(a.sync,
        connect: (_) => connect(uid),
        drive: () => drive,
        interval: const Duration(milliseconds: 800));
    var offline = true;
    try {
      await runtime.start(() async {
        if (offline) throw const SocketException('offline');
        return const CloudSession(uid, 'owner@example.com', '', '');
      }, () => fail('Grant expired'));
      Future<void> until(bool Function() ready) async {
        final timer = Stopwatch()..start();
        while (!ready()) {
          if (timer.elapsed.inSeconds > 12) {
            fail('Retry timed out: ${runtime.error}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
      }

      await until(() => runtime.error != null && !runtime.busy);
      expect(runtime.grant.writable, isTrue);
      a.write(
          "BEGIN; UPDATE stock_item_units SET status='Sold'; INSERT INTO payments VALUES(2,5000); COMMIT;");
      expect((await initial.current()).head!.copy, baseline.copy);
      offline = false;
      await until(() => runtime.lastSent != null && !runtime.busy);
      expect(runtime.error, isNull);
      final synced = (await initial.current()).head!;
      expect(synced.revision, baseline.revision + 1);
      expect(synced.parents.single.copy, baseline.copy);
      final archive = BackupArchiveService(a.shop.locations, key: a.key);
      final backup = await archive.create(
          '${a.shop.directory.path}/online', await a.shop.preferences.read());
      final sent = runtime.lastSent;
      runtime.observeBackup(backup.uploaded('verified').verifiedSyncContent);
      await until(() => runtime.lastSent != sent && !runtime.busy);
      final compact = (await initial.current()).head!;
      expect(compact.parents, isEmpty);
      expect(compact.bytes, DriveReference.length);
      expect(compact.revision, synced.revision + 1);
    } finally {
      runtime.stop();
      runtime.grant.dispose();
      runtime.dispose();
    }
    await a.sync.publish(initial, drive: drive, release: true);
    expect(
        await b.sync.open(initial,
            fresh: true,
            drive: drive,
            recoverTag: (await initial.current()).tag),
        OpenCompany.restart);
    await b.restart();
    final db = sqlite3.open(b.shop.locations.resources.first.path);
    try {
      expect(db.select('SELECT SUM(amount) FROM payments').single.values.single,
          10000);
      expect(db.select('SELECT status FROM stock_item_units').single['status'],
          'Sold');
    } finally {
      db.dispose();
    }
  });

  test('corrupted download and later local edits block replacement', () async {
    final remote = _UnreliableCloud(connect('damaged'));
    await a.seed('damaged');
    await b.seed('damaged', empty: true);
    await a.sync.publish(remote, enable: true);
    await a.sync.publish(remote, release: true);
    remote.corrupt = true;
    await expectLater(
        b.sync.open(remote, fresh: true), throwsA(isA<SyncFailure>()));
    expect(await b.sync.local.restore.pending.exists(), isFalse);
    expect((await remote.current()).head!.writer, SyncHead.released);
    remote.corrupt = false;
    a.write("UPDATE bills SET amount=13500");
    await expectLater(
        a.sync.open(remote, fresh: false), throwsA(isA<SyncFailure>()));
    expect(a.shop.amount(), 13500);
  });
}
