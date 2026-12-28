part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardSettlement on PosLotusStandardInvoicePdfLayout {
  pw.Widget _paymentAndSummary(PosInvoiceModel invoice) {
    final summary = _billSummary(invoice);
    if (suppressPaymentSettlement) return summary;
    final date = PosInvoiceStatement.collectionDate(
        invoice, PosLotusStandardInvoicePdfLayout._dateFormat);
    final payment = _panel('PAYMENT DETAILS', [
      for (final item in PosInvoiceStatement.receipts(invoice))
        _pair(item.label, item.value),
      _summaryDivider(),
      _pair(PosInvoiceFinancialBreakdown.totalPaymentApplied,
          PosInvoiceStatement.amount(invoice.totalPaid),
          strong: true),
      if (date != null) _pair(date.label, date.value, strong: true),
      if (PosInvoiceFinancialBreakdown.hasDue(invoice))
        _pair(PosInvoiceFinancialBreakdown.dueBalance,
            PosInvoiceStatement.amount(invoice.balanceDue),
            strong: true, color: PosInvoiceDetails.dueRed),
      if (invoice.changeSettlementAmount > posInvoiceMoneyEpsilon)
        _pair('Excess Payment Settlement',
            PosInvoiceStatement.amount(invoice.changeSettlementAmount)),
    ]);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: payment),
        pw.SizedBox(width: 8),
        pw.Expanded(child: summary),
      ],
    );
  }

  pw.Widget _amountWords(PosInvoiceModel invoice) {
    final words = StandardAmountWords.rupees(invoice.netPayable.abs());
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusStandardInvoicePdfLayout._line, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            invoice.netPayable < -posInvoiceDueEpsilon
                ? 'REFUND AMOUNT IN WORDS'
                : 'AMOUNT IN WORDS',
            style: pw.TextStyle(
                fontSize: 8.7,
                color: PosLotusStandardInvoicePdfLayout._ink,
                fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            words,
            style: pw.TextStyle(
                fontSize: 9.1,
                color: PosLotusStandardInvoicePdfLayout._ink,
                fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _signatureAndFooter(PosInvoiceModel invoice) {
    return LotusStandardInvoiceFooter.build(invoice);
  }
}
