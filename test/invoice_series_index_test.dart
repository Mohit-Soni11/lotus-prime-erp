import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/database/db/schema/invoice_series_sql.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart'
    as pos;
import 'package:lotus_erp/repositories/sales_orders/pos/pos_checkout_repository.dart';

void main() {
  late AppDatabase db;
  late PosCheckoutRepository repo;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = PosCheckoutRepository(db: db);
    addTearDown(db.close);
  });

  Future<void> bill(String number, [String type = 'NORMAL']) => db.customStatement(
      'INSERT INTO bills(bill_no,bill_type,final_amount,paid_amount) VALUES (?,?,1,1)',
      [number, type]);
  Future<int> next([pos.BillType type = pos.BillType.normal]) =>
      repo.fetchNextInvoiceSequence(
          shopInitials: 'AJ', financialYear: '26', billType: type);
  test(
      'series uses numeric order, preserves normalized imports and ignores invalid suffixes',
      () async {
    for (final n in [
      'AJ-SI-26-999',
      'AJ-SI-26-1000',
      ' ajx-si-26-001001 ',
      'AJ-SI-26-1024x',
      'AJ-SI-26-2000.2',
      'AJ-SI-26-999999999999999999999999999',
      'AA-SI-26-7000',
      'AJ-SI-25-1234',
      'AJ-26-3210',
      'AJ-SI-26-',
      'AJ%X-SI-26-8000'
    ]) {
      await bill(n);
    }
    await bill('AJ-TI-26-099', 'GST');
    expect(await next(), 1002);
    expect(await next(pos.BillType.gst), 100);
    await bill('AJ-SI-26-1002', 'GST');
    expect(await next(), 1003);
  });
  test('invoice sequence uses the index and follows transaction rollback',
      () async {
    final plan = await db.customSelect(
        'EXPLAIN QUERY PLAN ${InvoiceSeriesSql.latest}',
        variables: [
          Variable.withString('AJ-SI-26-'),
          Variable.withInt(0)
        ]).get();
    expect(plan.map((r) => r.read<String>('detail')).join(' '),
        contains('idx_bills_series_sequence'));
    await bill('AJ-SI-26-010');
    await expectLater(db.transaction(() async {
      await bill('AJ-SI-26-011');
      expect(await next(), 12);
      throw StateError('rollback test');
    }), throwsStateError);
    expect(await next(), 11);
  });
}
