part of 'sales_report_repository.dart';

extension _SalesReportQueries on SalesReportRepository {
  Future<List<SalesReportInvoiceRow>> _fetchInvoices(
    SalesReportFilter filter,
  ) async {
    final where = _buildBillWhere(filter);
    final rows = await _db.customSelect(
      '''
      SELECT
        b.id,
        b.bill_no,
        b.bill_date,
        COALESCE(NULLIF(TRIM(b.customer_name), ''), 'Walk-in Customer')
          AS customer_name,
        COALESCE(b.mobile, '') AS mobile,
        COALESCE(
          NULLIF(TRIM(b.customer_gstin_snapshot), ''),
          NULLIF(TRIM(c.gst_number), ''),
          ''
        ) AS customer_gstin,
        COALESCE(
          NULLIF(TRIM(b.place_of_supply_snapshot), ''),
          NULLIF(TRIM(c.state), ''),
          ''
        ) AS place_of_supply,
        COALESCE(b.bill_type, '') AS bill_type,
        COALESCE(b.document_type, '') AS document_type,
        COALESCE(b.tax_treatment, '') AS tax_treatment,
        COALESCE(b.payment_status, '') AS payment_status,
        COALESCE(b.total_amount, 0.0) AS total_amount,
        COALESCE(b.discount, 0.0) AS discount_amount,
        COALESCE(b.taxable_amount, 0.0) AS taxable_amount,
        COALESCE(b.gst_amount, 0.0) AS gst_amount,
        COALESCE(b.cgst_amount, 0.0) AS cgst_amount,
        COALESCE(b.sgst_amount, 0.0) AS sgst_amount,
        COALESCE(b.igst_amount, 0.0) AS igst_amount,
        COALESCE(b.output_gst_liability_snapshot, 0.0)
          AS output_gst_liability_amount,
        COALESCE(b.round_off_amount, 0.0) AS round_off_amount,
        COALESCE(b.final_amount, 0.0) AS final_amount,
        COALESCE(b.paid_amount, 0.0) AS paid_amount,
        COALESCE(b.due_amount, 0.0) AS due_amount,
        COALESCE(b.cash_paid, 0.0) AS cash_paid,
        COALESCE(b.upi_paid, 0.0) AS upi_paid,
        COALESCE(b.card_paid, 0.0) AS card_paid,
        0.0 AS bank_paid,
        COALESCE(b.advance_paid, 0.0) AS advance_paid,
        COALESCE(b.making_total, 0.0) AS making_total,
        COALESCE(b.old_gold_deduction, 0.0) AS trade_in_deduction,
        0.0 AS return_credit_note_amount,
        COALESCE(b.status, '') AS bill_status,
        (
          SELECT COUNT(*)
          FROM bill_items i
          WHERE i.bill_id = b.id
        ) AS item_count,
        (
          SELECT GROUP_CONCAT(DISTINCT UPPER(COALESCE(i.metal_type, '')))
          FROM bill_items i
          WHERE i.bill_id = b.id
        ) AS metal_mix
      FROM bills b
      LEFT JOIN customers c ON c.id = b.customer_id
      ${where.sql}
      ORDER BY b.bill_date DESC, b.id DESC
      ''',
      variables: where.variables,
    ).get();

    return rows.map((row) {
      final billNo = row.read<String>('bill_no');
      final gstAmount = _readDouble(row, 'gst_amount');
      final cgstAmount = _readDouble(row, 'cgst_amount');
      final sgstAmount = _readDouble(row, 'sgst_amount');
      final igstAmount = _readDouble(row, 'igst_amount');
      final billType = row.read<String>('bill_type');
      final taxTreatment = row.read<String>('tax_treatment');
      return SalesReportInvoiceRow(
        billId: row.read<int>('id'),
        billNo: billNo,
        billDate: row.read<DateTime>('bill_date'),
        customerName: row.read<String>('customer_name'),
        mobile: row.read<String>('mobile'),
        customerGstin: row.read<String>('customer_gstin'),
        businessType: _businessType(row.read<String>('customer_gstin')),
        placeOfSupply: row.read<String>('place_of_supply'),
        billType: billType,
        documentType: row.read<String>('document_type'),
        taxTreatment: taxTreatment,
        paymentStatus: row.read<String>('payment_status'),
        isGst: _isGstBill(
          billNo: billNo,
          billType: billType,
          taxTreatment: taxTreatment,
          gstAmount: gstAmount,
          cgstAmount: cgstAmount,
          sgstAmount: sgstAmount,
          igstAmount: igstAmount,
          outputGstLiabilityAmount:
              _readDouble(row, 'output_gst_liability_amount'),
        ),
        grossAmount: _readDouble(row, 'total_amount'),
        discountAmount: _readDouble(row, 'discount_amount'),
        taxableAmount: _readDouble(row, 'taxable_amount'),
        gstAmount: gstAmount,
        cgstAmount: cgstAmount,
        sgstAmount: sgstAmount,
        igstAmount: igstAmount,
        outputGstLiabilityAmount:
            _readDouble(row, 'output_gst_liability_amount'),
        roundOffAmount: _readDouble(row, 'round_off_amount'),
        finalAmount: _readDouble(row, 'final_amount'),
        paidAmount: _readDouble(row, 'paid_amount'),
        dueAmount: _readDouble(row, 'due_amount'),
        cashAmount: _readDouble(row, 'cash_paid'),
        upiAmount: _readDouble(row, 'upi_paid'),
        cardAmount: _readDouble(row, 'card_paid'),
        bankAmount: _readDouble(row, 'bank_paid'),
        advanceAmount: _readDouble(row, 'advance_paid'),
        makingAmount: _readDouble(row, 'making_total'),
        tradeInDeduction: _readDouble(row, 'trade_in_deduction'),
        returnCreditNoteAmount: _readDouble(row, 'return_credit_note_amount'),
        itemCount: row.read<int>('item_count'),
        metalMix: row.readNullable<String>('metal_mix') ?? '',
        billStatus: row.read<String>('bill_status'),
      );
    }).toList(growable: false);
  }

  Future<List<SalesReportItemRow>> _fetchItems(SalesReportFilter filter) async {
    final where = _buildBillWhere(filter, itemAlias: 'i');
    final rows = await _db.customSelect(
      '''
      SELECT
        b.id AS bill_id,
        b.bill_no,
        b.bill_date,
        COALESCE(NULLIF(TRIM(b.customer_name), ''), 'Walk-in Customer')
          AS customer_name,
        COALESCE(b.bill_type, '') AS bill_type,
        COALESCE(b.tax_treatment, '') AS tax_treatment,
        COALESCE(b.gst_amount, 0.0) AS gst_amount,
        COALESCE(b.cgst_amount, 0.0) AS cgst_amount,
        COALESCE(b.sgst_amount, 0.0) AS sgst_amount,
        COALESCE(b.igst_amount, 0.0) AS igst_amount,
        COALESCE(b.output_gst_liability_snapshot, 0.0)
          AS output_gst_liability_amount,
        i.line_no,
        COALESCE(i.metal_type, '') AS metal_type,
        COALESCE(i.item_name, '') AS item_name,
        COALESCE(i.hsn_code, '') AS hsn_code,
        COALESCE(i.huid, '') AS huid,
        COALESCE(i.purity, '') AS purity,
        COALESCE(i.quantity, 0) AS quantity,
        COALESCE(i.gross_weight, 0.0) AS gross_weight,
        COALESCE(i.less_weight, 0.0) AS less_weight,
        COALESCE(i.net_weight, 0.0) AS net_weight,
        ${saleStockFineSql('i', 'stock_unit')} AS fine_weight,
        COALESCE(i.rate, 0.0) AS rate,
        COALESCE(i.making_charge_type, '') AS making_charge_type,
        COALESCE(i.making_charge, 0.0) AS making_charge,
        COALESCE(i.item_total, 0.0) AS item_total,
        COALESCE(i.gst_rate_snapshot, 0.0) AS gst_rate_snapshot,
        COALESCE(i.linked_stock_sku, '') AS stock_sku,
        COALESCE(i.stock_unit_cost, 0.0) AS stock_cost,
        CASE WHEN i.stock_unit_cost > 0 THEN (${saleNetValueSql('i', 'b')}) - i.stock_unit_cost
          ELSE COALESCE(i.stock_profit_amount, 0.0) END AS stock_profit
      FROM bill_items i
      INNER JOIN bills b ON b.id = i.bill_id
      LEFT JOIN stock_item_units stock_unit ON stock_unit.id = ${saleStockUnitSql('i')}
      ${where.sql}
      ORDER BY b.bill_date DESC, b.id DESC, i.line_no ASC
      ''',
      variables: where.variables,
    ).get();

    return rows.map((row) {
      final billNo = row.read<String>('bill_no');
      final gstAmount = _readDouble(row, 'gst_amount');
      final cgstAmount = _readDouble(row, 'cgst_amount');
      final sgstAmount = _readDouble(row, 'sgst_amount');
      final igstAmount = _readDouble(row, 'igst_amount');
      return SalesReportItemRow(
        billId: row.read<int>('bill_id'),
        billNo: billNo,
        billDate: row.read<DateTime>('bill_date'),
        customerName: row.read<String>('customer_name'),
        isGst: _isGstBill(
          billNo: billNo,
          billType: row.read<String>('bill_type'),
          taxTreatment: row.read<String>('tax_treatment'),
          gstAmount: gstAmount,
          cgstAmount: cgstAmount,
          sgstAmount: sgstAmount,
          igstAmount: igstAmount,
          outputGstLiabilityAmount:
              _readDouble(row, 'output_gst_liability_amount'),
        ),
        lineNo: row.read<int>('line_no'),
        metalType: _displayMetal(row.read<String>('metal_type')),
        itemName: row.read<String>('item_name'),
        hsnCode: row.read<String>('hsn_code'),
        huid: row.read<String>('huid'),
        purity: row.read<String>('purity'),
        quantity: row.read<int>('quantity'),
        grossWeight: _readDouble(row, 'gross_weight'),
        lessWeight: _readDouble(row, 'less_weight'),
        netWeight: _readDouble(row, 'net_weight'),
        fineWeight: _readDouble(row, 'fine_weight'),
        rate: _readDouble(row, 'rate'),
        makingChargeType: row.read<String>('making_charge_type'),
        makingCharge: _readDouble(row, 'making_charge'),
        itemTotal: _readDouble(row, 'item_total'),
        gstRatePercent: _readDouble(row, 'gst_rate_snapshot'),
        stockSku: row.read<String>('stock_sku'),
        stockCostAmount: _readDouble(row, 'stock_cost'),
        profitAmount: _readDouble(row, 'stock_profit'),
      );
    }).toList(growable: false);
  }

  Future<List<String>> _fetchAvailableMetals() async {
    final rows = await _db.customSelect(
      '''
      SELECT DISTINCT UPPER(TRIM(COALESCE(metal_type, ''))) AS metal
      FROM bill_items
      WHERE TRIM(COALESCE(metal_type, '')) <> ''
      ORDER BY metal ASC
      ''',
    ).get();

    final metals = rows
        .map((row) => _displayMetal(row.read<String>('metal')))
        .where((metal) => metal.isNotEmpty)
        .toList();
    return ['ALL', ...metals];
  }
}
