part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardSettlement on PosLotusStandardInvoicePdfLayout {
  pw.Widget _paymentAndSummary(PosInvoiceModel invoice) {
    final bill = PosInvoiceStatement.bill(invoice,
        showGstBreakup: _showGstBreakup(invoice));
    final due = PosInvoiceFinancialBreakdown.hasDue(invoice);
    final date = PosInvoiceStatement.collectionDate(
        invoice, PosLotusStandardInvoicePdfLayout._dateFormat);
    final payment = suppressPaymentSettlement
        ? null
        : _panelBody('PAYMENT DETAILS', [
            for (final item in PosInvoiceStatement.receipts(invoice))
              _pair(item.label, item.value),
            if (date != null) _pair(date.label, date.value, strong: true),
            if (invoice.changeSettlementAmount > posInvoiceMoneyEpsilon)
              _pair('Excess Payment Settlement',
                  PosInvoiceStatement.amount(invoice.changeSettlementAmount)),
            if (due) ...[
              _summaryDivider(),
              _pair(PosInvoiceFinancialBreakdown.totalPaymentApplied,
                  PosInvoiceStatement.amount(invoice.totalPaid),
                  strong: true),
            ],
          ]);

    pw.Widget columns(pw.Widget? left, pw.Widget right,
            {bool stretch = false}) =>
        pw.Row(
          crossAxisAlignment: stretch
              ? pw.CrossAxisAlignment.stretch
              : pw.CrossAxisAlignment.start,
          children: [
            if (left != null) ...[
              pw.Expanded(child: left),
              pw.SizedBox(width: 8),
            ],
            pw.Expanded(child: right),
          ],
        );
    pw.Widget frame() => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
                color: PosLotusStandardInvoicePdfLayout._line, width: .7),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
          ),
        );

    // The taller body sets the height of both frames. Totals share a baseline.
    return pw.Stack(overflow: pw.Overflow.visible, children: [
      pw.Positioned.fill(
          child: columns(payment == null ? null : frame(), frame(),
              stretch: true)),
      pw.Column(children: [
        columns(payment, _billSummary(bill)),
        columns(
          payment == null
              ? null
              : _summaryTotal(
                  due
                      ? PosInvoiceFinancialBreakdown.dueBalance
                      : PosInvoiceFinancialBreakdown.totalPaymentApplied,
                  PosInvoiceStatement.amount(
                      due ? invoice.balanceDue : invoice.totalPaid),
                  color: PosInvoiceDetails.statusColor(invoice),
                ),
          _summaryTotal(bill.total.label, bill.total.value),
        ),
      ]),
    ]);
  }
}
