part of '../pos_jewellery_invoice_pdf_layout.dart';

extension _ClassicSummary on PosJewelleryInvoicePdfLayout {
  pw.Widget _policyBlock(PosInvoiceModel invoice) {
    final entries = PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: metalPrintSettings,
    );

    if (entries.isEmpty) return pw.SizedBox.shrink();

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(11),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PosJewelleryInvoicePdfLayout._line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < entries.length; index++) ...[
            if (index > 0) pw.SizedBox(height: 6),
            pw.Text(
              entries[index].title.toUpperCase(),
              style: pw.TextStyle(
                color: isEconomy
                    ? EconomyInvoiceStyle.accent
                    : PosJewelleryInvoicePdfLayout._gold,
                fontSize: 9.2,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.25,
              ),
            ),
            pw.SizedBox(height: 2),
            ..._policyBodyLines(entries[index].body),
          ],
        ],
      ),
    );
  }

  List<pw.Widget> _policyBodyLines(String body) {
    final style = pw.TextStyle(
      color: PosJewelleryInvoicePdfLayout._ink,
      fontSize: 10.7,
      fontWeight: pw.FontWeight.bold,
      lineSpacing: 1.18,
    );
    final lines = PosInvoicePolicyCopy.lines(body);
    return [
      for (final rawLine in lines)
        if (rawLine.trim().isEmpty)
          pw.SizedBox(height: 4)
        else
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2.5),
            child: _policyText(rawLine, style: style, maxWidth: 500),
          ),
    ];
  }

  pw.Widget _policyText(
    String value, {
    required pw.TextStyle style,
    required double maxWidth,
  }) {
    final renderer = textRenderer;
    if (renderer == null) {
      return pw.Text(value, style: style);
    }
    return renderer.text(value, style: style, maxWidth: maxWidth);
  }

  pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: isEconomy ? PdfColors.black : PdfColors.white,
          fontSize: 7.4,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _bodyCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: PosJewelleryInvoicePdfLayout._ink,
          fontSize: 8.1,
          fontWeight: pw.FontWeight.bold,
          lineSpacing: 1.1,
        ),
      ),
    );
  }

  pw.Widget _totalsAndPayment(PosInvoiceModel invoice) {
    final showBreakup = scopeService.collectMetals(invoice).any((metal) =>
        PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
            invoice, _getMetalConfig(metal)));
    final bill = PosInvoiceStatement.bill(invoice, showGstBreakup: showBreakup);
    final showPayment = !suppressPaymentSettlement;
    final due = PosInvoiceFinancialBreakdown.hasDue(invoice);
    final applied = InvoiceStatementLine(
        PosInvoiceFinancialBreakdown.totalPaymentApplied,
        PosInvoiceStatement.amount(invoice.totalPaid),
        strong: true,
        dividerBefore: true);
    final paymentTotal = due
        ? InvoiceStatementLine(PosInvoiceFinancialBreakdown.dueBalance,
            PosInvoiceStatement.amount(invoice.balanceDue))
        : applied;
    final billTotal = _isScopedSectionExcess(invoice)
        ? InvoiceStatementLine('ADJUSTED IN FINAL BILL', bill.total.value)
        : bill.total;
    const ink = PosJewelleryInvoicePdfLayout._tableInk;
    // Keep both totals on the same baseline, even with split GST or several payments.
    return pw.Inseparable(
      child: pw.Table(
        defaultColumnWidth: const pw.FlexColumnWidth(),
        border: isEconomy
            ? EconomyInvoiceStyle.summaryBorder
            : pw.TableBorder.symmetric(
                outside: const pw.BorderSide(color: ink, width: .8),
                inside: const pw.BorderSide(color: ink, width: .5),
              ),
        children: [
          pw.TableRow(
            decoration: isEconomy
                ? null
                : const pw.BoxDecoration(
                    color: PosJewelleryInvoicePdfLayout._tableHeader),
            children: [
              if (showPayment) _statementHeading('PAYMENT DETAILS'),
              _statementHeading('BILL SUMMARY'),
            ],
          ),
          pw.TableRow(children: [
            if (showPayment)
              _statementBody(_paymentLines(invoice, due ? applied : null)),
            _statementBody(bill.lines),
          ]),
          pw.TableRow(
            decoration: isEconomy
                ? const pw.BoxDecoration(color: EconomyInvoiceStyle.tint)
                : null,
            verticalAlignment: pw.TableCellVerticalAlignment.middle,
            children: [
              if (showPayment)
                _statementLine(paymentTotal,
                    total: true, color: PosInvoiceDetails.statusColor(invoice)),
              _statementLine(billTotal, total: true),
            ],
          ),
        ],
      ),
    );
  }

  List<InvoiceStatementLine> _paymentLines(
      PosInvoiceModel invoice, InvoiceStatementLine? applied) {
    final date = PosInvoiceStatement.collectionDate(
        invoice, PosJewelleryInvoicePdfLayout._dateFormat);
    return [
      ...PosInvoiceStatement.receipts(invoice),
      if (applied != null) applied,
      if (date != null) date,
      if (invoice.changeSettlementAmount > posInvoiceMoneyEpsilon) ...[
        InvoiceStatementLine('Excess Payment Settlement',
            PosInvoiceStatement.amount(invoice.changeSettlementAmount),
            dividerBefore: true),
        if (invoice.changeSettlementMethod != null)
          InvoiceStatementLine('Settlement',
              _changeSettlementLabel(invoice.changeSettlementMethod)),
        if (invoice.changeSettlementPaymentMode != null)
          InvoiceStatementLine('Received Through',
              _paymentModeLabel(invoice.changeSettlementPaymentMode)),
      ],
    ];
  }

  pw.Widget _statementHeading(String label) => isEconomy
      ? pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: EconomyInvoiceStyle.heading(label))
      : pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.Text(
            label,
            textAlign: pw.TextAlign.center,
            tightBounds: true,
            style: pw.TextStyle(
              font: LotusPdfTheme.standardShopNameFont,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
              letterSpacing: .9,
              color: PdfColors.black,
            ),
          ),
        );

  pw.Widget _statementBody(List<InvoiceStatementLine> lines) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Column(children: [
          for (final line in lines) ...[
            if (line.dividerBefore)
              pw.Container(
                  height: .5,
                  color: PosJewelleryInvoicePdfLayout._line,
                  margin: const pw.EdgeInsets.symmetric(
                      horizontal: 9, vertical: 2)),
            _statementLine(line),
          ],
        ]),
      );

  pw.Widget _statementLine(InvoiceStatementLine line,
      {bool total = false, PdfColor color = PdfColors.black}) {
    final style = pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      color: color,
      fontSize: total
          ? 9.5
          : line.strong
              ? 9
              : 8.6,
    );
    return pw.Padding(
      padding:
          pw.EdgeInsets.symmetric(horizontal: 9, vertical: total ? 6 : 2.4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
              flex: 11,
              child: pw.Text(
                  total && !isEconomy ? line.label.toUpperCase() : line.label,
                  style: style)),
          pw.SizedBox(width: 5),
          pw.Expanded(
              flex: 9,
              child: pw.Text(line.value,
                  textAlign: pw.TextAlign.right,
                  style: total ? style.copyWith(fontSize: 11.5) : style)),
        ],
      ),
    );
  }
}
