part of 'return_reversal_drift_repository.dart';

extension _ReturnReversalSourceQueries on ReturnReversalDriftRepository {
  Future<List<ReturnReversalSourceDocument>> _findSalesInvoicesByMobile(
    String normalizedMobile,
  ) async {
    final rows = await _database.customSelect(
      '''
      SELECT
        b.id,
        b.bill_no,
        b.customer_id,
        COALESCE(NULLIF(b.customer_name, ''), c.name, '') AS customer_name,
        COALESCE(NULLIF(b.mobile, ''), c.mobile, '') AS mobile,
        COALESCE(c.address_line1, '') AS address_line1,
        COALESCE(c.address_line2, '') AS address_line2,
        COALESCE(c.city, '') AS city,
        COALESCE(c.state, '') AS state,
        COALESCE(c.pincode, '') AS pincode,
        b.bill_date,
        b.total_amount,
        b.discount,
        b.taxable_amount,
        b.cgst_amount,
        b.sgst_amount,
        b.igst_amount,
        b.gst_amount,
        b.making_total,
        b.round_off_amount,
        b.final_amount,
        b.paid_amount,
        b.cash_paid,
        b.upi_paid,
        b.card_paid,
        b.advance_paid,
        b.due_amount,
        b.old_gold_deduction,
        b.payment_status,
        b.billing_mode,
        b.gst_pricing_mode,
        b.status
      FROM bills b
      LEFT JOIN customers c ON c.id = b.customer_id
      WHERE REPLACE(REPLACE(COALESCE(NULLIF(b.mobile, ''), c.mobile, ''), ' ', ''), '-', '') = ?
        AND b.status <> 'CANCELLED'
      ORDER BY b.bill_date DESC, b.id DESC
      LIMIT 100
      ''',
      variables: [drift.Variable.withString(normalizedMobile)],
    ).get();

    final documents = <ReturnReversalSourceDocument>[];
    for (final row in rows) {
      documents.add(await _mapSalesInvoice(row));
    }
    return documents;
  }

  Future<List<ReturnReversalSourceDocument>> _findSalesInvoicesByCustomerName(
    String namePattern,
  ) async {
    final rows = await _database.customSelect(
      '''
      SELECT
        b.id,
        b.bill_no,
        b.customer_id,
        COALESCE(NULLIF(b.customer_name, ''), c.name, '') AS customer_name,
        COALESCE(NULLIF(b.mobile, ''), c.mobile, '') AS mobile,
        COALESCE(c.address_line1, '') AS address_line1,
        COALESCE(c.address_line2, '') AS address_line2,
        COALESCE(c.city, '') AS city,
        COALESCE(c.state, '') AS state,
        COALESCE(c.pincode, '') AS pincode,
        b.bill_date,
        b.total_amount,
        b.discount,
        b.taxable_amount,
        b.cgst_amount,
        b.sgst_amount,
        b.igst_amount,
        b.gst_amount,
        b.making_total,
        b.round_off_amount,
        b.final_amount,
        b.paid_amount,
        b.cash_paid,
        b.upi_paid,
        b.card_paid,
        b.advance_paid,
        b.due_amount,
        b.old_gold_deduction,
        b.payment_status,
        b.billing_mode,
        b.gst_pricing_mode,
        b.status
      FROM bills b
      LEFT JOIN customers c ON c.id = b.customer_id
      WHERE UPPER(TRIM(COALESCE(NULLIF(b.customer_name, ''), c.name, ''))) LIKE UPPER(?) ESCAPE '\\'
        AND b.status <> 'CANCELLED'
      ORDER BY b.bill_date DESC, b.id DESC
      LIMIT 100
      ''',
      variables: [drift.Variable.withString(namePattern)],
    ).get();

    final documents = <ReturnReversalSourceDocument>[];
    for (final row in rows) {
      documents.add(await _mapSalesInvoice(row));
    }
    return documents;
  }

  Future<ReturnReversalSourceDocument?> _findSalesInvoiceByNumber(
    String documentNumber,
  ) async {
    final row = await _database.customSelect(
      '''
      SELECT
        b.id,
        b.bill_no,
        b.customer_id,
        COALESCE(NULLIF(b.customer_name, ''), c.name, '') AS customer_name,
        COALESCE(NULLIF(b.mobile, ''), c.mobile, '') AS mobile,
        COALESCE(c.address_line1, '') AS address_line1,
        COALESCE(c.address_line2, '') AS address_line2,
        COALESCE(c.city, '') AS city,
        COALESCE(c.state, '') AS state,
        COALESCE(c.pincode, '') AS pincode,
        b.bill_date,
        b.total_amount,
        b.discount,
        b.taxable_amount,
        b.cgst_amount,
        b.sgst_amount,
        b.igst_amount,
        b.gst_amount,
        b.making_total,
        b.round_off_amount,
        b.final_amount,
        b.paid_amount,
        b.cash_paid,
        b.upi_paid,
        b.card_paid,
        b.advance_paid,
        b.due_amount,
        b.old_gold_deduction,
        b.payment_status,
        b.billing_mode,
        b.gst_pricing_mode,
        b.status
      FROM bills b
      LEFT JOIN customers c ON c.id = b.customer_id
      WHERE UPPER(TRIM(b.bill_no)) = UPPER(TRIM(?))
        AND b.status <> 'CANCELLED'
      LIMIT 1
      ''',
      variables: [drift.Variable.withString(documentNumber)],
    ).getSingleOrNull();

    return row == null ? null : _mapSalesInvoice(row);
  }

  Future<ReturnReversalSourceDocument> _mapSalesInvoice(
    drift.QueryRow row,
  ) async {
    final billId = row.read<int>('id');
    final items = await (_database.select(_database.billItems)
          ..where((table) => table.billId.equals(billId))
          ..orderBy([(table) => drift.OrderingTerm.asc(table.lineNo)]))
        .get();
    final reversalLines = await _reversalLinesFor(
      sourceType: 'SALES_INVOICE',
      sourceId: billId,
    );
    final movements = await _database.customSelect("""
      SELECT source_line_no, fine_weight_delta FROM stock_movements
      WHERE source_type='SALE' AND movement_type='SALE' AND source_id=? ORDER BY id
    """, variables: [drift.Variable.withString(billId.toString())]).get();
    final stockFine = {
      for (final m in movements)
        m.readNullable<int>('source_line_no'):
            m.read<double>('fine_weight_delta').abs()
    };
    final billTotal = _readDouble(row, 'total_amount');
    final billDiscount = _readDouble(row, 'discount');
    final lines = <ReturnReversalSourceLineItem>[
      for (final item in items)
        ReturnReversalSourceLineItem(
          sourceLineId: item.id,
          lineNo: item.lineNo,
          metalType: item.metalType,
          description: item.itemName,
          hsnCode: item.hsnCode ?? '',
          purity: item.purity,
          quantity: item.quantity,
          quantityUnitCode: _normalizedUnitCode(
            storedUnit: item.quantityUnitCode,
            metalType: item.metalType,
            itemName: item.itemName,
          ),
          quantityUnitDisplayName: item.quantityUnitDisplayName ?? '',
          grossWeight: item.grossWeight,
          lessWeight: item.lessWeight,
          lessWeightPerPiece: item.lessWeightPerPiece,
          netWeight: item.netWeight,
          fineWeight: stockFine[item.lineNo] ?? item.fineWeight,
          rate: item.rate,
          makingChargeType: item.makingChargeType,
          makingChargeInput: item.makingChargeInput,
          makingAmount: item.makingCharge,
          discountAmount: _allocatedDiscount(
            lineValue: item.itemTotal,
            billTotal: billTotal,
            billDiscount: billDiscount,
          ),
          taxableAmount: item.taxableAmountSnapshot,
          gstAmount: item.gstAmountSnapshot,
          invoiceValue: item.invoiceValueSnapshot,
          value: item.itemTotal,
          huidNumber: item.huid ?? '',
          linkedStockItemId: item.linkedStockItemId,
          linkedStockUnitId: item.linkedStockUnitId,
          linkedStockSku: item.linkedStockSku ?? '',
          status: row.readNullable<String>('status') ?? 'ACTIVE',
          reversalStatus: reversalLines[item.lineNo]?.status ?? '',
          reversalVoucherNo: reversalLines[item.lineNo]?.voucherNo ?? '',
          reversalDate: reversalLines[item.lineNo]?.createdAt,
          reversalReceivedNetWeight:
              reversalLines[item.lineNo]?.receivedNetWeight,
          reversalHuidMatched: reversalLines[item.lineNo]?.huidMatched,
          reversalUnitMatched: reversalLines[item.lineNo]?.unitMatched,
          reversalIncludeMakingCharge:
              reversalLines[item.lineNo]?.includeMakingCharge,
          reversalStockDisposition:
              reversalLines[item.lineNo]?.stockDisposition ?? '',
          reversalMetalReturnAmount:
              reversalLines[item.lineNo]?.metalReturnAmount,
          reversalMakingReturnedAmount:
              reversalLines[item.lineNo]?.makingReturnedAmount,
          reversalLineReturnValue: reversalLines[item.lineNo]?.lineReturnValue,
        ),
    ];
    final reversedLineCount =
        lines.where((line) => line.reversalStatus.isNotEmpty).length;

    return ReturnReversalSourceDocument(
      id: billId,
      type: ReturnReversalSourceDocumentType.salesInvoice,
      documentNo: row.read<String>('bill_no'),
      customerId: row.readNullable<int>('customer_id'),
      customerName: row.readNullable<String>('customer_name') ?? '',
      mobile: row.readNullable<String>('mobile') ?? '',
      address: _joinAddress(
        row.readNullable<String>('address_line1'),
        row.readNullable<String>('address_line2'),
        row.readNullable<String>('city'),
        row.readNullable<String>('state'),
        row.readNullable<String>('pincode'),
      ),
      documentDate: _readDateTime(row, 'bill_date'),
      grossValue: _readDouble(row, 'total_amount'),
      discountAmount: _readDouble(row, 'discount'),
      taxableAmount: _readDouble(row, 'taxable_amount'),
      cgstAmount: _readDouble(row, 'cgst_amount'),
      sgstAmount: _readDouble(row, 'sgst_amount'),
      igstAmount: _readDouble(row, 'igst_amount'),
      gstAmount: _readDouble(row, 'gst_amount'),
      makingTotal: _readDouble(row, 'making_total'),
      roundOffAmount: _readDouble(row, 'round_off_amount'),
      finalAmount: _readDouble(row, 'final_amount'),
      paidAmount: _readDouble(row, 'paid_amount'),
      cashPaid: _readDouble(row, 'cash_paid'),
      upiPaid: _readDouble(row, 'upi_paid'),
      cardPaid: _readDouble(row, 'card_paid'),
      advancePaid: _readDouble(row, 'advance_paid'),
      dueAmount: _readDouble(row, 'due_amount'),
      tradeInDeduction: _readDouble(row, 'old_gold_deduction'),
      paymentStatus: row.readNullable<String>('payment_status') ?? '',
      billingMode: row.readNullable<String>('billing_mode') ?? '',
      gstPricingMode: row.readNullable<String>('gst_pricing_mode') ?? '',
      netWeight: lines.fold<double>(
        0,
        (total, line) => total + line.netWeight,
      ),
      lineItems: lines,
      reversalStatus: _documentReversalStatus(
        reversedLineCount: reversedLineCount,
        totalLineCount: lines.length,
      ),
      reversalVoucherNo: _firstReversalVoucherNo(reversalLines),
      reversedLineCount: reversedLineCount,
    );
  }
}
