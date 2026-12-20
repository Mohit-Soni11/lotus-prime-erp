part of '../sales_report_pdf_builder.dart';

List<List<String>> _itemIdentityRows(List<SalesReportItemRow> items) {
  return [
    for (var index = 0; index < items.length; index++)
      [
        '${index + 1}',
        items[index].billNo,
        SalesReportExportFormatters.date(items[index].billDate),
        items[index].customerName,
        items[index].isGst ? 'GST BILL' : 'NORMAL',
        items[index].metalType,
        items[index].itemName,
        items[index].huid.isEmpty ? 'Not linked' : items[index].huid,
        items[index].purity,
        '${items[index].quantity}',
      ],
    [
      'TOTAL',
      '${items.length} items',
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      '${items.fold(0, (sum, item) => sum + item.quantity)}',
    ],
  ];
}

List<List<String>> _itemAmountRows(List<SalesReportItemRow> items) {
  return [
    for (var index = 0; index < items.length; index++)
      [
        '${index + 1}',
        items[index].billNo,
        items[index].metalType,
        items[index].itemName,
        SalesReportExportFormatters.weight(items[index].grossWeight),
        SalesReportExportFormatters.weight(items[index].lessWeight),
        SalesReportExportFormatters.weight(items[index].netWeight),
        SalesReportExportFormatters.money(items[index].rate),
        SalesReportExportFormatters.money(items[index].makingCharge),
        SalesReportExportFormatters.money(items[index].itemTotal),
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      SalesReportExportFormatters.weight(
        items.fold(0, (sum, item) => sum + item.grossWeight),
      ),
      SalesReportExportFormatters.weight(
        items.fold(0, (sum, item) => sum + item.lessWeight),
      ),
      SalesReportExportFormatters.totalNetWeightWithBreakdown(items),
      '',
      SalesReportExportFormatters.money(
        items.fold(0, (sum, item) => sum + item.makingCharge),
      ),
      SalesReportExportFormatters.money(
        items.fold(0, (sum, item) => sum + item.itemTotal),
      ),
    ],
  ];
}

List<List<String>> _gradeItemRows(List<SalesReportItemRow> items) {
  return [
    for (var index = 0; index < items.length; index++)
      [
        '${index + 1}',
        items[index].billNo,
        items[index].customerName,
        items[index].itemName,
        items[index].huid.isEmpty ? 'Not linked' : items[index].huid,
        items[index].purity,
        '${items[index].quantity}',
        SalesReportExportFormatters.weight(items[index].grossWeight),
        SalesReportExportFormatters.weight(items[index].netWeight),
        SalesReportExportFormatters.money(items[index].rate),
        SalesReportExportFormatters.money(items[index].itemTotal),
      ],
    [
      'TOTAL',
      '',
      '',
      '',
      '',
      '',
      '${items.fold(0, (sum, item) => sum + item.quantity)}',
      SalesReportExportFormatters.weight(
        items.fold(0, (sum, item) => sum + item.grossWeight),
      ),
      SalesReportExportFormatters.weight(
        items.fold(0, (sum, item) => sum + item.netWeight),
      ),
      '',
      SalesReportExportFormatters.money(
        items.fold(0, (sum, item) => sum + item.itemTotal),
      ),
    ],
  ];
}

String _moneyTotal(
  List<SalesReportInvoiceRow> rows,
  double Function(SalesReportInvoiceRow row) selector,
) {
  return SalesReportExportFormatters.money(
    rows.fold<double>(0, (sum, row) => sum + selector(row)),
  );
}

_PdfGstBreakup _gstBreakup(SalesReportInvoiceRow invoice) {
  final total = _roundMoney(invoice.gstAmount);
  if (total.abs() <= 0.005) {
    return const _PdfGstBreakup(cgst: 0, sgst: 0, igst: 0);
  }
  final storedIgst = _roundMoney(invoice.igstAmount);
  if (storedIgst.abs() > 0.005) {
    return _PdfGstBreakup(cgst: 0, sgst: 0, igst: total);
  }
  var cgst = _roundMoney(invoice.cgstAmount);
  var sgst = _roundMoney(invoice.sgstAmount);
  if (cgst.abs() <= 0.005 && sgst.abs() <= 0.005) {
    cgst = _roundMoney(total / 2);
  }
  sgst = _roundMoney(total - cgst);
  return _PdfGstBreakup(
    cgst: cgst,
    sgst: sgst,
    igst: 0,
  );
}

double _roundMoney(double value) => (value * 100).round() / 100;
