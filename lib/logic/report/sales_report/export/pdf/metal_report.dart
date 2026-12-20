part of '../sales_report_pdf_builder.dart';

List<pw.Widget> _metalCompleteReportWidgets({
  required String metalTitle,
  required SalesReportSnapshot snapshot,
  required SalesReportExportIdentity identity,
}) {
  final widgets = <pw.Widget>[
    _pdfHeader('$metalTitle Sales Report', snapshot.filter, identity),
    pw.SizedBox(height: 14),
    _pdfSection(
      'Metal Sales Ledger',
      const ['Metric', 'Value'],
      _metalSalesLedgerRows(snapshot, metalTitle),
    ),
  ];

  if (snapshot.items.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Grade-wise Sales',
      const [
        'Grade',
        'Invoices',
        'Items',
        'Pcs',
        'Gross Wt',
        'Net Wt',
        'Making',
        'Sales',
      ],
      SalesReportExportFormatters.gradeRows(snapshot.items),
    );
  }

  if (snapshot.invoices.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Invoice Ledger',
      const [
        'S.No',
        'Invoice',
        'Date/Time',
        'Status',
        'Customer',
        'Mobile',
        'Type',
        'Metal Weight',
        'Gross',
        'Discount',
        'Taxable',
        'GST',
        'Final',
        'Paid',
        'Due',
      ],
      _metalInvoiceLedgerRows(snapshot.invoices, snapshot.items),
    );
  }

  if (snapshot.items.isNotEmpty) {
    _addPdfSection(
      widgets,
      'Item Ledger',
      const [
        'S.No',
        'Invoice',
        'Date',
        'Customer',
        'Type',
        'Item',
        'HUID',
        'Purity',
        'Pcs',
        'Gross',
        'Less',
        'Net',
        'Rate',
        'Making',
        'Total',
      ],
      _metalItemLedgerRows(snapshot.items),
    );
  }

  return widgets;
}

void _addPdfSection(
  List<pw.Widget> widgets,
  String title,
  List<String> headers,
  List<List<String>> rows,
) {
  widgets
    ..add(pw.SizedBox(height: 12))
    ..add(
      pw.NewPage(
        freeSpace: _sectionStartFreeSpace(
          columnCount: headers.length,
          rowCount: rows.isEmpty ? 1 : rows.length,
        ),
      ),
    )
    ..add(_pdfSection(title, headers, rows));
}

void _addOptionalInvoiceSection(
  List<pw.Widget> widgets, {
  required String title,
  required List<SalesReportInvoiceRow> invoices,
  required List<String> headers,
  required List<List<String>> Function(List<SalesReportInvoiceRow>) rows,
}) {
  if (invoices.isEmpty) return;
  _addPdfSection(widgets, title, headers, rows(invoices));
}

pw.Widget _pdfSection(
  String title,
  List<String> headers,
  List<List<String>> rows,
) {
  final table = pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows.isEmpty ? [List.filled(headers.length, 'No records')] : rows,
    headerStyle: pw.TextStyle(
      fontSize: 8.6,
      fontWeight: pw.FontWeight.bold,
      color: SalesReportPdfBuilder._black,
    ),
    cellStyle:
        const pw.TextStyle(fontSize: 8.2, color: SalesReportPdfBuilder._black),
    headerDecoration:
        const pw.BoxDecoration(color: SalesReportPdfBuilder._gold),
    oddRowDecoration:
        const pw.BoxDecoration(color: SalesReportPdfBuilder._softGold),
    border:
        pw.TableBorder.all(color: SalesReportPdfBuilder._black, width: 0.35),
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
  );
  final width = _sectionTableWidth(headers.length);
  return pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      color: SalesReportPdfBuilder._paper,
      border: pw.Border.all(color: SalesReportPdfBuilder._black, width: 0.35),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11.4,
            color: SalesReportPdfBuilder._black,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Container(
          color: SalesReportPdfBuilder._white,
          child: pw.Align(
            alignment: pw.Alignment.centerLeft,
            child:
                width == null ? table : pw.SizedBox(width: width, child: table),
          ),
        ),
      ],
    ),
  );
}

double? _sectionTableWidth(int columnCount) {
  if (columnCount <= 2) return 430;
  if (columnCount <= 6) return 620;
  if (columnCount <= 8) return 760;
  return null;
}

double _sectionStartFreeSpace({
  required int columnCount,
  required int rowCount,
}) {
  final visibleRows = rowCount > 10 ? 10 : rowCount;
  final rowHeight = columnCount <= 2 ? 18.0 : 16.0;
  return 56 + (visibleRows + 1) * rowHeight;
}
