part of '../sales_report_excel_builder.dart';

void _addDueRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final invoices = snapshot.invoices
      .where((invoice) => invoice.dueAmount.abs() > 0.005)
      .toList(growable: false);
  sheet.addSection(
    'Due Register',
    'Outstanding invoice balances for follow-up and customer account audit',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('GSTIN', _ExcelStyle.tableHeader),
    _ExcelCell.text('B2B/B2C', _ExcelStyle.tableHeader),
    _ExcelCell.text('Place of Supply', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Advance', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Cash', _ExcelStyle.tableHeader),
    _ExcelCell.text('UPI/Card/Bank', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (invoices.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No due invoices found for this period'),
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
      _ExcelCell.text(invoice.customerGstin),
      _ExcelCell.text(invoice.businessType),
      _ExcelCell.text(invoice.placeOfSupply),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.advanceAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.paidAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.dueAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.cashAmount, _ExcelStyle.money),
      _ExcelCell.number(
        invoice.upiAmount + invoice.cardAmount + invoice.bankAmount,
        _ExcelStyle.money,
      ),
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
    _ExcelCell.empty(),
    _ExcelCell.empty(),
    _ExcelCell.empty(),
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
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}

void _addReturnCreditRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final invoices = snapshot.invoices
      .where((invoice) => invoice.returnCreditNoteAmount.abs() > 0.005)
      .toList(growable: false);
  sheet.addSection(
    'Return Credit Register',
    'Return and credit note adjustments mapped against sales invoices',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Return/Credit Note', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Payment Status', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (invoices.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No return/credit notes found for this period'),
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
      _ExcelCell.number(
        invoice.returnCreditNoteAmount,
        _ExcelStyle.totalMoney,
      ),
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
    _ExcelCell.empty(),
    _ExcelCell.empty(),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}

void _addMetalGradeRegister(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  final rows = _buildMetalGradeRows(snapshot.items);
  sheet.addSection(
    'Metal Grade Register',
    'Purity and grade-wise item movement with weight and sales value',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Metal', _ExcelStyle.tableHeader),
    _ExcelCell.text('Grade/Purity', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoices', _ExcelStyle.tableHeader),
    _ExcelCell.text('Line Items', _ExcelStyle.tableHeader),
    _ExcelCell.text('Pcs', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Wt (g)', _ExcelStyle.tableHeader),
    _ExcelCell.text('Net Wt (g)', _ExcelStyle.tableHeader),
    _ExcelCell.text('Item Amount', _ExcelStyle.tableHeader),
    _ExcelCell.text('Making Charges', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  if (rows.isEmpty) {
    sheet.addRow([
      _ExcelCell.text('No metal grade records found for this period'),
    ]);
    return;
  }
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(row.metalType),
      _ExcelCell.text(row.purity),
      _ExcelCell.number(row.invoiceCount, _ExcelStyle.integerStrong),
      _ExcelCell.number(row.lineItemCount, _ExcelStyle.integer),
      _ExcelCell.number(row.pieces, _ExcelStyle.integer),
      _ExcelCell.number(row.grossWeight, _ExcelStyle.weight),
      _ExcelCell.number(row.netWeight, _ExcelStyle.totalWeight),
      _ExcelCell.number(row.itemAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(row.makingAmount, _ExcelStyle.money),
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
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.formula(
      _sumFormula('H', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.formula(
      _sumFormula('I', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('J', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}
