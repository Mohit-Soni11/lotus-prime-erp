import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_checkout_repository.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart'
    as pos;

void main() {
  test('Next invoice sequence on larger ledgers', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = PosCheckoutRepository(db: db);
    int next = 1;
    for (final size in [100, 10000, 50000]) {
      await db.customStatement(
          "WITH RECURSIVE data(i) AS (SELECT $next UNION ALL SELECT i+1 FROM data WHERE i<$size) INSERT INTO bills(bill_no,bill_type,final_amount,paid_amount) SELECT 'AJ-SI-26-'||printf('%03d',i),'NORMAL',100,100 FROM data");
      next = size + 1;
      final times = <int>[];
      for (var i = 0; i < 6; i++) {
        final w = Stopwatch()..start();
        final number = await repo.fetchNextInvoiceSequence(
            shopInitials: 'AJ',
            financialYear: '26',
            billType: pos.BillType.normal);
        final elapsed = w.elapsedMicroseconds;
        expect(number, next);
        if (i > 0) times.add(elapsed);
      }
      times.sort();
      stdout.writeln(
          'invoice_count=$size next=$next median_ms=${times[2] / 1000}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
