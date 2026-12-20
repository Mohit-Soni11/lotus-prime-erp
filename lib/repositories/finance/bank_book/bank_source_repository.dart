import 'package:lotus_erp/database/db/app_database.dart';
import 'package:drift/drift.dart' show Variable;

class BankSourceRepository {
  final AppDatabase db;
  BankSourceRepository({AppDatabase? database})
      : db = database ?? AppDatabase();
  Future<Bill?> bill(String reference) =>
      (db.select(db.bills)..where((row) => row.billNo.equals(reference)))
          .getSingleOrNull();
  Future<SalesOrder?> order(String reference) =>
      (db.select(db.salesOrders)..where((row) => row.orderNo.equals(reference)))
          .getSingleOrNull();
  Future<GirviLoan?> loan(int loanId) =>
      (db.select(db.girviLoans)..where((row) => row.id.equals(loanId)))
          .getSingleOrNull();
  Future<GirviLoan?> loanByTicket(String ticket) =>
      (db.select(db.girviLoans)..where((row) => row.ticketNo.equals(ticket)))
          .getSingleOrNull();
  Future<({int id, int? supplierId, int? customerId, String sourceType})?>
      purchase(String reference) async {
    final row = await db.customSelect(
      'SELECT id, source_type, supplier_id, customer_id FROM purchase_vouchers WHERE voucher_no = ? LIMIT 1',
      variables: [Variable.withString(reference)],
    ).getSingleOrNull();
    if (row == null) return null;
    return (
      id: row.read<int>('id'),
      supplierId: row.readNullable<int>('supplier_id'),
      customerId: row.readNullable<int>('customer_id'),
      sourceType: row.read<String>('source_type')
    );
  }
}
