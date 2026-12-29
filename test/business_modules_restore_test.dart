import 'dart:io';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:drift/native.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/inventory_grade_repository.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    show StockCategory;
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_stock_lookup_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_checkout_repository.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:lotus_erp/features/settings/backup_restore/application/company_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_isolate_jobs.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/restore_review.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'backup_restore_test_support.dart';
import 'google_drive_backup_test_support.dart';
import 'support/backup_module_data.dart';

Future<File> driveRoundTrip(BackupRecord record, Directory cache) async {
  final bytes = <int>[];
  final http = FakeBackupHttp((uri, method, headers, body) async {
    if (method == 'GET') {
      if (uri.queryParameters['alt'] == 'media') {
        return BackupHttpResponse(200, {}, Stream.value(bytes));
      }
      return backupJsonResponse({'files': []});
    }
    if (method == 'POST') {
      return backupJsonResponse({},
          headers: {'location': 'https://www.googleapis.com/upload/session'});
    }
    expect(method, 'PUT');
    bytes.addAll(body);
    return backupJsonResponse({
      'id': 'cloud-file',
      'size': '${bytes.length}',
      'md5Checksum': md5.convert(bytes).toString()
    });
  });
  final drive = GoogleDriveBackupService(
      auth: await connectedTestGoogle(http), http: http);
  final id = await drive.upload(record);
  return drive.download(record.uploaded(id).withoutLocalCopy(), cache);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late BackupTestPc source, target;
  late BackupArchiveService archives;
  late BackupRestoreService service;
  late BackupRecord old, latest;
  late String key;
  late MemoryBusinessPreferences prefs;
  late Map<String, Object> settings;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('lotus-module-restore-');
    source = BackupTestPc(Directory(p.join(root.path, 'original')));
    target = BackupTestPc(Directory(p.join(root.path, 'replacement')));
    await source.initialize(openModules: true);
    await target.initialize();
    source.seed();
    key = BackupCipher.generate();
    archives = BackupArchiveService(source.locations, key: key);
    final folder = source.locations.local.path;
    old = await archives.create(folder, {'currency': 'INR'});
    source.settleAndSell();
    settings = {
      'currency': 'INR',
      'profile': p.join(source.path('profile'), 'owner.jpg')
    };
    latest = await archives.create(folder, settings, previous: old);
    expect(latest.id, isNot(old.id));
    expect(latest.missingMediaCount, 0);
    prefs = MemoryBusinessPreferences();
    service = BackupRestoreService(target.locations, prefs,
        key: BackupCipher.generate(), clearSession: () async {});
  });
  tearDown(() async {
    await root.delete(recursive: true);
  });

  Future<RestoreReview> review(File file) async {
    final checked = await archives.verify(file);
    try {
      return await RestoreReview.read(target.locations, checked, file);
    } finally {
      await checked.directory.delete(recursive: true);
    }
  }

  Future<void> apply(File file, RestoreReview r, {bool fresh = false}) async {
    await service.prepare(file,
        recoveryKey: key,
        expectedHash: r.digest,
        emptyOnly: fresh,
        currentFingerprint: r.current.fingerprint);
    expect(await service.applyPending(), isTrue);
    expect(await service.applyPending(), isFalse);
  }

  void checkLatest() {
    final expected = source.snapshot();
    final actual = target.snapshot();
    expect(actual.keys, unorderedEquals(expected.keys));
    for (final entry in expected.entries) {
      expect(actual[entry.key], entry.value, reason: entry.key);
    }
    expect(prefs.values, {
      'currency': 'INR',
      'profile': p.join(target.path('profile'), 'owner.jpg')
    });
    for (final resource
        in source.locations.resources.where((r) => !r.isDatabase)) {
      final dir = Directory(resource.path);
      if (!dir.existsSync()) continue;
      for (final file in dir.listSync(recursive: true).whereType<File>()) {
        final copy = File(p.join(
            target.path(resource.id), p.relative(file.path, from: dir.path)));
        expect(copy.readAsBytesSync(), file.readAsBytesSync(),
            reason: file.path);
      }
    }
    target.use('business', (db) {
      Object? value(String sql) => db.select(sql).single.values.single;
      expect(value("SELECT COUNT(DISTINCT bill_no) FROM bills"), 2);
      expect(value("SELECT COUNT(*) FROM bills"), 2);
      expect(value('SELECT SUM(due_amount) FROM bills'), 0);
      expect(value('SELECT SUM(amount_paid) FROM order_advances'), 2000);
      expect(value('SELECT SUM(advance_paid) FROM bills'), 2000);
      expect(value('SELECT SUM(amount) FROM girvi_payments'), 20200);
      expect(value('SELECT SUM(quantity_delta) FROM stock_movements'), 8);
      expect(value('SELECT SUM(quantity) FROM stock_items'), 8);
      expect(
          value(
              "SELECT COUNT(*) FROM stock_item_units WHERE status='Available'"),
          8);
      expect(value("SELECT COUNT(*) FROM stock_item_units WHERE status='Sold'"),
          2);
      expect(value('SELECT COUNT(DISTINCT huid) FROM stock_item_units'), 10);
    });
  }

  test('latest local point restores every module twice without duplicates',
      () async {
    final store = BackupStore(source.locations);
    await store.put(latest);
    await store.put(old);
    final repeated = await archives
        .create(source.locations.local.path, settings, previous: latest);
    await store.put(repeated);
    expect((await store.records()).map((r) => r.id), [latest.id, old.id]);
    final file = File((await store.records()).first.localPath!);
    final recovery = CompanyRecovery(target.locations);
    final preview = await recovery.preview(file, key,
        ownerId: 'owner', verifiedSubject: 'subject');
    expect(preview.id, latest.id);
    expect(preview.review.saved.totals, containsPair('Available tags', 8));
    expect(preview.review.saved.totals, containsPair('Invoice dues (₹)', 0));
    await apply(file, preview.review, fresh: true);
    checkLatest();
    await apply(file, await review(file));
    checkLatest();
    final db =
        AppDatabase.forTesting(NativeDatabase(File(target.path('business'))));
    try {
      final lookup = PosStockLookupRepository(db: db);
      for (var i = 1; i <= 10; i++) {
        final code = 'AB${i.toString().padLeft(4, '0')}';
        final found =
            await lookup.findExactByHuid(query: code, metal: MetalType.gold);
        expect(found?.stockUnitId, i <= 2 ? null : i, reason: code);
        final hits =
            await lookup.searchByHuid(query: code, metal: MetalType.gold);
        expect(hits.map((h) => h.stockUnitId), i <= 2 ? isEmpty : equals([i]),
            reason: code);
      }
      final inventory = InventoryGradeRepository(db);
      final grade = (await inventory.summaries(StockCategory.gold)).single;
      expect(grade.availableUnits, 8);
      expect(grade.soldUnits, 2);
      final units = await inventory.units(StockCategory.gold, grade.gradeLabel);
      expect(units.length, 10);
      for (final unit in units) {
        expect(unit.huidList, unit.huid, reason: unit.unitCode);
      }
    } finally {
      await db.close();
    }
  });
  test(
      'after recovery POS sells a returned piece only once and blocks a stale restore',
      () async {
    final file = File(latest.localPath!);
    final preview = await CompanyRecovery(target.locations)
        .preview(file, key, ownerId: 'owner');
    await apply(file, preview.review, fresh: true);
    final current = await review(file);
    await service.prepare(file,
        recoveryKey: key, currentFingerprint: current.current.fingerprint);
    final db =
        AppDatabase.forTesting(NativeDatabase(File(target.path('business'))));
    final item = SaleItemModel(metal: MetalType.gold);
    try {
      final lookup = PosStockLookupRepository(db: db);
      final returned = (await lookup.findExactByHuid(
          query: 'AB0003', metal: MetalType.gold))!;
      item.descCtrl.text = returned.itemName;
      item.pcsCtrl.text = '1';
      item.grossCtrl.text = '1';
      item.rateCtrl.text = '10000';
      item.purityCtrl.text = '80';
      item.huidCtrl.text = 'AB0003';
      item.attachStockReference(
          stockItemId: returned.stockItemId,
          stockUnitId: returned.stockUnitId,
          stockUnitCost: returned.unitCost,
          sku: returned.sku);
      final total = item.totalValue;
      expect(total, greaterThan(0));
      final checkout = PosCheckoutRepository(db: db);
      Future<PosCheckoutCommitResult> sell(String number) =>
          checkout.finalizeSale(
              customerId: 1,
              invoice: PosInvoiceModel(
                  invoiceNumber: number,
                  invoiceDate: DateTime(2026, 7, 18),
                  billType: BillType.normal,
                  billingMode: BillingMode.retail,
                  shopName: 'Test Shop',
                  shopAddress: 'Delhi',
                  shopPhone: '9000000001',
                  shopGstin: '',
                  customerName: 'Ramesh',
                  customerMobile: '9000000002',
                  customerCity: 'Delhi',
                  customerPan: '',
                  customerGstin: '',
                  tradeInMode: TradeInAdjustMode.cashAdjust,
                  saleItems: [item],
                  tradeInItems: const [],
                  grossAmount: total,
                  discountAmount: 0,
                  taxableAmount: total,
                  cgst: 0,
                  sgst: 0,
                  totalGst: 0,
                  totalTradeInDeduction: 0,
                  grandTotal: total,
                  cashPaid: total,
                  upiPaid: 0,
                  cardPaid: 0,
                  advancePaid: 0,
                  balanceDue: 0,
                  totalMakingCharge: 0));
      final issued = await sell('TS-26-003');
      expect(issued.billId, 3);
      expect(
          await lookup.findExactByHuid(query: 'AB0003', metal: MetalType.gold),
          isNull);
      await expectLater(sell('TS-26-004'), throwsStateError);
    } finally {
      item.dispose();
      await db.close();
    }
    await expectLater(service.applyPending(), throwsStateError);
    target.use('business', (db) {
      expect(db.select('SELECT COUNT(*) FROM bills').single.values.single, 3);
      expect(
          db.select('SELECT quantity FROM stock_items').single['quantity'], 7);
      expect(
          db
              .select('SELECT SUM(quantity_delta) FROM stock_movements')
              .single
              .values
              .single,
          7);
      expect(
          db
              .select(
                  "SELECT COUNT(*) FROM stock_item_units WHERE status='Available'")
              .single
              .values
              .single,
          7);
    });
  });
  test(
      'melting dispatch, receipt and raw lot survive backup and repeated restore',
      () async {
    AppDatabase open(BackupTestPc pc) =>
        AppDatabase.forTesting(NativeDatabase(File(pc.path('business'))));
    Future<bool> current(BackupRecord record) =>
        CheckLogoutBackupJob(source.locations, record, settings,
                key: key, trustDrive: false)
            .call();
    final db = open(source);
    try {
      await db.customStatement(
          "UPDATE bill_old_gold_items SET gross_weight=2,net_weight=2,purity=90,fine_weight=1.8 WHERE bill_id=1");
      final repo = DriftCustomerMetalPurchaseLedgerRepository(db);
      final batch = await repo.createMeltingBatch(
          metalType: 'GOLD', entries: await repo.fetchLedger());
      final sent = await archives.create(source.locations.local.path, settings,
          previous: latest);
      expect(await current(sent), isTrue);
      await repo.recordReceipt(batch,
          receivedMg: 1850, purityMilliPercent: 96000, note: 'Assay');
      expect(await current(sent), isFalse);
      final received = await archives
          .create(source.locations.local.path, settings, previous: sent);
      await repo.verifyAndPost((await repo.meltingBatches()).single,
          note: 'Checked');
      expect(await current(received), isFalse);
    } finally {
      await db.close();
    }
    final closed = await archives.create(source.locations.local.path, settings);
    final file = File(closed.localPath!);
    for (var copy = 0; copy < 2; copy++) {
      if (copy == 0) {
        final preview = await CompanyRecovery(target.locations)
            .preview(file, key, ownerId: 'owner');
        await apply(file, preview.review, fresh: true);
      } else {
        await apply(file, await review(file));
      }
      final restored = open(target);
      try {
        final ledger = DriftCustomerMetalPurchaseLedgerRepository(restored);
        final batch = (await ledger.meltingBatches()).single;
        expect(batch.recoveredFineMg, 1776);
        expect(batch.fineLossMg, 24);
        expect(batch.lotNumber, 'RAW-${batch.number}');
        expect((await ledger.fetchLedger()).single.isMeltingClosed, isTrue);
        await expectLater(
            ledger.verifyAndPost(batch, note: 'Retry'), throwsStateError);
      } finally {
        await restored.close();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
  test('last committed WAL sale restores zero stock, even with the source open',
      () async {
    final file = File(latest.localPath!);
    final preview = await CompanyRecovery(target.locations)
        .preview(file, key, ownerId: 'owner');
    await apply(file, preview.review, fresh: true);
    Future<bool> isCurrent(BackupRecord record) =>
        CheckLogoutBackupJob(source.locations, record, settings,
                key: key, trustDrive: false)
            .call();
    expect(await isCurrent(latest), isTrue);
    source.issued(IssuedInvoiceKind.sales, 3, 'INV-3');
    final db = sqlite3.open(source.path('business'));
    try {
      db.execute('PRAGMA journal_mode=WAL');
      db.execute('PRAGMA wal_autocheckpoint=0');
      db.execute("""
        BEGIN;
        INSERT INTO bills(id,bill_no,customer_id,final_amount,paid_amount,cash_paid,payment_status,bill_date)
          VALUES(3,'INV-3',1,80000,80000,80000,'PAID',1772582400);
        INSERT INTO bill_items(bill_id,line_no,item_name,quantity,item_total,linked_stock_item_id,linked_stock_unit_id)
          SELECT 3,id-2,'Ring',1,10000,1,id FROM stock_item_units WHERE status='Available';
        INSERT INTO cash_transactions(txn_id,txn_date,type,category,amount) VALUES('C7',1772582400,'IN','SALE',80000);
        UPDATE stock_item_units SET status='Sold',sold_at=1772582400 WHERE status='Available';
        UPDATE stock_items SET quantity=0,status='Sold';
        INSERT INTO stock_movements(stock_item_id,movement_type,source_type,source_id,sku_snapshot,metal_type_snapshot,item_name_snapshot,quantity_delta,occurred_at)
          VALUES(1,'SALE','SALE',3,'SKU-1','Gold','Ring',-8,1772582400);
        COMMIT;
      """);
      expect(
          File('${source.path('business')}-wal').lengthSync(), greaterThan(0));
      expect(await isCurrent(latest), isFalse);
      final sold = await archives.create(source.locations.local.path, settings,
          previous: latest);
      expect(sold.id, isNot(latest.id));
      expect(await isCurrent(sold), isTrue);
      expect(sold.missingMediaCount, 0);
      final finalCopy = File(sold.localPath!);
      final r = await review(finalCopy);
      expect(r.current.totals['Available tags'], 8);
      expect(r.saved.totals['Available tags'], 0);
      await apply(finalCopy, r);
      expect(target.snapshot(), source.snapshot());
      target.use('business', (db) {
        expect(
            db
                .select('SELECT SUM(quantity_delta) FROM stock_movements')
                .single
                .values
                .single,
            0);
        expect(db.select('SELECT quantity FROM stock_items').single['quantity'],
            0);
        expect(
            db.select(
                "SELECT id FROM stock_item_units WHERE status='Available'"),
            isEmpty);
      });
    } finally {
      db.dispose();
    }
  });

  test('failed restore of an older point rolls back all tables and attachments',
      () async {
    final file = File(latest.localPath!);
    final preview = await CompanyRecovery(target.locations)
        .preview(file, key, ownerId: 'owner');
    await apply(file, preview.review, fresh: true);
    final older = File(old.localPath!);
    final r = await review(older);
    await service.prepare(older,
        recoveryKey: key, currentFingerprint: r.current.fingerprint);
    prefs.failOnce = true;
    await expectLater(service.applyPending(), throwsStateError);
    expect(await service.applyPending(), isFalse);
    checkLatest();
  });

  test('shop-only changes are visible and edits after approval survive restart',
      () async {
    final file = File(latest.localPath!);
    final checked = await archives.verify(file);
    try {
      final initial = await RestoreReview.read(source.locations, checked, file);
      expect(initial.differs, isFalse);
      final restore = BackupRestoreService(source.locations, prefs,
          key: key, clearSession: () async {});
      await restore.prepare(file,
          currentFingerprint: initial.current.fingerprint);
      source.use(
          'shop', (db) => db.execute("UPDATE shop_address SET city='Pune'"));
      final edited = await RestoreReview.read(source.locations, checked, file);
      expect(edited.differs, isTrue);
      await expectLater(restore.applyPending(), throwsStateError);
      expect(
          source.use(
              'shop',
              (db) =>
                  db.select('SELECT city FROM shop_address').single['city']),
          'Pune');
    } finally {
      await checked.directory.delete(recursive: true);
    }
  });
  test('Drive download replaces older records, without adding both balances',
      () async {
    final first = File(old.localPath!);
    final r = await CompanyRecovery(target.locations)
        .preview(first, key, ownerId: 'owner');
    expect(r.review.saved.totals['Invoice dues (₹)'], 5000);
    expect(r.review.saved.totals['Available tags'], 10);
    await apply(first, r.review, fresh: true);
    final file =
        await driveRoundTrip(latest, await root.createTemp('download-'));
    final updated = await review(file);
    expect(updated.differs, isTrue);
    await apply(file, updated);
    checkLatest();
  });
}
