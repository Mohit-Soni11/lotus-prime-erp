part of '../gst_report_repository.dart';

extension _HsnSummary on GstReportRepository {
  Future<List<GstHsnSummaryRow>> _fetchHsnSummary(
    GstReportPeriod period,
    List<GstInvoiceRow> invoices,
  ) async {
    final invoiceById = {
      for (final invoice in invoices) invoice.billId: invoice
    };
    if (invoiceById.isEmpty) return const [];

    final hsnDescriptions = await _fetchHsnDescriptions();
    final rows = await _db.customSelect(
      '''
      SELECT
        b.id AS bill_id,
        COALESCE(NULLIF(TRIM(i.hsn_code), ''), 'UNMAPPED') AS hsn_code,
        COALESCE(NULLIF(TRIM(i.item_name), ''), 'Jewellery Item') AS item_name,
        COALESCE(i.quantity, 0) AS quantity,
        COALESCE(i.item_total, 0.0) AS item_total,
        COALESCE(i.taxable_amount_snapshot, 0.0) AS taxable_snapshot,
        COALESCE(i.gst_rate_snapshot, 0.0) AS gst_rate_snapshot,
        COALESCE(i.cgst_amount_snapshot, 0.0) AS cgst_snapshot,
        COALESCE(i.sgst_amount_snapshot, 0.0) AS sgst_snapshot,
        COALESCE(i.igst_amount_snapshot, 0.0) AS igst_snapshot,
        COALESCE(i.gst_amount_snapshot, 0.0) AS gst_snapshot
      FROM bill_items i
      INNER JOIN bills b ON b.id = i.bill_id
      WHERE b.status = 'ACTIVE'
        AND b.bill_date >= ?
        AND b.bill_date <= ?
        AND UPPER(COALESCE(b.document_type, 'TAX_INVOICE')) <> 'QUOTATION'
        AND UPPER(COALESCE(b.tax_treatment, 'TAXABLE_SUPPLY')) = 'TAXABLE_SUPPLY'
        AND (
          COALESCE(b.gst_amount, 0.0) > 0.005
          OR COALESCE(b.taxable_amount, 0.0) > 0.005
          OR COALESCE(b.total_amount, 0.0) > 0.005
          OR COALESCE(b.final_amount, 0.0) > 0.005
        )
      ORDER BY b.id ASC, i.line_no ASC, i.id ASC
      ''',
      variables: [
        Variable<DateTime>(period.startDate),
        Variable<DateTime>(period.endDate),
      ],
    ).get();

    final rowsByBill = <int, List<QueryRow>>{};
    for (final row in rows) {
      final billId = row.read<int>('bill_id');
      if (!invoiceById.containsKey(billId)) continue;
      rowsByBill.putIfAbsent(billId, () => <QueryRow>[]).add(row);
    }

    final accumulators = <String, _HsnAccumulator>{};
    for (final entry in rowsByBill.entries) {
      final invoice = invoiceById[entry.key];
      if (invoice == null) continue;
      final allocatedLines = _allocateInvoiceHsnLines(invoice, entry.value);

      for (final line in allocatedLines) {
        final hsn = line.row.read<String>('hsn_code');
        final invoiceType = invoice.isB2B ? 'B2B' : 'B2C';
        final key = '$invoiceType|$hsn|${line.gstRate.toStringAsFixed(2)}';
        final acc = accumulators.putIfAbsent(
          key,
          () => _HsnAccumulator(
            hsnCode: hsn,
            description:
                hsnDescriptions[hsn] ?? line.row.read<String>('item_name'),
            gstRate: line.gstRate,
            invoiceType: invoiceType,
          ),
        );

        acc.invoiceIds.add(invoice.billId);
        acc.lineCount++;
        acc.quantity += line.row.read<int>('quantity');
        acc.taxableAmount += line.taxableAmount;
        acc.cgstAmount += line.cgstAmount;
        acc.sgstAmount += line.sgstAmount;
        acc.igstAmount += line.igstAmount;
        acc.gstAmount += line.gstAmount;
        acc.invoiceValue += line.invoiceValue;
      }
    }
    for (final invoice in invoices) {
      if (rowsByBill.containsKey(invoice.billId)) continue;
      final gstRate = invoice.taxableAmount.abs() <= 0.005
          ? 0.0
          : (invoice.gstAmount / invoice.taxableAmount) * 100;
      final invoiceType = invoice.isB2B ? 'B2B' : 'B2C';
      final key = '$invoiceType|UNMAPPED|${gstRate.toStringAsFixed(2)}';
      final acc = accumulators.putIfAbsent(
        key,
        () => _HsnAccumulator(
          hsnCode: 'UNMAPPED',
          description: 'Invoice item details pending',
          gstRate: gstRate,
          invoiceType: invoiceType,
        ),
      );

      acc.invoiceIds.add(invoice.billId);
      acc.taxableAmount += invoice.taxableAmount;
      acc.cgstAmount += invoice.cgstAmount;
      acc.sgstAmount += invoice.sgstAmount;
      acc.igstAmount += invoice.igstAmount;
      acc.gstAmount += invoice.gstAmount;
      acc.invoiceValue += invoice.invoiceValue;
    }

    final summaries = accumulators.values.map((acc) => acc.toRow()).toList()
      ..sort((a, b) {
        final typeCompare = a.invoiceType.compareTo(b.invoiceType);
        if (typeCompare != 0) return typeCompare;
        final hsnCompare = a.hsnCode.compareTo(b.hsnCode);
        if (hsnCompare != 0) return hsnCompare;
        return a.gstRate.compareTo(b.gstRate);
      });
    return summaries;
  }

  List<_AllocatedHsnLine> _allocateInvoiceHsnLines(
    GstInvoiceRow invoice,
    List<QueryRow> rows,
  ) {
    if (rows.isEmpty) return const [];
    final bases = rows.map((row) {
      final snapshotTaxable = _readDouble(row, 'taxable_snapshot');
      final snapshotGst = _readDouble(row, 'gst_snapshot');
      final itemTotal = _readDouble(row, 'item_total');
      return _firstPositive([
        snapshotTaxable + snapshotGst,
        itemTotal,
        snapshotTaxable,
      ]);
    }).toList(growable: false);
    final totalBasis = bases.fold<double>(0, (sum, value) => sum + value);
    final equalRatio = 1 / rows.length;

    var remainingTaxable = invoice.taxableAmount;
    var remainingCgst = invoice.cgstAmount;
    var remainingSgst = invoice.sgstAmount;
    var remainingIgst = invoice.igstAmount;
    var remainingGst = invoice.gstAmount;
    var remainingInvoiceValue = invoice.invoiceValue;

    final allocated = <_AllocatedHsnLine>[];
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final isLast = index == rows.length - 1;
      final ratio = totalBasis > 0.005 ? bases[index] / totalBasis : equalRatio;
      final taxable = isLast
          ? _roundMoney(remainingTaxable)
          : _roundMoney(invoice.taxableAmount * ratio);
      final cgst = isLast
          ? _roundMoney(remainingCgst)
          : _roundMoney(invoice.cgstAmount * ratio);
      final sgst = isLast
          ? _roundMoney(remainingSgst)
          : _roundMoney(invoice.sgstAmount * ratio);
      final igst = isLast
          ? _roundMoney(remainingIgst)
          : _roundMoney(invoice.igstAmount * ratio);
      final gst = isLast
          ? _roundMoney(remainingGst)
          : _roundMoney(invoice.gstAmount * ratio);
      final invoiceValue = isLast
          ? _roundMoney(remainingInvoiceValue)
          : _roundMoney(invoice.invoiceValue * ratio);
      final gstRateSnapshot = _readDouble(row, 'gst_rate_snapshot');
      final gstRate = gstRateSnapshot.abs() > 0.005
          ? gstRateSnapshot
          : taxable.abs() <= 0.005
              ? 0.0
              : (gst / taxable) * 100;

      allocated.add(_AllocatedHsnLine(
        row: row,
        taxableAmount: taxable,
        cgstAmount: cgst,
        sgstAmount: sgst,
        igstAmount: igst,
        gstAmount: gst,
        invoiceValue: invoiceValue,
        gstRate: gstRate,
      ));

      remainingTaxable = _roundMoney(remainingTaxable - taxable);
      remainingCgst = _roundMoney(remainingCgst - cgst);
      remainingSgst = _roundMoney(remainingSgst - sgst);
      remainingIgst = _roundMoney(remainingIgst - igst);
      remainingGst = _roundMoney(remainingGst - gst);
      remainingInvoiceValue = _roundMoney(remainingInvoiceValue - invoiceValue);
    }
    return allocated;
  }

  Future<_NonGstSalesSummary> _fetchNonGstSalesSummary(
    GstReportPeriod period,
  ) async {
    final row = await _db.customSelect(
      '''
      SELECT
        COUNT(*) AS invoice_count,
        COALESCE(SUM(
          CASE
            WHEN COALESCE(b.total_amount, 0.0) > 0.005
              THEN COALESCE(b.total_amount, 0.0)
            ELSE COALESCE(b.final_amount, 0.0)
          END
        ), 0.0) AS sales_amount
      FROM bills b
      WHERE b.status = 'ACTIVE'
        AND b.bill_date >= ?
        AND b.bill_date <= ?
        AND UPPER(COALESCE(b.document_type, 'TAX_INVOICE')) <> 'QUOTATION'
        AND UPPER(COALESCE(b.tax_treatment, 'TAXABLE_SUPPLY')) = 'TAXABLE_SUPPLY'
        AND NOT (
          COALESCE(b.gst_amount, 0.0) > 0.005
          OR COALESCE(b.taxable_amount, 0.0) > 0.005
          OR COALESCE(b.total_amount, 0.0) > 0.005
          OR COALESCE(b.final_amount, 0.0) > 0.005
        )
      ''',
      variables: [
        Variable<DateTime>(period.startDate),
        Variable<DateTime>(period.endDate),
      ],
    ).getSingle();

    return _NonGstSalesSummary(
      invoiceCount: row.read<int>('invoice_count'),
      salesAmount: _readDouble(row, 'sales_amount'),
    );
  }

  Future<Map<String, String>> _fetchHsnDescriptions() async {
    final config = await _db.taxGstDao.fetchConfig();
    final codes = hsnListFromJson(config?.hsnCodesJson);
    return {
      for (final code in codes)
        if (code.hsnCode.trim().isNotEmpty)
          code.hsnCode.trim(): code.category.trim().isEmpty
              ? 'Jewellery / Goods'
              : code.category.trim(),
    };
  }
}
