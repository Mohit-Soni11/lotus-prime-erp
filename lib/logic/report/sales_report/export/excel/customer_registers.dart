part of '../sales_report_excel_builder.dart';

void _addPaymentRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final invoices = snapshot.invoices;
  sheet.addSection(
    'Payment Register',
    'Cash, UPI, card, bank, advance and due reconciliation',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Cash', _ExcelStyle.tableHeader),
    _ExcelCell.text('UPI', _ExcelStyle.tableHeader),
    _ExcelCell.text('Card', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bank', _ExcelStyle.tableHeader),
    _ExcelCell.text('Advance', _ExcelStyle.tableHeader),
    _ExcelCell.text('Old Gold Adjustment', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Payment Status', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (invoices.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No payment records found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < invoices.length; index++) {
    final invoice = invoices[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.text(invoice.mobile),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.cashAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.upiAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.cardAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.bankAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.advanceAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.tradeInDeduction, _ExcelStyle.money),
      _ExcelCell.number(invoice.paidAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.dueAmount, _ExcelStyle.totalMoney),
      _ExcelCell.text(invoice.paymentStatus),
      _ExcelCell.text(invoice.billStatus),
    ]);
  }
  final dataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('F', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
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
    _ExcelCell.formula(
      _sumFormula('M', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('N', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}

void _addCustomerSalesRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final rows = _buildCustomerSalesRows(snapshot);
  sheet.addSection(
    'Customer Sales Register',
    'Customer-wise monthly sales, GST, receipts and outstanding balance',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('GSTIN', _ExcelStyle.tableHeader),
    _ExcelCell.text('B2B/B2C', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoices', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Discount', _ExcelStyle.tableHeader),
    _ExcelCell.text('Taxable', _ExcelStyle.tableHeader),
    _ExcelCell.text('GST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Advance', _ExcelStyle.tableHeader),
    _ExcelCell.text('Old Gold Adjustment', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (rows.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No customer sales found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(row.customerName, _ExcelStyle.strong),
      _ExcelCell.text(row.mobile),
      _ExcelCell.text(row.gstin),
      _ExcelCell.text(row.businessType),
      _ExcelCell.number(row.invoiceCount, _ExcelStyle.integerStrong),
      _ExcelCell.number(row.grossAmount, _ExcelStyle.money),
      _ExcelCell.number(row.discountAmount, _ExcelStyle.money),
      _ExcelCell.number(row.taxableAmount, _ExcelStyle.money),
      _ExcelCell.number(row.gstAmount, _ExcelStyle.money),
      _ExcelCell.number(row.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(row.paidAmount, _ExcelStyle.money),
      _ExcelCell.number(row.dueAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(row.advanceAmount, _ExcelStyle.money),
      _ExcelCell.number(row.tradeInDeduction, _ExcelStyle.money),
    ]);
  }
  final dataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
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
    _ExcelCell.formula(
      _sumFormula('M', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('N', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('O', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}

void _addAdvanceRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final invoices = snapshot.invoices
      .where((invoice) => invoice.advanceAmount.abs() > 0.005)
      .toList(growable: false);
  sheet.addSection(
    'Advance Register',
    'Advance amount adjusted against sales invoices',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Advance Adjusted', _ExcelStyle.tableHeader),
    _ExcelCell.text('Cash', _ExcelStyle.tableHeader),
    _ExcelCell.text('UPI', _ExcelStyle.tableHeader),
    _ExcelCell.text('Card', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bank', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Payment Status', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (invoices.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No advance adjustments found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < invoices.length; index++) {
    final invoice = invoices[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.text(invoice.mobile),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.advanceAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.cashAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.upiAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.cardAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.bankAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.paidAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.dueAmount, _ExcelStyle.money),
      _ExcelCell.text(invoice.paymentStatus),
      _ExcelCell.text(invoice.billStatus),
    ]);
  }
  final dataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('F', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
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
    _ExcelCell.formula(
      _sumFormula('M', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}

void _addOldGoldAdjustmentRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final invoices = snapshot.invoices
      .where((invoice) => invoice.tradeInDeduction.abs() > 0.005)
      .toList(growable: false);
  sheet.addSection(
    'Old Gold Adjustment Register',
    'Old gold value adjusted against sales invoices',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Old Gold Adjustment', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Cash', _ExcelStyle.tableHeader),
    _ExcelCell.text('UPI', _ExcelStyle.tableHeader),
    _ExcelCell.text('Card', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (invoices.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No old gold adjustments found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < invoices.length; index++) {
    final invoice = invoices[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.text(invoice.mobile),
      _ExcelCell.number(invoice.grossAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.tradeInDeduction, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.cashAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.upiAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.cardAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.paidAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.dueAmount, _ExcelStyle.money),
      _ExcelCell.text(invoice.billStatus),
    ]);
  }
  final dataEndRow = sheet.currentRow;
  sheet.addRow([
    _ExcelCell.text('TOTAL', _ExcelStyle.totalText),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('F', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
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
    _ExcelCell.formula(
      _sumFormula('M', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.empty(),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}
