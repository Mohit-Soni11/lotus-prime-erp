part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureComponents on PosLotusSignatureInvoicePdfLayout {
  // Measure the whole closing block before pagination. Only the space
  // between the signed totals and the closing message may stretch.
  pw.Widget _anchoredSettlement(
      pw.Widget summary, pw.Widget amount, pw.Widget? closing,
      {required bool compact}) {
    return pw.Expanded(
        child: pw.Inseparable(
            child: pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
          pw.SizedBox(height: compact ? 9 : 14),
          summary,
          pw.SizedBox(height: compact ? 10 : 14),
          amount,
        ]),
        if (closing != null) closing,
      ],
    )));
  }

  pw.Widget _settlement(PosInvoiceModel invoice) {
    final split = scopeService.collectMetals(invoice).any((metal) =>
        PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
            invoice, _configFor(metal)));
    final bill = PosInvoiceStatement.bill(invoice, showGstBreakup: split);
    final due = PosInvoiceFinancialBreakdown.hasDue(invoice);
    final applied = InvoiceStatementLine(
        PosInvoiceFinancialBreakdown.totalPaymentApplied,
        PosInvoiceStatement.amount(invoice.totalPaid));
    final balance = InvoiceStatementLine(
        PosInvoiceFinancialBreakdown.dueBalance,
        PosInvoiceStatement.amount(invoice.balanceDue));
    final date = PosInvoiceStatement.collectionDate(
        invoice, PosLotusSignatureInvoicePdfLayout._dateFormat);
    final paidColor = PosInvoiceDetails.appliedColor(invoice);
    final receipts = [
      ...PosInvoiceStatement.receipts(invoice),
      if (date != null) date,
      if (invoice.changeSettlementAmount > posInvoiceMoneyEpsilon)
        InvoiceStatementLine('Excess Payment Settlement',
            PosInvoiceStatement.amount(invoice.changeSettlementAmount)),
      if (due)
        InvoiceStatementLine(applied.label, applied.value,
            strong: true, dividerBefore: true),
    ];
    // Align the final figures even when GST or mixed payment adds extra lines.
    return pw.Inseparable(
        child: pw.Table(
      defaultColumnWidth: const pw.FlexColumnWidth(),
      border: const pw.TableBorder(
          top: SignatureStyle.hairline,
          verticalInside: SignatureStyle.hairline,
          bottom: pw.BorderSide(color: SignatureStyle.gold, width: 1)),
      children: [
        pw.TableRow(children: [
          if (!suppressPaymentSettlement) _panel('PAYMENT DETAILS', receipts),
          _panel('BILL SUMMARY', bill.lines),
        ]),
        pw.TableRow(
            decoration: const pw.BoxDecoration(
                color: SignatureStyle.silk,
                border: pw.Border(top: SignatureStyle.hairline)),
            children: [
              if (!suppressPaymentSettlement)
                _figure(due ? balance : applied,
                    due ? PosInvoiceDetails.dueRed : paidColor),
              _figure(bill.total, SignatureStyle.navy),
            ]),
      ],
    ));
  }

  pw.Widget _panel(String title, List<InvoiceStatementLine> lines) =>
      pw.Padding(
          padding: const pw.EdgeInsets.fromLTRB(10, 10, 10, 9),
          child: pw.Column(children: [
            SignatureStyle.heading(title),
            pw.SizedBox(height: 5),
            for (final line in lines) ...[
              if (line.dividerBefore)
                pw.Container(
                    height: .55,
                    color: SignatureStyle.line,
                    margin: const pw.EdgeInsets.only(top: 4, bottom: 1)),
              pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 5),
                  child: _pair(line, PdfColors.black)),
            ],
          ]));

  pw.Widget _figure(InvoiceStatementLine line, PdfColor color) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      child: _pair(line, color, total: true));

  pw.Widget _pair(InvoiceStatementLine line, PdfColor color,
          {bool total = false}) =>
      pw.Row(children: [
        pw.Expanded(
            flex: 6,
            child: pw.Text(line.label,
                style: SignatureStyle.ink(total ? 10.5 : 9.6,
                    color: color, tracking: total ? .15 : 0))),
        pw.SizedBox(width: 4),
        pw.Expanded(
            flex: 5,
            child: pw.SizedBox(
                height: total ? 20 : 14,
                child: pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(line.value,
                        style: SignatureStyle.ink(total ? 14 : 9.9,
                            color: color))))),
      ]);
}
