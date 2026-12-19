import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:drift/native.dart';
import 'package:lotus_erp/core/domain/money.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/database/db/migrations/database_migration_backup.dart';
import 'package:lotus_erp/features/finance/ledger/data/ledger_reconciliation.dart';

void main() {
  test('paise totals stay exact through opposing ledger entries', () {
    expect(Money.sum([0.1, 0.2, -0.3]), 0);
    expect(Money.sum(List.filled(10000, 0.01)), 100);
    expect(Money.sum([1.005, -0.005]), 1.0);
    expect(() => Money.rupees(double.nan), throwsArgumentError);
  });
  late Directory root;
  late File file;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('phase-two-');
    file = File('${root.path}/business.sqlite');
  });
  tearDown(() => root.delete(recursive: true));
  test('upgrade preserves and reports a reused booking without reposting it',
      () async {
    var db = AppDatabase.forTesting(NativeDatabase(file));
    // Recreate the pre-83 write rules on a disposable copy.
    await db.customStatement('DROP TRIGGER guard_bill_order_insert');
    await db.customStatement('DROP TABLE booking_receipt_splits');
    await db.customStatement(
        "INSERT INTO customers(id,name,mobile) VALUES(1,'Fixture','0000000000')");
    await db.customStatement('''
      INSERT INTO sales_orders(id,order_no,customer_id,item_name,status)
      VALUES(1,'BOOK-1',1,'Test ring','DELIVERED')
    ''');
    await db.customStatement(
        'INSERT INTO order_advances(id,order_id,amount_paid) VALUES(1,1,300)');
    await db.customStatement('''
      INSERT INTO cash_transactions(txn_id,txn_date,type,category,amount,
                                    payment_mode,reference_type,reference_id)
      VALUES('C-1',1,'INCOME','ADVANCE',300,'CASH','ORDER','BOOK-1#ADV#1')
    ''');
    for (final number in ['SALE-1', 'SALE-2']) {
      await db.customStatement('''
        INSERT INTO bills(bill_no,customer_id,source_advance_order_id,
                          advance_paid,paid_amount,final_amount)
        VALUES(?,1,1,300,300,300)
      ''', [number]);
    }
    await db.customStatement('PRAGMA user_version=82');
    await db.close();
    final backup = await DatabaseMigrationBackup.createIfNeeded(file, 83);
    expect(backup, isNotNull);
    for (var opening = 0; opening < 2; opening++) {
      db = AppDatabase.forTesting(NativeDatabase(file));
      expect(await db.select(db.bills).get(), hasLength(2));
      expect((await db.select(db.cashTransactions).getSingle()).amount, 300);
      await expectLater(
          db.customStatement(
              "INSERT INTO bills(bill_no,source_advance_order_id) VALUES('RETRY',1)"),
          throwsA(predicate(
              (e) => e.toString().contains('Booking already linked'))));
      await db.close();
    }
    final copy = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      final report = LedgerReview();
      LedgerReconciliation.inspect(copy, report);
      expect(report.findings, {
        'Booking reused or credit mismatch': ['BOOK-1']
      });
    } finally {
      copy.dispose();
    }
  });

  test('forward schema, broken foreign keys and partial snapshots fail closed',
      () async {
    final db = sqlite3.open(file.path);
    db.execute('PRAGMA user_version=85');
    db.dispose();
    await expectLater(
        DatabaseMigrationBackup.createIfNeeded(file, 83), throwsStateError);
    final old = sqlite3.open(file.path);
    old.execute(
        'PRAGMA user_version=82; PRAGMA foreign_keys=OFF; CREATE TABLE a(id INTEGER PRIMARY KEY); CREATE TABLE b(id INTEGER REFERENCES a(id)); INSERT INTO b VALUES(99)');
    old.dispose();
    await expectLater(
        DatabaseMigrationBackup.createIfNeeded(file, 83), throwsStateError);
    expect(root.listSync().where((e) => e.path.endsWith('.pending')), isEmpty);
  });

  test('schema upgrade archives old tables and review leaves records unchanged',
      () async {
    var db = AppDatabase.forTesting(NativeDatabase(file));
    await db.customStatement(
        'CREATE TABLE karigar_masters(id INTEGER PRIMARY KEY, info TEXT)');
    await db
        .customStatement("INSERT INTO karigar_masters VALUES(1,'retained')");
    await db.customStatement('PRAGMA user_version=82');
    await db.close();
    db = AppDatabase.forTesting(NativeDatabase(file));
    expect(
        (await db
                .customSelect('SELECT info FROM legacy_v83_karigar_masters')
                .getSingle())
            .data['info'],
        'retained');
    await db.ensureStockTransferSchema();
    await db.close();
    final shop = File('${root.path}/shop.db');
    final sql = sqlite3.open(shop.path);
    sql.execute('CREATE TABLE local_owner_account(id INTEGER PRIMARY KEY)');
    sql.dispose();
    final data = await file.readAsBytes();
    expect(LedgerReconciliation.review(file.path, shop.path).count, 0);
    expect(await file.readAsBytes(), data);
  });
}
