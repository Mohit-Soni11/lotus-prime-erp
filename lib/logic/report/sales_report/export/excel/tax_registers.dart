part of '../sales_report_excel_builder.dart';

void _addGstRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final gstInvoices =
      snapshot.invoices.where((invoice) => invoice.isGst).toList();
  sheet.addSection(
    'Recorded GST Register',
    'GST invoices only - use this section for output GST payable',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Taxable Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('CGST 1.5%', _ExcelStyle.tableHeader),
    _ExcelCell.text('SGST 1.5%', _ExcelStyle.tableHeader),
    _ExcelCell.text('IGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Total GST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
  ]);
  final recordedHeaderRow = sheet.currentRow;
  for (var index = 0; index < gstInvoices.length; index++) {
    final invoice = gstInvoices[index];
    final split = _gstBreakup(invoice);
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.number(invoice.taxableAmount, _ExcelStyle.money),
      _ExcelCell.number(split.cgst, _ExcelStyle.money),
      _ExcelCell.number(split.sgst, _ExcelStyle.money),
      _ExcelCell.number(split.igst, _ExcelStyle.money),
      _ExcelCell.number(invoice.gstAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
    ]);
  }
  final recordedDataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('E', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('F', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('G', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('H', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('I', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('J', recordedHeaderRow + 1, recordedDataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.addBlankRow();

  final nonGstInvoices =
      snapshot.invoices.where((invoice) => !invoice.isGst).toList();
  sheet.addSection(
    'Normal Bill GST Estimate',
    'Reference only - not recorded as GST payable unless you decide to declare it',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Normal Bill Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text(
      'Estimated GST ${SalesReportExportFormatters.rate(snapshot.gstLiability.projectedGstRatePercent)}',
      _ExcelStyle.tableHeader,
    ),
    _ExcelCell.text('Estimated Total', _ExcelStyle.tableHeader),
  ]);
  final estimateHeaderRow = sheet.currentRow;
  final projectedGstRate = snapshot.gstLiability.projectedGstRatePercent / 100;
  for (var index = 0; index < nonGstInvoices.length; index++) {
    final invoice = nonGstInvoices[index];
    final estimatedGst = _roundMoney(invoice.taxableAmount * projectedGstRate);
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.number(invoice.taxableAmount, _ExcelStyle.money),
      _ExcelCell.number(estimatedGst, _ExcelStyle.money),
      _ExcelCell.number(
        invoice.taxableAmount + estimatedGst,
        _ExcelStyle.money,
      ),
    ]);
  }
  final estimateDataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('E', estimateHeaderRow + 1, estimateDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('F', estimateHeaderRow + 1, estimateDataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('G', estimateHeaderRow + 1, estimateDataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
}

void _addHsnGstRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final rows = _buildHsnGstRows(snapshot);
  sheet.addSection(
    'HSN GST Register',
    'Recorded GST invoice values grouped by HSN/SAC and GST rate',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('HSN/SAC', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST Rate', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoices', _ExcelStyle.tableHeader),
    _ExcelCell.text('Line Items', _ExcelStyle.tableHeader),
    _ExcelCell.text('Pcs', _ExcelStyle.tableHeader),
    _ExcelCell.text('Taxable Value', _ExcelStyle.tableHeader),
    _ExcelCell.text('CGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('SGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('IGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Total GST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Value', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (rows.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No GST HSN records found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(row.hsnCode),
      _ExcelCell.text('${row.gstRate.toStringAsFixed(2)}%'),
      _ExcelCell.number(row.invoiceCount, _ExcelStyle.integer),
      _ExcelCell.number(row.lineItemCount, _ExcelStyle.integer),
      _ExcelCell.number(row.pieces, _ExcelStyle.integer),
      _ExcelCell.number(row.taxableAmount, _ExcelStyle.money),
      _ExcelCell.number(row.cgstAmount, _ExcelStyle.money),
      _ExcelCell.number(row.sgstAmount, _ExcelStyle.money),
      _ExcelCell.number(row.igstAmount, _ExcelStyle.money),
      _ExcelCell.number(row.gstAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(row.invoiceAmount, _ExcelStyle.totalMoney),
    ]);
  }
  final dataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('D', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.formula(
      _sumFormula('E', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.formula(
      _sumFormula('F', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.formula(
      _sumFormula('G', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('H', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('I', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('J', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('K', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('L', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}
