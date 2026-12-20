part of '../sales_report_pdf_builder.dart';

pw.Widget _pdfHeader(
  String title,
  SalesReportFilter filter,
  SalesReportExportIdentity identity,
) {
  final shopName = identity.shopName.trim().isEmpty
      ? 'Sales Report'
      : identity.shopName.trim();
  return pw.Container(
    padding: const pw.EdgeInsets.all(14),
    decoration: const pw.BoxDecoration(color: SalesReportPdfBuilder._dark),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                shopName.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 16,
                  color: SalesReportPdfBuilder._white,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 11,
                  color: SalesReportPdfBuilder._white,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              for (final line in identity.headerLines.take(2))
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 2),
                  child: pw.Text(
                    line,
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: SalesReportPdfBuilder._white,
                    ),
                  ),
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Text(
          SalesReportExportFormatters.periodLabel(filter),
          style: pw.TextStyle(
            fontSize: 10,
            color: SalesReportPdfBuilder._white,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _pdfFooter(pw.Context context) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        'Generated ${DateFormat('d MMM yyyy, h:mm a').format(DateTime.now())}',
        style: const pw.TextStyle(
            fontSize: 8, color: SalesReportPdfBuilder._black),
      ),
      pw.Text(
        'Page ${context.pageNumber} of ${context.pagesCount}',
        style: const pw.TextStyle(
            fontSize: 8, color: SalesReportPdfBuilder._black),
      ),
    ],
  );
}

List<pw.Widget> _completeReportWidgets({
  required String reportTitle,
  required SalesReportSnapshot snapshot,
  required SalesReportExportIdentity identity,
}) {
  final normalInvoices = snapshot.invoices
      .where((invoice) => !invoice.isGst)
      .toList(growable: false);
  final gstInvoices = snapshot.invoices
      .where((invoice) => invoice.isGst)
      .toList(growable: false);

  final widgets = <pw.Widget>[
    _pdfHeader(reportTitle, snapshot.filter, identity),
    pw.SizedBox(height: 14),
    _pdfSection(
      'Sales Overview',
      const ['Metric', 'Value'],
      _executiveSalesOverviewRows(snapshot),
    ),
  ];

  if (snapshot.metals.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Metal Sales',
      [
        'Metal',
        'Bills With Metal',
        'Items',
        'Pcs',
        'Gross Wt',
        'Net Wt',
        'Making',
        'Sales',
      ],
      SalesReportExportFormatters.metalRows(snapshot.metals),
    );
  }

  if (normalInvoices.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Normal Sales Invoice Ledger',
      const [
        'S.No',
        'Bill No',
        'Date',
        'Customer',
        'Mobile',
        'Metal',
        'Sale Amount',
        'Discount',
        'Net Total',
        'Due',
        'Status',
      ],
      _normalSalesInvoiceLedgerRows(normalInvoices),
    );
  }

  if (gstInvoices.isNotEmpty) {
    _addPdfSection(
      widgets,
      'GST Sales Invoice Ledger',
      const [
        'S.No',
        'Bill No',
        'Date',
        'Customer',
        'GSTIN',
        'Taxable Sales',
        'GST',
        'Invoice Total',
        'Due',
        'Status',
      ],
      _gstSalesInvoiceLedgerRows(gstInvoices),
    );
  }

  if (snapshot.items.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Sales Item Ledger',
      [
        'S.No',
        'Bill No',
        'Date',
        'Customer',
        'Metal',
        'Item',
        'Purity',
        'Pcs',
        'Gross Wt',
        'Net Wt',
        'Line Total',
      ],
      _salesItemLedgerRows(snapshot.items),
    );
    _addPdfSection(
      widgets,
      'Metal-wise Sales Ledger',
      const [
        'S.No',
        'Metal',
        'Bills With Metal',
        'Items',
        'Pcs',
        'Gross Wt',
        'Net Wt',
        'Making',
        'Sales',
      ],
      _metalWiseLedgerRows(snapshot.metals),
    );
  }

  _addOptionalInvoiceSection(
    widgets,
    title: 'Sales Advance Ledger',
    invoices: snapshot.invoices
        .where((invoice) => invoice.advanceAmount.abs() > 0.005)
        .toList(growable: false),
    headers: const [
      'S.No',
      'Invoice',
      'Date/Time',
      'Customer',
      'Mobile',
      'Invoice Total',
      'Advance',
      'Cash',
      'UPI',
      'Card',
      'Bank',
      'Paid',
      'Due',
      'Payment',
      'Bill Status',
    ],
    rows: _advanceRegisterRows,
  );
  _addOptionalInvoiceSection(
    widgets,
    title: 'Due Sales Ledger',
    invoices: snapshot.invoices
        .where((invoice) => invoice.dueAmount.abs() > 0.005)
        .toList(growable: false),
    headers: const [
      'S.No',
      'Invoice',
      'Date/Time',
      'Customer',
      'Mobile',
      'GSTIN',
      'B2B/B2C',
      'Place',
      'Invoice Total',
      'Advance',
      'Paid',
      'Due',
      'Cash',
      'UPI/Card/Bank',
      'Bill Status',
    ],
    rows: _dueRegisterRows,
  );
  _addOptionalInvoiceSection(
    widgets,
    title: 'Old Gold Adjustment Ledger',
    invoices: snapshot.invoices
        .where((invoice) => invoice.tradeInDeduction.abs() > 0.005)
        .toList(growable: false),
    headers: const [
      'S.No',
      'Invoice',
      'Date/Time',
      'Customer',
      'Mobile',
      'Gross',
      'Old Gold Adj.',
      'Invoice Total',
      'Cash',
      'UPI',
      'Card',
      'Paid',
      'Due',
      'Bill Status',
    ],
    rows: _oldGoldRegisterRows,
  );
  _addOptionalInvoiceSection(
    widgets,
    title: 'Return and Reversal Ledger',
    invoices: snapshot.invoices
        .where((invoice) => invoice.returnCreditNoteAmount.abs() > 0.005)
        .toList(growable: false),
    headers: const [
      'S.No',
      'Invoice',
      'Date/Time',
      'Customer',
      'Mobile',
      'Invoice Total',
      'Return/Credit',
      'Paid',
      'Due',
      'Payment',
      'Bill Status',
    ],
    rows: _returnCreditRegisterRows,
  );

  final goldPurityRows = _goldPurityLedgerRows(snapshot.items);
  if (goldPurityRows.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Gold Purity Ledger',
      const [
        'S.No',
        'Purity',
        'Bills With Purity',
        'Lines',
        'Pcs',
        'Gross Wt',
        'Net Wt',
        'Making',
        'Sales',
      ],
      goldPurityRows,
    );
  }

  return widgets;
}
