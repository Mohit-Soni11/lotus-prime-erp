part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardSettlement on PosLotusStandardInvoicePdfLayout {
  pw.Widget _paymentAndSummary(PosInvoiceModel invoice) {
    final summary = _billSummary(invoice);
    if (suppressPaymentSettlement) return summary;
    final payments = PosInvoiceFinancialBreakdown.payments(invoice);
    final hasDue = PosInvoiceFinancialBreakdown.hasDue(invoice);
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    final payment = _panel('PAYMENT DETAILS', [
      if (payments.isEmpty)
        _pair('Payment Received', 'None')
      else
        for (final item in payments)
          _pair(_paymentLabel(item.label), _amount(item.amount)),
      pw.Container(
        height: 0.7,
        margin: const pw.EdgeInsets.only(top: 2, bottom: 7),
        color: PosLotusStandardInvoicePdfLayout._line,
      ),
      _pair('Total Payment Applied', _amount(invoice.totalPaid), strong: true),
      if (duePaymentDateLabel != null)
        _pair(
          duePaymentDateLabel,
          PosLotusStandardInvoicePdfLayout._dateFormat
              .format(invoice.lastDuePaymentAt!),
          strong: true,
        ),
      if (hasDue)
        _pair('Due Balance', _amount(invoice.balanceDue), strong: true),
      if (invoice.promiseDate != null && hasDue)
        _pair(
            'Payment Due By',
            PosLotusStandardInvoicePdfLayout._dateFormat
                .format(invoice.promiseDate!)),
      if (invoice.changeSettlementAmount > posInvoiceMoneyEpsilon)
        _pair('Excess Payment Settlement',
            _amount(invoice.changeSettlementAmount)),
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

  String _paymentLabel(String label) => switch (label) {
        'Cash' => 'Cash Received',
        'UPI' => 'UPI Received',
        'Card' => 'Card Payment Received',
        'Customer Advance' => 'Advance Applied',
        'Due Collection' => 'Due Payment Received',
        _ => label,
      };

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
