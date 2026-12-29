import 'package:lotus_erp/database/sale_valuation_sql.dart';

// Common read model for the desk, grade and batch queries. Returns are posted
// per invoice line. Voiding the voucher makes the original sale visible again.
// For old POS lines without a unit id only resolve a unique matching stock unit.
final valuationSaleLines = '''
  (
    SELECT line.*,
      ${saleStockUnitSql('line')} AS resolved_unit_id,
      ${saleNetValueSql('line', 'bill')} AS net_sale
    FROM bill_items line
    JOIN bills bill ON bill.id = line.bill_id
    WHERE upper(trim(COALESCE(bill.status,'ACTIVE'))) NOT IN ('VOID', 'VOIDED', 'RETURNED')
      AND NOT EXISTS (
        SELECT 1 FROM return_voucher_lines rl
        JOIN return_vouchers rv ON rv.id = rl.return_voucher_id
        WHERE rl.source_type = 'SALES_INVOICE'
          AND rl.source_id = line.bill_id AND rl.source_line_no = line.line_no
          AND rl.status <> 'VOIDED' AND rv.status <> 'VOIDED'
      )
  )
''';

// Some silver invoices omit purity. Use the linked stock purity for the
// inventory calculation, separate from valuation fine including wastage.
final valuationSoldFine = saleStockFineSql('i', 'u');
