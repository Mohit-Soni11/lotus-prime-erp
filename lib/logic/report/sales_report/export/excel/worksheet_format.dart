part of '../sales_report_excel_builder.dart';

_GstBreakup _gstBreakup(SalesReportInvoiceRow invoice) {
  final total = _roundMoney(invoice.gstAmount);
  if (total.abs() <= 0.005) {
    return const _GstBreakup(cgst: 0, sgst: 0, igst: 0);
  }
  final storedIgst = _roundMoney(invoice.igstAmount);
  if (storedIgst.abs() > 0.005) {
    return _GstBreakup(cgst: 0, sgst: 0, igst: total);
  }
  var cgst = _roundMoney(invoice.cgstAmount);
  var sgst = _roundMoney(invoice.sgstAmount);
  if (cgst.abs() <= 0.005 && sgst.abs() <= 0.005) {
    cgst = _roundMoney(total / 2);
  }
  sgst = _roundMoney(total - cgst);
  return _GstBreakup(
    cgst: cgst,
    sgst: sgst,
    igst: 0,
  );
}

List<_HsnGstRow> _buildHsnGstRows(SalesReportSnapshot snapshot) {
  final invoicesById = {
    for (final invoice in snapshot.invoices) invoice.billId: invoice,
  };
  final accumulators = <String, _HsnGstAccumulator>{};
  for (final item in snapshot.items) {
    final invoice = invoicesById[item.billId];
    if (invoice == null || !invoice.isGst) continue;
    final hsn = item.hsnCode.trim().isEmpty ? 'UNMAPPED' : item.hsnCode.trim();
    final taxableBase = _taxableBaseFor(invoice);
    final ratio = _allocationRatio(
      scopedGross: item.itemTotal,
      invoiceGross: invoice.grossAmount,
    );
    final taxable = taxableBase * ratio;
    final split = _gstBreakup(invoice);
    final cgst = split.cgst * ratio;
    final sgst = split.sgst * ratio;
    final igst = split.igst * ratio;
    final gst = cgst + sgst + igst;
    final rate = taxable.abs() <= 0.005 ? 0.0 : (gst / taxable) * 100;
    final key = '$hsn|${rate.toStringAsFixed(2)}';
    final acc = accumulators.putIfAbsent(
      key,
      () => _HsnGstAccumulator(hsnCode: hsn, gstRate: rate),
    );
    acc.invoiceIds.add(invoice.billId);
    acc.lineItemCount++;
    acc.pieces += item.quantity;
    acc.taxableAmount += taxable;
    acc.cgstAmount += cgst;
    acc.sgstAmount += sgst;
    acc.igstAmount += igst;
    acc.gstAmount += gst;
    acc.invoiceAmount += taxable + gst + (invoice.roundOffAmount * ratio);
  }
  final rows = accumulators.values.map((acc) => acc.toRow()).toList()
    ..sort((a, b) {
      final hsnCompare = a.hsnCode.compareTo(b.hsnCode);
      if (hsnCompare != 0) return hsnCompare;
      return a.gstRate.compareTo(b.gstRate);
    });
  return rows;
}

double _taxableBaseFor(SalesReportInvoiceRow invoice) {
  if (invoice.taxableAmount > 0.005) return invoice.taxableAmount;
  final discountedGross = invoice.grossAmount - invoice.discountAmount;
  if (discountedGross > 0.005) return discountedGross;
  if (invoice.gstAmount <= 0.005) return invoice.finalAmount;
  return invoice.grossAmount;
}

double _allocationRatio({
  required double scopedGross,
  required double invoiceGross,
}) {
  if (scopedGross <= 0.005) return 0;
  if (invoiceGross.abs() <= 0.005) return 1;
  return scopedGross / invoiceGross;
}

List<_CustomerSalesRow> _buildCustomerSalesRows(
  SalesReportSnapshot snapshot,
) {
  final accumulators = <String, _CustomerSalesAccumulator>{};
  for (final invoice in snapshot.invoices) {
    final normalizedName = invoice.customerName.trim().toUpperCase();
    final normalizedMobile = invoice.mobile.trim();
    final key = '$normalizedName|$normalizedMobile';
    final acc = accumulators.putIfAbsent(
      key,
      () => _CustomerSalesAccumulator(
        customerName: invoice.customerName.trim().isEmpty
            ? 'Walk-in Customer'
            : invoice.customerName.trim(),
        mobile: invoice.mobile,
      ),
    );
    acc.invoiceIds.add(invoice.billId);
    acc.businessTypes.add(invoice.businessType);
    acc.gstins.add(invoice.customerGstin);
    acc.grossAmount += invoice.grossAmount;
    acc.discountAmount += invoice.discountAmount;
    acc.taxableAmount += invoice.taxableAmount;
    acc.gstAmount += invoice.gstAmount;
    acc.finalAmount += invoice.finalAmount;
    acc.paidAmount += invoice.paidAmount;
    acc.dueAmount += invoice.dueAmount;
    acc.advanceAmount += invoice.advanceAmount;
    acc.tradeInDeduction += invoice.tradeInDeduction;
  }
  final rows = accumulators.values.map((acc) => acc.toRow()).toList()
    ..sort((a, b) {
      final amountCompare = b.finalAmount.compareTo(a.finalAmount);
      if (amountCompare != 0) return amountCompare;
      return a.customerName.compareTo(b.customerName);
    });
  return rows;
}

List<_MetalGradeRow> _buildMetalGradeRows(
  List<SalesReportItemRow> items,
) {
  final accumulators = <String, _MetalGradeAccumulator>{};
  for (final item in items) {
    final metal = item.metalType.trim().isEmpty ? 'Unmapped' : item.metalType;
    final purity = item.purity.trim().isEmpty ? 'Unmapped' : item.purity;
    final key = '${metal.toUpperCase()}|${purity.toUpperCase()}';
    final acc = accumulators.putIfAbsent(
      key,
      () => _MetalGradeAccumulator(metalType: metal, purity: purity),
    );
    acc.invoiceIds.add(item.billId);
    acc.lineItemCount++;
    acc.pieces += item.quantity;
    acc.grossWeight += item.grossWeight;
    acc.netWeight += item.netWeight;
    acc.itemAmount += item.itemTotal;
    acc.makingAmount += item.makingCharge;
  }
  final rows = accumulators.values.map((acc) => acc.toRow()).toList()
    ..sort((a, b) {
      final metalCompare = a.metalType.compareTo(b.metalType);
      if (metalCompare != 0) return metalCompare;
      return a.purity.compareTo(b.purity);
    });
  return rows;
}

String _sumFormula(String column, int startRow, int endRow) {
  if (endRow < startRow) return '0';
  return 'SUM($column$startRow:$column$endRow)';
}

double _roundMoney(double value) => (value * 100).round() / 100;

Uint8List _buildWorkbook(Map<String, String> worksheets) {
  final entries = worksheets.entries.toList(growable: false);
  final archive = Archive()
    ..addFile(
      _archiveFile('[Content_Types].xml', _contentTypesXml(entries.length)),
    )
    ..addFile(_archiveFile('_rels/.rels', _rootRelsXml))
    ..addFile(_archiveFile('docProps/app.xml', _appXml))
    ..addFile(_archiveFile('docProps/core.xml', _coreXml))
    ..addFile(
      _archiveFile(
        'xl/workbook.xml',
        _workbookXml(entries.map((entry) => entry.key).toList()),
      ),
    )
    ..addFile(
      _archiveFile(
        'xl/_rels/workbook.xml.rels',
        _workbookRelsXml(entries.length),
      ),
    )
    ..addFile(_archiveFile('xl/styles.xml', _stylesXml));

  for (var index = 0; index < entries.length; index++) {
    archive.addFile(
      _archiveFile(
        'xl/worksheets/sheet${index + 1}.xml',
        entries[index].value,
      ),
    );
  }

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

ArchiveFile _archiveFile(String name, String content) {
  final bytes = utf8.encode(content);
  return ArchiveFile(name, bytes.length, bytes);
}
