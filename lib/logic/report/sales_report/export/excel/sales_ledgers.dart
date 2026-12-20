part of '../sales_report_excel_builder.dart';

void _addInvoiceLedger(
  _WorksheetBuilder sheet,
  SalesReportSnapshot snapshot,
) {
  sheet.addSection(
    'Invoice Register',
    'CA-ready bill register with customer, tax, payment and due audit',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date/Time', _ExcelStyle.tableHeader),
    _ExcelCell.text('Status', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Mobile', _ExcelStyle.tableHeader),
    _ExcelCell.text('GSTIN', _ExcelStyle.tableHeader),
    _ExcelCell.text('B2B/B2C', _ExcelStyle.tableHeader),
    _ExcelCell.text('Place of Supply', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Sales', _ExcelStyle.tableHeader),
    _ExcelCell.text('Discount', _ExcelStyle.tableHeader),
    _ExcelCell.text('Taxable', _ExcelStyle.tableHeader),
    _ExcelCell.text('CGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('SGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('IGST', _ExcelStyle.tableHeader),
    _ExcelCell.text('Round Off', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice Total', _ExcelStyle.tableHeader),
    _ExcelCell.text('Advance', _ExcelStyle.tableHeader),
    _ExcelCell.text('Old Gold Adjustment', _ExcelStyle.tableHeader),
    _ExcelCell.text('Cash', _ExcelStyle.tableHeader),
    _ExcelCell.text('UPI', _ExcelStyle.tableHeader),
    _ExcelCell.text('Card', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bank', _ExcelStyle.tableHeader),
    _ExcelCell.text('Paid', _ExcelStyle.tableHeader),
    _ExcelCell.text('Due', _ExcelStyle.tableHeader),
    _ExcelCell.text('Return/Credit Note', _ExcelStyle.tableHeader),
    _ExcelCell.text('Bill Status', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  for (var index = 0; index < snapshot.invoices.length; index++) {
    final invoice = snapshot.invoices[index];
    final split = _gstBreakup(invoice);
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(invoice.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(invoice.billDate)),
      _ExcelCell.text(invoice.paymentStatus),
      _ExcelCell.text(invoice.customerName),
      _ExcelCell.text(invoice.mobile),
      _ExcelCell.text(invoice.customerGstin),
      _ExcelCell.text(invoice.businessType),
      _ExcelCell.text(invoice.placeOfSupply),
      _ExcelCell.number(invoice.grossAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.discountAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.taxableAmount, _ExcelStyle.money),
      _ExcelCell.number(split.cgst, _ExcelStyle.money),
      _ExcelCell.number(split.sgst, _ExcelStyle.money),
      _ExcelCell.number(split.igst, _ExcelStyle.money),
      _ExcelCell.number(invoice.roundOffAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.finalAmount, _ExcelStyle.totalMoney),
      _ExcelCell.number(invoice.advanceAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.tradeInDeduction, _ExcelStyle.money),
      _ExcelCell.number(invoice.cashAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.upiAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.cardAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.bankAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.paidAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.dueAmount, _ExcelStyle.money),
      _ExcelCell.number(invoice.returnCreditNoteAmount, _ExcelStyle.money),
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
    _ExcelCell.empty(),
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
    _ExcelCell.formula(
      _sumFormula('P', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('Q', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('R', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('S', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('T', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('U', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('V', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('W', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('X', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('Y', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('Z', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.empty(),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
  sheet.addBlankRow();
}

void _addItemLedger(
  _WorksheetBuilder sheet,
  List<SalesReportItemRow> items,
) {
  sheet.addSection(
    'Item Register',
    'Item-level HUID, purity, weight, rate and value',
  );
  sheet.addRow([
    _ExcelCell.text('S.No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Invoice No', _ExcelStyle.tableHeader),
    _ExcelCell.text('Date', _ExcelStyle.tableHeader),
    _ExcelCell.text('Customer', _ExcelStyle.tableHeader),
    _ExcelCell.text('Type', _ExcelStyle.tableHeader),
    _ExcelCell.text('Metal', _ExcelStyle.tableHeader),
    _ExcelCell.text('Item', _ExcelStyle.tableHeader),
    _ExcelCell.text('HUID', _ExcelStyle.tableHeader),
    _ExcelCell.text('Purity', _ExcelStyle.tableHeader),
    _ExcelCell.text('Pcs', _ExcelStyle.tableHeader),
    _ExcelCell.text('Gross Wt', _ExcelStyle.tableHeader),
    _ExcelCell.text('Less Wt', _ExcelStyle.tableHeader),
    _ExcelCell.text('Net Wt', _ExcelStyle.tableHeader),
    _ExcelCell.text('Rate', _ExcelStyle.tableHeader),
    _ExcelCell.text('Making Charges', _ExcelStyle.tableHeader),
    _ExcelCell.text('Item Amount', _ExcelStyle.tableHeader),
  ]);
  final tableHeaderRow = sheet.currentRow;
  for (var index = 0; index < items.length; index++) {
    final item = items[index];
    sheet.addRow([
      _ExcelCell.number(index + 1, _ExcelStyle.integer),
      _ExcelCell.text(item.billNo, _ExcelStyle.strong),
      _ExcelCell.text(SalesReportExportFormatters.dateTime(item.billDate)),
      _ExcelCell.text(item.customerName),
      _ExcelCell.text(item.isGst ? 'GST BILL' : 'NORMAL'),
      _ExcelCell.text(item.metalType),
      _ExcelCell.text(item.itemName),
      _ExcelCell.text(item.huid.isEmpty ? 'Not linked' : item.huid),
      _ExcelCell.text(item.purity),
      _ExcelCell.number(item.quantity, _ExcelStyle.integer),
      _ExcelCell.number(item.grossWeight, _ExcelStyle.weight),
      _ExcelCell.number(item.lessWeight, _ExcelStyle.weight),
      _ExcelCell.number(item.netWeight, _ExcelStyle.weight),
      _ExcelCell.number(item.rate, _ExcelStyle.money),
      _ExcelCell.number(item.makingCharge, _ExcelStyle.money),
      _ExcelCell.number(item.itemTotal, _ExcelStyle.totalMoney),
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
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('J', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.integerStrong,
    ),
    _ExcelCell.formula(
      _sumFormula('K', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.formula(
      _sumFormula('L', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.formula(
      _sumFormula('M', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalWeight,
    ),
    _ExcelCell.empty(),
    _ExcelCell.formula(
      _sumFormula('O', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
    _ExcelCell.formula(
      _sumFormula('P', tableHeaderRow + 1, dataEndRow),
      _ExcelStyle.totalMoney,
    ),
  ]);
  sheet.setAutoFilter(tableHeaderRow, dataEndRow, 1, sheet.columnCount);
}
