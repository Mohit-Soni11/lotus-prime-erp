part of '../sales_report_excel_builder.dart';

void _addReportHeader(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
  SalesReportExportIdentity identity,
  String reportTitle,
) {
  final shopName = identity.shopName.trim().isEmpty
      ? 'Sales Report'
      : identity.shopName.trim();
  sheet.addMergedText(
    shopName.toUpperCase(),
    1,
    sheet.columnCount,
    _ExcelStyle.title,
  );
  sheet.addMergedText(
    reportTitle,
    1,
    sheet.columnCount,
    _ExcelStyle.subtitle,
  );
  for (final line in identity.headerLines.take(3)) {
    sheet.addMergedText(line, 1, sheet.columnCount, _ExcelStyle.muted);
  }
  sheet.addBlankRow();
  sheet.addRow([
    _ExcelCell.text('Period', _ExcelStyle.sectionLabel),
    _ExcelCell.text(
      SalesReportExportFormatters.periodLabel(snapshot.filter),
      _ExcelStyle.sectionValue,
    ),
    _ExcelCell.text('Tax View', _ExcelStyle.sectionLabel),
    _ExcelCell.text(
      SalesReportExportFormatters.taxModeLabel(snapshot.filter.taxMode),
      _ExcelStyle.sectionValue,
    ),
    _ExcelCell.text('Metal View', _ExcelStyle.sectionLabel),
    _ExcelCell.text(snapshot.filter.metalType, _ExcelStyle.sectionValue),
  ]);
  sheet.addBlankRow();
}

void _addSalesRegisterSummary(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final summary = snapshot.summary;
  sheet.addSection(
    'Sales Register Summary',
    'Clean monthly totals for accountant and CA review',
  );
  sheet.addRow([
    _ExcelCell.text('Total Bills', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST Bills', _ExcelStyle.tableHeader),
    _ExcelCell.text('Normal Bills', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Discount', _ExcelStyle.tableHeader),
    _ExcelCell.text('Taxable Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Output GST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Round Off', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Balance Due', _ExcelStyle.tableHeader),
  ]);
  sheet.addRow([
    _ExcelCell.number(summary.invoiceCount, _ExcelStyle.integerStrong),
    _ExcelCell.number(summary.gstInvoiceCount, _ExcelStyle.integerStrong),
    _ExcelCell.number(summary.nonGstInvoiceCount, _ExcelStyle.integerStrong),
    _ExcelCell.number(summary.grossAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(summary.discountAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(summary.taxableAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(summary.gstAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(summary.roundOffAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(summary.finalAmount, _ExcelStyle.totalMoney),
    _ExcelCell.number(summary.dueAmount, _ExcelStyle.moneyStrong),
  ]);
  sheet.addBlankRow();
}

void _addGstRegisterSummary(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final gst = snapshot.gstLiability;
  sheet.addSection(
    'Sales Overview',
    'Normal bill sales, GST bill sales, due amount and tax collection snapshot',
  );
  sheet.addRow([
    _ExcelCell.text('Normal Bills', _ExcelStyle.tableHeader),
    _ExcelCell.text('Normal Bill Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST Bills', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST Bill Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due Amount', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST Collected', _ExcelStyle.tableHeader),
    _ExcelCell.text('Normal Bill GST Estimate', _ExcelStyle.tableHeader),
  ]);
  sheet.addRow([
    _ExcelCell.number(gst.nonGstInvoiceCount, _ExcelStyle.integerStrong),
    _ExcelCell.number(gst.nonGstSalesAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(gst.gstInvoiceCount, _ExcelStyle.integerStrong),
    _ExcelCell.number(gst.gstFinalAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(gst.dueAmount, _ExcelStyle.moneyStrong),
    _ExcelCell.number(gst.recordedGstAmount, _ExcelStyle.totalMoney),
    _ExcelCell.number(gst.projectedGstAmount, _ExcelStyle.moneyStrong),
  ]);
  sheet.addBlankRow();
}

void _addMetalWeightSummary(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  if (snapshot.metals.isEmpty) return;
  sheet.addSection(
    'Metal Wise Sales',
    'Sold weight and value by metal for the selected period',
  );
  sheet.addRow([
    _ExcelCell.text('Metal', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bills With Metal', _ExcelStyle.tableHeader),
    _ExcelCell.text('Line Items', _ExcelStyle.tableHeader),
    _ExcelCell.text('Pcs', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Wt (g)', _ExcelStyle.tableHeader),
    _ExcelCell.text('Net Wt (g)', _ExcelStyle.tableHeader),
    _ExcelCell.text('Item Amount', _ExcelStyle.tableHeader),
  ]);
  for (final metal in snapshot.metals) {
    sheet.addRow([
      _ExcelCell.text(metal.metalType),
      _ExcelCell.number(metal.invoiceCount, _ExcelStyle.integer),
      _ExcelCell.number(metal.itemCount, _ExcelStyle.integer),
      _ExcelCell.number(metal.pieces, _ExcelStyle.integer),
      _ExcelCell.number(metal.grossWeight, _ExcelStyle.weight),
      _ExcelCell.number(metal.netWeight, _ExcelStyle.weight),
      _ExcelCell.number(metal.salesAmount, _ExcelStyle.money),
    ]);
  }
  sheet.addRow([
    _ExcelCell.text('UNIQUE TOTAL', _ExcelStyle.totalText),
    _ExcelCell.number(
      snapshot.summary.invoiceCount,
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.number(
      snapshot.metals.fold(0, (sum, metal) => sum + metal.itemCount),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.number(
      snapshot.metals.fold(0, (sum, metal) => sum + metal.pieces),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.number(
      snapshot.metals.fold(0, (sum, metal) => sum + metal.grossWeight),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.number(
      snapshot.metals.fold(0, (sum, metal) => sum + metal.netWeight),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.number(
      snapshot.metals.fold(0, (sum, metal) => sum + metal.salesAmount),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.addBlankRow();
}
