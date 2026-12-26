import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_folder_catalog.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('same-name customers stay isolated across the entire backup', () async {
    final dir = await Directory.systemTemp.createTemp('lotus-browse-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/snapshot.sqlite');
    final db = sqlite3.open(file.path);
    try {
      db.execute("""
        CREATE TABLE customers(id INTEGER PRIMARY KEY, name TEXT);
        INSERT INTO customers VALUES (1,'Ramesh'),(2,'Ramesh');
        CREATE TABLE bills(id INTEGER PRIMARY KEY,bill_no TEXT,customer_id INTEGER,status TEXT,payment_status TEXT,due_amount REAL,final_amount REAL,paid_amount REAL);
        INSERT INTO bills VALUES(1,'S1',1,'ACTIVE','PAID',200,10000,10000),(2,'S10',2,'ACTIVE','PARTIAL',5000,10000,5000);
        CREATE TABLE bill_items(bill_id INTEGER,linked_stock_unit_id INTEGER);
        INSERT INTO bill_items VALUES(1,10),(2,11);
        CREATE TABLE stock_item_units(id INTEGER PRIMARY KEY,status TEXT);
        INSERT INTO stock_item_units VALUES(10,'Sold'),(11,'Available');
        CREATE TABLE girvi_loans(id INTEGER PRIMARY KEY, customer_id INTEGER);
        INSERT INTO girvi_loans VALUES(1,1),(11,2);
        CREATE TABLE girvi_payments(id INTEGER PRIMARY KEY,girvi_id INTEGER);
        INSERT INTO girvi_payments VALUES(1,1),(2,11);
        CREATE TABLE sales_orders(id INTEGER PRIMARY KEY,customer_id INTEGER,order_no TEXT);
        INSERT INTO sales_orders VALUES(1,1,'A'),(2,2,'AB');
        CREATE TABLE order_advances(id INTEGER PRIMARY KEY,order_id INTEGER);
        INSERT INTO order_advances VALUES(11,1),(12,2);
        CREATE TABLE cash_transactions(id INTEGER PRIMARY KEY,reference_type TEXT,reference_id TEXT);
        INSERT INTO cash_transactions VALUES(1,'BILL','S1#DUE#5'),(2,'BILL','S10#DUE#6'),
        (3,'GIRVI','GIRVI-1-PAY-2'),(4,'GIRVI','GIRVI-11'),(5,'ORDER','A#ADV#4'),(6,'ORDER','AB#ADV#3');
        CREATE TABLE suppliers(id INTEGER PRIMARY KEY);
      """);
    } finally {
      db.dispose();
    }
    final before = await file.readAsBytes();
    final catalog = BackupFolderCatalog(file.path);
    final folders = await catalog.folders(customer: 1);
    expect(
        folders.keys,
        containsAll([
          'Customers',
          'Sales & invoices',
          'Girvi',
          'Advance & bookings',
          'Dues & refunds',
          'Cash & bank',
          'Stock'
        ]));
    expect((await catalog.page('customers', search: 'Ramesh')).rows.length, 2);
    expect(
        (await catalog.page('cash_transactions', customer: 1))
            .rows
            .map((e) => e['id']),
        [5, 3, 1]);
    expect(
        (await catalog.page('order_advances', customer: 1)).rows.single['id'],
        11);
    expect(
        (await catalog.page('stock_item_units', customer: 1))
            .rows
            .single['status'],
        'Sold');
    expect(
        (await catalog.page('girvi_payments', customer: 1)).rows.single['id'],
        1);
    expect((await catalog.page(BackupFolderCatalog.due, customer: 1)).rows,
        isEmpty);
    expect(
        (await catalog.page(BackupFolderCatalog.due,
                customer: 2, search: 'S10'))
            .rows
            .single['current_due'],
        5000);
    await expectLater(
        catalog.page('suppliers', customer: 1), throwsFormatException);
    await expectLater(catalog.page('unknown'), throwsFormatException);
    expect(await file.readAsBytes(), before);
  });

  test('Drive replaces only a verified managed copy and refuses stale retries',
      () {
    BackupRecord copy(int n,
            {String? group = 'latest-v1-same',
            int missing = 0,
            bool checked = true}) =>
        BackupRecord(
            id: 'id$n',
            name: 'name',
            createdAt: DateTime.utc(2026, 1, n),
            size: 1,
            sha256: 'x',
            driveId: 'file$n',
            rotationGroup: group,
            automatic: group != null,
            confirmedAt: checked ? DateTime.utc(2026, 1, n) : null,
            missingMediaCount: missing);
    final rows = [
      copy(1, group: null),
      copy(2, group: 'latest-v1-other'),
      copy(3, missing: 1),
      copy(4, group: 'legacy'),
    ];
    expect(GoogleDriveBackupService.rotationTarget(copy(8), rows), isNull);
    rows.add(copy(5));
    expect(GoogleDriveBackupService.rotationTarget(copy(8), rows), 'file5');
    expect(GoogleDriveBackupService.rotationTarget(copy(8, missing: 1), rows),
        'file3');
    expect(GoogleDriveBackupService.rotationTarget(copy(8, group: null), rows),
        isNull);
    expect(() => GoogleDriveBackupService.rotationTarget(copy(4), rows),
        throwsStateError);
    rows.add(copy(6, checked: false));
    expect(() => GoogleDriveBackupService.rotationTarget(copy(8), rows),
        throwsStateError);
  });
}
