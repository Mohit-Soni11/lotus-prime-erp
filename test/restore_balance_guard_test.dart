import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/restore_review.dart';
import 'backup_restore_test_support.dart';

void main() {
  late BackupFixture shop;
  late BackupArchiveService archives;
  late BackupRestoreService restore;
  late File old;
  late File latest;

  void update(String sql) {
    final db = sqlite3.open(shop.locations.resources.first.path);
    try {
      db.execute(sql);
    } finally {
      db.dispose();
    }
  }

  Future<File> save() async => File((await archives.create(
          shop.locations.local.path, shop.preferences.values))
      .localPath!);
  Future<RestoreReview> review(File source) async {
    final checked = await archives.verify(source);
    try {
      return await RestoreReview.read(shop.locations, checked, source);
    } finally {
      await checked.directory.delete(recursive: true);
    }
  }

  setUp(() async {
    shop = BackupFixture(
        await Directory.systemTemp.createTemp('lotus-balance-check-'));
    await shop.seed(amount: 10000);
    archives = BackupArchiveService(shop.locations);
    restore = BackupRestoreService(shop.locations, shop.preferences,
        clearSession: () async {});
    update("""
      ALTER TABLE bills ADD COLUMN due_amount REAL DEFAULT 5000;
      ALTER TABLE bills ADD COLUMN final_amount REAL DEFAULT 10000;
      ALTER TABLE bills ADD COLUMN paid_amount REAL DEFAULT 5000;
      ALTER TABLE bills ADD COLUMN payment_status TEXT DEFAULT 'PARTIAL';
      ALTER TABLE bills ADD COLUMN status TEXT DEFAULT 'ACTIVE';
      ALTER TABLE bills ADD COLUMN customer_name TEXT DEFAULT 'Ramesh';
      CREATE TABLE stock_item_units (unit_code TEXT UNIQUE, status TEXT);
      INSERT INTO stock_item_units VALUES ('RING-1','Available');
      CREATE TABLE girvi_loans(id INTEGER PRIMARY KEY, status TEXT);
      INSERT INTO girvi_loans VALUES (1,'ACTIVE');
      CREATE TABLE sales_orders(id INTEGER PRIMARY KEY, status TEXT);
      INSERT INTO sales_orders VALUES (1,'PENDING');
      CREATE TABLE cash_transactions(id INTEGER PRIMARY KEY,amount REAL);
      INSERT INTO cash_transactions VALUES (1,5000);
    """);
    old = await save();
    update("""
      BEGIN;
      INSERT INTO cash_transactions VALUES (2,5000);
      UPDATE bills SET due_amount=0, paid_amount=10000, payment_status='PAID';
      UPDATE stock_item_units SET status='Sold';
      UPDATE girvi_loans SET status='CLOSED';
      UPDATE sales_orders SET status='DELIVERED';
      COMMIT;
    """);
    latest = await save();
  });
  tearDown(() async => shop.directory.delete(recursive: true));

  test('same invoice count still warns about a paid bill and sold stock',
      () async {
    final r = await review(old);
    expect(r.currentBills, r.savedBills);
    expect(r.differs, isTrue);
    expect(r.current.totals['Invoice dues (₹)'], 0);
    expect(r.saved.totals['Invoice dues (₹)'], 5000);
    for (final name in ['Available tags', 'Active girvi', 'Pending orders']) {
      expect(r.current.totals[name], 0);
      expect(r.saved.totals[name], 1);
    }
  });
  test('settled and cancelled bills never inflate dues in the restore preview',
      () async {
    update("""
      UPDATE bills SET due_amount=5000;
      INSERT INTO bills(id,status,due_amount) VALUES(2,'CANCELLED',6000);
    """);
    final r = await review(latest);
    expect(r.current.totals['Invoice dues (₹)'], 0);
    expect(r.differs, isTrue);
  });
  test(
      'repeated restore of the latest backup preserves one bill and both payments',
      () async {
    for (var i = 0; i < 2; i++) {
      final before = await review(latest);
      await restore.prepare(latest,
          expectedHash: before.digest,
          currentFingerprint: before.current.fingerprint);
      expect(await restore.applyPending(), isTrue);
      final r = await review(latest);
      expect(r.differs, isFalse);
      expect(r.currentBills, 1);
      expect(r.current.totals['Cash entries'], 2);
      expect(r.current.totals['Invoice dues (₹)'], 0);
      expect(r.current.totals['Available tags'], 0);
    }
  });
  test('changed records after confirmation block an older snapshot at boot',
      () async {
    final r = await review(old);
    await restore.prepare(old, currentFingerprint: r.current.fingerprint);
    update("UPDATE bills SET customer_name='Updated name'");
    await expectLater(restore.applyPending(), throwsStateError);
    final preserved = await review(latest);
    expect(preserved.differs, isTrue);
    expect(preserved.current.totals['Available tags'], 0);
    expect(preserved.current.totals['Invoice dues (₹)'], 0);
    expect(await restore.pending.exists(), isFalse);
  });
}
