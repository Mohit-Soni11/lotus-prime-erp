part of '../sales_report_pdf_builder.dart';

List<List<String>> _executiveSalesOverviewRows(
  SalesReportSnapshot snapshot,
) {
  final summary = snapshot.summary;
  final liability = snapshot.gstLiability;
  final returnCredit = snapshot.invoices.fold<double>(
    0,
    (sum, invoice) => sum + invoice.returnCreditNoteAmount,
  );
  final rows = <List<String>>[
    [
      'Report Period',
      SalesReportExportFormatters.periodLabel(snapshot.filter),
    ],
    ['Total Invoices', '${summary.invoiceCount} bills'],
    ['Total Sales', SalesReportExportFormatters.money(summary.finalAmount)],
    [
      'Net Weight Sold',
      SalesReportExportFormatters.totalNetWeightWithBreakdown(snapshot.items),
    ],
  ];

  if (liability.nonGstInvoiceCount > 0) {
    rows.add([
      'Normal Bill Sales',
      '${SalesReportExportFormatters.money(liability.nonGstSalesAmount)} '
          '(${liability.nonGstInvoiceCount} bills)',
    ]);
  }
  if (liability.gstInvoiceCount > 0) {
    rows.add([
      'GST Bill Sales',
      '${SalesReportExportFormatters.money(liability.gstTaxableAmount)} '
          'before GST (${liability.gstInvoiceCount} bills)',
    ]);
  }
  if (liability.recordedGstAmount.abs() > 0.005) {
    rows.add([
      'GST Collected',
      SalesReportExportFormatters.money(liability.recordedGstAmount),
    ]);
  }
  if (liability.projectedGstAmount.abs() > 0.005) {
    rows.add([
      'Normal Bill GST Estimate',
      SalesReportExportFormatters.money(liability.projectedGstAmount),
    ]);
  }
  if (summary.dueAmount.abs() > 0.005) {
    rows.add([
      'Due Amount',
      SalesReportExportFormatters.money(summary.dueAmount),
    ]);
  }
  if (summary.advanceAmount.abs() > 0.005) {
    rows.add([
      'Advance Adjusted',
      SalesReportExportFormatters.money(summary.advanceAmount),
    ]);
  }
  if (returnCredit.abs() > 0.005) {
    rows.add([
      'Return/Reversal Credit',
      SalesReportExportFormatters.money(returnCredit),
    ]);
  }
  return rows;
}

List<List<String>> _normalSalesInvoiceLedgerRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.date(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].mobile,
        invoices[index].metalMix,
        SalesReportExportFormatters.money(invoices[index].taxableAmount),
        SalesReportExportFormatters.money(invoices[index].discountAmount),
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '${invoices.length} normal bills',
      '',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.taxableAmount),
      _moneyTotal(invoices, (row) => row.discountAmount),
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
    ],
  ];
}

List<List<String>> _gstSalesInvoiceLedgerRows(
  List<SalesReportInvoiceRow> invoices,
) {
  return [
    for (var index = 0; index < invoices.length; index++)
      [
        '${index + 1}',
        invoices[index].billNo,
        SalesReportExportFormatters.date(invoices[index].billDate),
        invoices[index].customerName,
        invoices[index].customerGstin.trim().isEmpty
            ? 'Unregistered'
            : invoices[index].customerGstin,
        SalesReportExportFormatters.money(invoices[index].taxableAmount),
        SalesReportExportFormatters.money(invoices[index].gstAmount),
        SalesReportExportFormatters.money(invoices[index].finalAmount),
        SalesReportExportFormatters.money(invoices[index].dueAmount),
        invoices[index].billStatus,
      ],
    [
      'TOTAL',
      '${invoices.length} GST bills',
      '',
      '',
      '',
      _moneyTotal(invoices, (row) => row.taxableAmount),
      _moneyTotal(invoices, (row) => row.gstAmount),
      _moneyTotal(invoices, (row) => row.finalAmount),
      _moneyTotal(invoices, (row) => row.dueAmount),
      '',
    ],
  ];
}

List<List<String>> _salesItemLedgerRows(
  List<SalesReportItemRow> items,
) {
  return [
    for (var index = 0; index < items.length; index++)
      [
        '${index + 1}',
        items[index].billNo,
        SalesReportExportFormatters.date(items[index].billDate),
        items[index].customerName,
        items[index].metalType,
        items[index].itemName,
        items[index].purity,
        '${items[index].quantity}',
        SalesReportExportFormatters.weight(items[index].grossWeight),
        SalesReportExportFormatters.weight(items[index].netWeight),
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
      '${items.fold(0, (sum, item) => sum + item.quantity)}',
      SalesReportExportFormatters.weight(
        items.fold(0, (sum, item) => sum + item.grossWeight),
      ),
      SalesReportExportFormatters.totalNetWeightWithBreakdown(items),
      SalesReportExportFormatters.money(
        items.fold(0, (sum, item) => sum + item.itemTotal),
      ),
    ],
  ];
}

List<List<String>> _metalWiseLedgerRows(
  List<SalesReportMetalSummary> metals,
) {
  return [
    for (var index = 0; index < metals.length; index++)
      [
        '${index + 1}',
        metals[index].metalType,
        '${metals[index].invoiceCount}',
        '${metals[index].itemCount}',
        '${metals[index].pieces}',
        SalesReportExportFormatters.weight(metals[index].grossWeight),
        SalesReportExportFormatters.weight(metals[index].netWeight),
        SalesReportExportFormatters.money(metals[index].makingAmount),
        SalesReportExportFormatters.money(metals[index].salesAmount),
      ],
    [
      'TOTAL',
      '${metals.length} metals',
      'Unique bills in overview',
      '${metals.fold(0, (sum, metal) => sum + metal.itemCount)}',
      '${metals.fold(0, (sum, metal) => sum + metal.pieces)}',
      SalesReportExportFormatters.weight(
        metals.fold(0, (sum, metal) => sum + metal.grossWeight),
      ),
      SalesReportExportFormatters.weight(
        metals.fold(0, (sum, metal) => sum + metal.netWeight),
      ),
      SalesReportExportFormatters.money(
        metals.fold(0, (sum, metal) => sum + metal.makingAmount),
      ),
      SalesReportExportFormatters.money(
        metals.fold(0, (sum, metal) => sum + metal.salesAmount),
      ),
    ],
  ];
}

List<List<String>> _goldPurityLedgerRows(
  List<SalesReportItemRow> items,
) {
  final goldItems = items.where(_isGoldItem).toList(growable: false);
  if (goldItems.isEmpty) return const [];

  final grouped = <String, List<SalesReportItemRow>>{};
  for (final item in goldItems) {
    final purity = item.purity.trim().isEmpty ? 'Unspecified' : item.purity;
    grouped.putIfAbsent(purity, () => []).add(item);
  }

  final purities = grouped.keys.toList()..sort();
  final rows = <List<String>>[
    for (var index = 0; index < purities.length; index++)
      _goldPurityRow(index + 1, purities[index], grouped[purities[index]]!),
  ];
  rows.add([
    'TOTAL',
    '${purities.length} purities',
    '${goldItems.map((item) => item.billId).toSet().length}',
    '${goldItems.length}',
    '${goldItems.fold(0, (sum, item) => sum + item.quantity)}',
    SalesReportExportFormatters.weight(
      goldItems.fold(0, (sum, item) => sum + item.grossWeight),
    ),
    SalesReportExportFormatters.weight(
      goldItems.fold(0, (sum, item) => sum + item.netWeight),
    ),
    SalesReportExportFormatters.money(
      goldItems.fold(0, (sum, item) => sum + item.makingCharge),
    ),
    SalesReportExportFormatters.money(
      goldItems.fold(0, (sum, item) => sum + item.itemTotal),
    ),
  ]);
  return rows;
}

List<String> _goldPurityRow(
  int serial,
  String purity,
  List<SalesReportItemRow> items,
) {
  return [
    '$serial',
    purity,
    '${items.map((item) => item.billId).toSet().length}',
    '${items.length}',
    '${items.fold(0, (sum, item) => sum + item.quantity)}',
    SalesReportExportFormatters.weight(
      items.fold(0, (sum, item) => sum + item.grossWeight),
    ),
    SalesReportExportFormatters.weight(
      items.fold(0, (sum, item) => sum + item.netWeight),
    ),
    SalesReportExportFormatters.money(
      items.fold(0, (sum, item) => sum + item.makingCharge),
    ),
    SalesReportExportFormatters.money(
      items.fold(0, (sum, item) => sum + item.itemTotal),
    ),
  ];
}

bool _isGoldItem(SalesReportItemRow item) {
  final metal = item.metalType.trim().toUpperCase();
  return metal == 'GOLD' || metal.contains('GOLD');
}
