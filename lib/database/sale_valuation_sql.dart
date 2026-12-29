/// SQL for historic invoices. Use the saved tax-exclusive, discounted line
/// value when present. A zero snapshot can also mean a pre-snapshot invoice.
String saleNetValueSql(String line, String bill) => '''
  CASE
    WHEN $line.invoice_value_snapshot <> 0 OR $line.taxable_amount_snapshot <> 0
      OR ($bill.total_amount > 0 AND $bill.discount >= $bill.total_amount)
      THEN $line.taxable_amount_snapshot
    ELSE $line.item_total
  END
''';

/// Old retail sales can omit purity. Infer a missing link only when the
/// stock item identifies a single unit of the right metal.
String saleStockUnitSql(String line) => '''
  COALESCE($line.linked_stock_unit_id, (
    SELECT MIN(candidate.id)
    FROM stock_item_units candidate
    WHERE candidate.stock_item_id = $line.linked_stock_item_id
      AND upper(trim(candidate.metal_type)) = upper(trim($line.metal_type))
    HAVING COUNT(*) = 1
  ))
''';

String saleStockFineSql(String line, String unit) => '''
  COALESCE(NULLIF($line.fine_weight, 0),
    $line.net_weight * COALESCE(NULLIF($unit.purity_percent, 0) / 100.0,
      $unit.actual_fine_weight / NULLIF($unit.net_weight, 0)), 0)
''';
