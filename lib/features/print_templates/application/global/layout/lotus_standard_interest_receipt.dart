part of '../lotus_print_template_renderer_registry.dart';

/// Compact Girvi interest receipt layout.
List<pw.Widget> _buildLotusStandardInterestReceipt(
  LotusPrintableDocument document, {
  required bool isDuplicateCopy,
}) {
  final calculation = document.preItemTables;
  final payment = document.itemTable;
  final summary = document.settlementPanels.first;
  return [
    if (isDuplicateCopy) _receiptDuplicateStamp(),
    pw.Text(
      document.title,
      style: pw.TextStyle(
        fontSize: 20,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.black,
      ),
    ),
    pw.SizedBox(height: 9),
    _interestReceiptRule(),
    pw.SizedBox(height: 11),
    _interestReceiptHeading(document.primaryPanel.title),
    pw.SizedBox(height: 8),
    for (final detail in document.primaryPanel.details) ...[
      _interestReceiptDetailRow(detail),
      pw.SizedBox(height: 5),
    ],
    pw.SizedBox(height: 8),
    _interestReceiptRule(),
    if (calculation.isNotEmpty) ...[
      pw.SizedBox(height: 13),
      _interestReceiptTableTitle(calculation.first.title),
      _interestReceiptGrid(
        calculation.first,
        columnFlex: const [1.55, 1.05, 0.8, 1.15, 0.7, 1.2, 1.3],
        centeredColumns: const {2, 4},
      ),
      pw.SizedBox(height: 16),
    ],
    _interestReceiptTableTitle(payment.title),
    _interestReceiptGrid(
      payment,
      columnFlex: const [0.55, 1.75, 0.65, 1.15, 1.2, 1.25],
      centeredColumns: const {0, 2},
    ),
    pw.SizedBox(height: 16),
    _interestReceiptSummary(summary),
  ];
}

pw.Widget _interestReceiptRule() =>
    pw.Container(height: 0.8, color: PdfColors.black);

pw.Widget _receiptDuplicateStamp() => pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.8),
      ),
      child: pw.Text('DUPLICATE COPY',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black)),
    );

pw.Widget _interestReceiptHeading(String title) => pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.black,
      ),
    );

pw.Widget _interestReceiptTableTitle(String title) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.black, width: 0.85),
          left: pw.BorderSide(color: PdfColors.black, width: 0.85),
          right: pw.BorderSide(color: PdfColors.black, width: 0.85),
        ),
      ),
      child: _interestReceiptHeading(title),
    );

pw.Widget _interestReceiptDetailRow(LotusPrintableDetail detail) => pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 127,
          child: pw.Text(detail.label,
              style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black)),
        ),
        pw.SizedBox(
          width: 15,
          child: pw.Text(':',
              style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black)),
        ),
        pw.Expanded(
          child: pw.Text(detail.value,
              style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black)),
        ),
      ],
    );

pw.Widget _interestReceiptGrid(
  LotusPrintableTable table, {
  required List<double> columnFlex,
  required Set<int> centeredColumns,
}) {
  assert(table.headers.length == columnFlex.length);
  return pw.Table(
    columnWidths: {
      for (var index = 0; index < columnFlex.length; index++)
        index: pw.FlexColumnWidth(columnFlex[index]),
    },
    border: const pw.TableBorder(
      top: pw.BorderSide(color: PdfColors.black, width: 0.85),
      bottom: pw.BorderSide(color: PdfColors.black, width: 0.85),
      left: pw.BorderSide(color: PdfColors.black, width: 0.85),
      right: pw.BorderSide(color: PdfColors.black, width: 0.85),
      horizontalInside: pw.BorderSide(color: PdfColors.black, width: 0.7),
      verticalInside: pw.BorderSide(color: PdfColors.black, width: 0.7),
    ),
    children: [
      pw.TableRow(
        children: [
          for (var index = 0; index < table.headers.length; index++)
            _interestReceiptGridCell(
              table.headers[index],
              isHeader: true,
              centered: centeredColumns.contains(index),
            ),
        ],
      ),
      for (final row in table.rows)
        pw.TableRow(
          children: [
            for (var index = 0; index < row.length; index++)
              _interestReceiptGridCell(
                row[index],
                centered: centeredColumns.contains(index),
                rightAligned: index == row.length - 1,
              ),
          ],
        ),
    ],
  );
}

pw.Widget _interestReceiptGridCell(
  String value, {
  bool isHeader = false,
  bool centered = false,
  bool rightAligned = false,
}) =>
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5.5),
      child: pw.Text(
        value,
        textAlign: centered
            ? pw.TextAlign.center
            : rightAligned
                ? pw.TextAlign.right
                : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: isHeader ? 9.1 : 9.2,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );

pw.Widget _interestReceiptSummary(LotusPrintablePanel panel) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _interestReceiptHeading(panel.title),
          pw.SizedBox(height: 8),
          for (var index = 0; index < panel.details.length; index++) ...[
            if (index == 2) ...[
              pw.SizedBox(height: 3),
              pw.Container(height: 0.6, color: PdfColors.black),
              pw.SizedBox(height: 7),
            ],
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(panel.details[index].label,
                      style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.black)),
                ),
                pw.Text(panel.details[index].value,
                    style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black)),
              ],
            ),
            if (index != panel.details.length - 1) pw.SizedBox(height: 6),
          ],
        ],
      ),
    );
