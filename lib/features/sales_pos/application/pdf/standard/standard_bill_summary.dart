part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardBillSummary on PosLotusStandardInvoicePdfLayout {
  pw.Widget _billSummary(PosInvoiceStatement bill) {
    return _panelBody('BILL SUMMARY', [
      for (final line in bill.lines) ...[
        if (line.dividerBefore) _summaryDivider(),
        _pair(line.label, line.value, strong: line.strong),
      ],
    ]);
  }

  pw.Widget _summaryDivider() => pw.Container(
        height: 0.7,
        margin: const pw.EdgeInsets.only(top: 2, bottom: 7),
        color: PosLotusStandardInvoicePdfLayout._line,
      );

  pw.Widget _summaryTotal(String label, String amount,
          {PdfColor color = PdfColors.black}) =>
      pw.Padding(
          padding: const pw.EdgeInsets.fromLTRB(10, 2, 10, 9),
          child: pw.Container(
            width: double.infinity,
            decoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(3))),
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    label,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      color: color,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(width: 4),
                pw.Text(
                  amount,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ));
}
