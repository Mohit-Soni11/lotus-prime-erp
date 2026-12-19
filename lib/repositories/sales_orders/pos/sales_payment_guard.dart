import 'package:drift/drift.dart';
import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:lotus_erp/database/db/app_database.dart';

/// All write-side checks run in the checkout transaction.
class SalesPaymentGuard {
  const SalesPaymentGuard(this.db);
  final AppDatabase db;

  Future<String> claimBooking({
    required int orderId,
    required String? orderNumber,
    required String invoiceNumber,
    required int? customerId,
    required double credit,
  }) async {
    final order = await (db.select(db.salesOrders)
          ..where((o) => o.id.equals(orderId)))
        .getSingleOrNull();
    if (order == null ||
        order.customerId != customerId ||
        (orderNumber != null && order.orderNo != orderNumber)) {
      throw StateError(
          'Booking details changed. Reload the customer and booking.');
    }
    final advances = await (db.select(db.orderAdvances)
          ..where((a) => a.orderId.equals(orderId)))
        .get();
    final paid = advances.fold<int>(
        0, (sum, row) => sum + RupeePrecision.paise(row.amountPaid));
    if (paid != RupeePrecision.paise(credit)) {
      throw StateError(
          'Apply the exact recorded booking advance before checkout.');
    }

    final claimed = await db.customUpdate(
      '''
      UPDATE sales_orders SET status = 'DELIVERED', notes = CASE WHEN COALESCE(notes,'') = '' THEN '' ELSE notes || char(10) END || ?, updated_at = ?
      WHERE id = ? AND status IN ('PENDING','READY')
        AND NOT EXISTS (SELECT 1 FROM bills WHERE source_advance_order_id = ?)
        AND NOT EXISTS (SELECT 1 FROM return_vouchers
          WHERE source_type = 'ADVANCE_BOOKING' AND source_id = ? AND status <> 'VOIDED')
      ''',
      variables: [
        Variable.withString('Converted to sales invoice $invoiceNumber'),
        Variable.withDateTime(DateTime.now()),
        Variable.withInt(orderId),
        Variable.withInt(orderId),
        Variable.withInt(orderId),
      ],
      updates: {db.salesOrders},
    );
    if (claimed != 1) {
      throw StateError(
          'Booking already used or cancelled. Reload the booking.');
    }
    return order.orderNo;
  }

  Future<double> laterReceipts(String billNumber) async {
    final prefix = '$billNumber#DUE#';
    final row = await db.customSelect('''
      SELECT COALESCE(SUM(CAST(ROUND(amount * 100) AS INTEGER)), 0) AS paid FROM (
        SELECT amount FROM cash_transactions
          WHERE reference_type = 'BILL' AND category = 'DUE_COLLECTION'
          AND is_voided = 0 AND instr(reference_id, ?) = 1
        UNION ALL
        SELECT amount FROM bank_transactions
          WHERE reference_type = 'BILL' AND category = 'DUE_COLLECTION'
          AND is_voided = 0 AND instr(reference_id, ?) = 1
      )
    ''', variables: [
      Variable.withString(prefix),
      Variable.withString(prefix)
    ]).getSingle();
    return row.read<int>('paid') / 100;
  }
}
