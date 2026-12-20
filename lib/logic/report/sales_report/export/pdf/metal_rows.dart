part of '../sales_report_pdf_builder.dart';

List<List<String>> _metalSalesLedgerRows(
  SalesReportSnapshot snapshot,
  String metalTitle,
) {
  final summary = snapshot.summary;
  final pieces = snapshot.metals.fold<int>(
    0,
    (sum, metal) => sum + metal.pieces,
  );
  final grossWeight = snapshot.metals.fold<double>(
    0,
    (sum, metal) => sum + metal.grossWeight,
  );
  return [
    ['Metal', metalTitle],
    ['Invoices', '${summary.invoiceCount}'],
    ['GST Bills', '${summary.gstInvoiceCount}'],
    ['Normal Bills', '${summary.nonGstInvoiceCount}'],
    ['Pieces', '$pieces'],
    ['Gross Weight', SalesReportExportFormatters.weight(grossWeight)],
    [
      'Net Weight',
      SalesReportExportFormatters.totalNetWeightWithBreakdown(snapshot.items),
    ],
    ['Making', SalesReportExportFormatters.money(summary.makingAmount)],
    ['Sales Value', SalesReportExportFormatters.money(summary.grossAmount)],
    ['Taxable', SalesReportExportFormatters.money(summary.taxableAmount)],
    ['GST', SalesReportExportFormatters.money(summary.gstAmount)],
    ['Final Amount', SalesReportExportFormatters.money(summary.finalAmount)],
  ];
}

List<List<String>> _metalInvoiceLedgerRows(
  List<SalesReportInvoiceRow> invoices,
  List<SalesReportItemRow> items,
) {
  final weights = _metalWeightByBill(items);
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].paymentStatus,
        invoices[index].customerName,
        invoices[index].mobile,
        invoices[index].isGst ? 'GST BILL' : 'NORMAL',
        weights[invoices[index].billId] ?? '',
        SalesReportExportFormatters.money(invoices[index].grossAmount),
        SalesReportExportFormatters.money(invoices[index].discountAmount),
        SalesReportExportFormatters.money(invoices[index].taxableAmount),
        SalesReportExportFormatters.money(invoices[index].gstAmount),
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].paidAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
      ],
    [
      'TOTAL',
      '${invoices.length} invoices',
      '',
      '',
      '',
      '',
      '',
      SalesReportExportFormatters.totalNetWeightWithBreakdown(items),
      _moneyTotal(invoices, (row) => row.grossAmount),
      _moneyTotal(invoices, (row) => row.discountAmount),
      _moneyTotal(invoices, (row) => row.taxableAmount),
      _moneyTotal(invoices, (row) => row.gstAmount),
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.paidAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
    ],
  ];
}

List<List<String>> _metalItemLedgerRows(
  List<SalesReportItemRow> items,
) {
  return [
    for (var index = 0; index < items.length; index++)
      [
        '${index + 1}',
        items[index].billNo,
        SalesReportExportFormatters.date(items[index].billDate),
        items[index].customerName,
        items[index].isGst ? 'GST BILL' : 'NORMAL',
        items[index].itemName,
        items[index].huid.isEmpty ? 'Not linked' : items[index].huid,
        items[index].purity,
        '${items[index].quantity}',
        SalesReportExportFormatters.weight(items[index].grossWeight),
        SalesReportExportFormatters.weight(items[index].lessWeight),
        SalesReportExportFormatters.weight(items[index].netWeight),
        SalesReportExportFormatters.money(items[index].rate),
        SalesReportExportFormatters.money(items[index].makingCharge),
        SalesReportExportFormatters.money(items[index].itemTotal),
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
      '${items.fold(0, (sum, item) => sum + item.quantity)}',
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

Map<int, String> _metalWeightByBill(List<SalesReportItemRow> items) {
  final totals = <int, Map<String, double>>{};
  for (final item in items) {
    final billTotals = totals.putIfAbsent(item.billId, () => {});
    final metal = item.metalType.trim().isEmpty ? 'Metal' : item.metalType;
    billTotals[metal] = (billTotals[metal] ?? 0) + item.netWeight;
  }
  return {
    for (final entry in totals.entries)
      entry.key: (entry.value.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
          .map((weight) {
        return '${weight.key} ${SalesReportExportFormatters.weight(weight.value)}';
      }).join(' | '),
  };
}

List<List<String>> _invoiceIdentityRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.dateTime(invoices[index].billDate),
        invoices[index].paymentStatus,
        invoices[index].customerName,
        invoices[index].mobile,
        invoices[index].customerGstin,
        invoices[index].businessType,
        invoices[index].placeOfSupply,
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '${invoices.length} invoices',
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      '',
    ],
  ];
}

List<List<String>> _invoiceTaxRegisterRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.money(invoices[index].grossAmount),
        SalesReportExportFormatters.money(invoices[index].discountAmount),
        SalesReportExportFormatters.money(invoices[index].taxableAmount),
        SalesReportExportFormatters.money(_gstBreakup(invoices[index]).cgst),
        SalesReportExportFormatters.money(_gstBreakup(invoices[index]).sgst),
        SalesReportExportFormatters.money(_gstBreakup(invoices[index]).igst),
        SalesReportExportFormatters.money(invoices[index].roundOffAmount),
        SalesReportExportFormatters.money(invoices[index].finalAmount),
      ],
    [
      'TOTAL',
      '',
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + row.grossAmount),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + row.discountAmount),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + row.taxableAmount),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + _gstBreakup(row).cgst),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + _gstBreakup(row).sgst),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + _gstBreakup(row).igst),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + row.roundOffAmount),
      ),
      SalesReportExportFormatters.money(
        invoices.fold(0, (sum, row) => sum + row.finalAmount),
      ),
    ],
  ];
}
