part of 'backup_folder_catalog.dart';

/// All joins follow stable IDs or typed document references, never names.
String? _customerLink(String table, Map<String, Set<String>> schema) {
  final fields = schema[table]!;
  if (table == 'customers' && fields.contains('id')) return 'b.id=?1';
  if (fields.contains('customer_id')) return 'b.customer_id=?1';
  bool has(String t, Set<String> keys) => schema[t]?.containsAll(keys) == true;
  String? linked(String child, String parent, [String key = 'id']) {
    if (!fields.contains(child) || !has(parent, {key, 'customer_id'})) {
      return null;
    }
    return 'b."$child" IN (SELECT "$key" FROM "$parent" WHERE customer_id=?1)';
  }

  if (fields.contains('bill_id')) return linked('bill_id', 'bills');
  if (fields.contains('girvi_id')) return linked('girvi_id', 'girvi_loans');
  if (fields.contains('purchase_voucher_id')) {
    return linked('purchase_voucher_id', 'purchase_vouchers');
  }
  if (fields.contains('return_voucher_id')) {
    return linked('return_voucher_id', 'return_vouchers');
  }
  if (table == 'order_advances') return linked('order_id', 'sales_orders');
  if (table == 'booking_receipt_splits') {
    return linked('booking_no', 'sales_orders', 'order_no');
  }
  if (table == 'girvi_item_photos' &&
      fields.contains('item_id') &&
      has('girvi_loan_items', {'id', 'girvi_id'}) &&
      has('girvi_loans', {'id', 'customer_id'})) {
    return 'b.item_id IN (SELECT item.id FROM girvi_loan_items item JOIN girvi_loans loan ON loan.id=item.girvi_id WHERE loan.customer_id=?1)';
  }
  if (table == 'stock_item_units' || table == 'stock_items') {
    final field = table == 'stock_items'
        ? 'linked_stock_item_id'
        : 'linked_stock_unit_id';
    if (fields.contains('id') &&
        has('bill_items', {field, 'bill_id'}) &&
        has('bills', {'id', 'customer_id'})) {
      return 'b.id IN (SELECT item.$field FROM bill_items item JOIN bills sale ON sale.id=item.bill_id WHERE sale.customer_id=?1)';
    }
  }
  if ((table == 'stock_movements' || table == 'stock_unit_status_events') &&
      fields.contains('source_type')) {
    final links = <String>[];
    void add(String kind, String parent, String number) {
      final path = fields.contains('source_id')
          ? linked('source_id', parent)
          : linked('source_number', parent, number);
      if (path != null) links.add("(b.source_type='$kind' AND $path)");
    }

    add('SALE', 'bills', 'bill_no');
    add('SALES_RETURN', 'return_vouchers', 'voucher_no');
    add('PURCHASE', 'purchase_vouchers', 'voucher_no');
    return links.isEmpty ? null : links.join(' OR ');
  }
  if ((table == 'cash_transactions' || table == 'bank_transactions') &&
      fields.containsAll({'reference_type', 'reference_id'})) {
    final links = <String>[];
    void match(
        String kind, String parent, String key, String prefix, String suffix) {
      if (!has(parent, {key, 'customer_id'})) return;
      final ref = "'$prefix'||p.$key";
      links.add(
          "(b.reference_type='$kind' AND EXISTS(SELECT 1 FROM $parent p WHERE p.customer_id=?1 AND (b.reference_id=($ref) OR instr(b.reference_id, $ref||'$suffix')=1)))");
    }

    match('BILL', 'bills', 'bill_no', '', '#');
    match('ORDER', 'sales_orders', 'order_no', '', '#ADV#');
    match('PURCHASE', 'purchase_vouchers', 'voucher_no', '', '#');
    match('GIRVI', 'girvi_loans', 'id', 'GIRVI-', '-');
    return links.isEmpty ? null : links.join(' OR ');
  }
  return null;
}
