part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardBillSummary on PosLotusStandardInvoicePdfLayout {
  pw.Widget _billSummary(PosInvoiceModel invoice) {
    final bill = PosInvoiceStatement.bill(invoice,
        showGstBreakup: _showGstBreakup(invoice));
    return _panel('BILL SUMMARY', [
      for (final line in bill.lines) ...[
        if (line.dividerBefore) _summaryDivider(),
        _pair(line.label, line.value, strong: line.strong),
      ],
      _summaryDivider(),
      _summaryTotal(bill.total.label, bill.total.value),
    ]);
  }

  pw.Widget _summaryDivider() => pw.Container(
        height: 0.7,
        margin: const pw.EdgeInsets.only(top: 2, bottom: 7),
        color: PosLotusStandardInvoicePdfLayout._line,
      );

  pw.Widget _summaryTotal(String label, String amount) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 1),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        color: PdfColors.grey100,
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9.5,
                  color: PosLotusStandardInvoicePdfLayout._ink,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Text(
              amount,
              style: pw.TextStyle(
                fontSize: 11,
                color: PosLotusStandardInvoicePdfLayout._ink,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );
}
