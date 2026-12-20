part of '../sales_report_pdf_builder.dart';

List<List<String>> _paymentCollectionRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].cashAmount),
        SalesReportExportFormatters.money(invoices[index].upiAmount),
        SalesReportExportFormatters.money(invoices[index].cardAmount),
        SalesReportExportFormatters.money(invoices[index].bankAmount),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].paymentStatus,
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.cashAmount),
      _moneyTotal(invoices, (row) => row.upiAmount),
      _moneyTotal(invoices, (row) => row.cardAmount),
      _moneyTotal(invoices, (row) => row.bankAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
    ],
  ];
}

List<List<String>> _paymentAdjustmentRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.money(invoices[index].advanceAmount),
        SalesReportExportFormatters.money(invoices[index].tradeInDeduction),
        SalesReportExportFormatters.money(
          invoices[index].returnCreditNoteAmount,
        ),
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '',
      _moneyTotal(invoices, (row) => row.advanceAmount),
      _moneyTotal(invoices, (row) => row.tradeInDeduction),
      _moneyTotal(invoices, (row) => row.returnCreditNoteAmount),
      '',
    ],
  ];
}

List<List<String>> _advanceRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].advanceAmount),
        SalesReportExportFormatters.money(invoices[index].cashAmount),
        SalesReportExportFormatters.money(invoices[index].upiAmount),
        SalesReportExportFormatters.money(invoices[index].cardAmount),
        SalesReportExportFormatters.money(invoices[index].bankAmount),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].paymentStatus,
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.advanceAmount),
      _moneyTotal(invoices, (row) => row.cashAmount),
      _moneyTotal(invoices, (row) => row.upiAmount),
      _moneyTotal(invoices, (row) => row.cardAmount),
      _moneyTotal(invoices, (row) => row.bankAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
      '',
    ],
  ];
}

List<List<String>> _dueRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        invoices[index].customerGstin,
        invoices[index].businessType,
        invoices[index].placeOfSupply,
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].advanceAmount),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        SalesReportExportFormatters.money(invoices[index].cashAmount),
        SalesReportExportFormatters.money(
          invoices[index].upiAmount +
              invoices[index].cardAmount +
              invoices[index].bankAmount,
        ),
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.advanceAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      _moneyTotal(invoices, (row) => row.cashAmount),
      SalesReportExportFormatters.money(
        invoices.fold(
          0,
          (sum, row) => sum + row.upiAmount + row.cardAmount + row.bankAmount,
        ),
      ),
      '',
    ],
  ];
}

List<List<String>> _oldGoldRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        SalesReportExportFormatters.money(invoices[index].grossAmount),
        SalesReportExportFormatters.money(invoices[index].tradeInDeduction),
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].cashAmount),
        SalesReportExportFormatters.money(invoices[index].upiAmount),
        SalesReportExportFormatters.money(invoices[index].cardAmount),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.grossAmount),
      _moneyTotal(invoices, (row) => row.tradeInDeduction),
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.cashAmount),
      _moneyTotal(invoices, (row) => row.upiAmount),
      _moneyTotal(invoices, (row) => row.cardAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
    ],
  ];
}

List<List<String>> _returnCreditRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(
          invoices[index].returnCreditNoteAmount,
        ),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].paymentStatus,
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.returnCreditNoteAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
      '',
    ],
  ];
}
