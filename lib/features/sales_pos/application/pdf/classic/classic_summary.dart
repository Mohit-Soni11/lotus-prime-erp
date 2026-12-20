part of '../pos_lotus_classic_invoice_pdf_layout.dart';

extension _ClassicSummary on PosLotusClassicInvoicePdfLayout {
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
        border: pw.Border.all(color: PosLotusClassicInvoicePdfLayout._line),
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
                color: PosLotusClassicInvoicePdfLayout._gold,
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
      color: PosLotusClassicInvoicePdfLayout._ink,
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

  pw.Widget _footer(PosInvoiceModel invoice) {
    final footerMessages = scopeService
        .collectMetals(invoice)
        .map((metal) {
          final config = _getMetalConfig(metal);
          return config.printFooterMessage ? config.footerMessage.trim() : '';
        })
        .where(_hasPrintableCopy)
        .toSet()
        .toList();

    return pw.Column(
      children: [
        pw.Divider(color: PosLotusClassicInvoicePdfLayout._line, height: 1),
        pw.SizedBox(height: 6),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Text(
                footerMessages.join(' | '),
                maxLines: 2,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink,
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(width: 24),
            pw.Container(
              width: 150,
              padding: const pw.EdgeInsets.only(top: 20),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    top: pw.BorderSide(
                        color: PosLotusClassicInvoicePdfLayout._navy,
                        width: 0.7)),
              ),
              child: pw.Text(
                'Authorized Signature',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink,
                  fontSize: 9.6,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: PdfColors.white,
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
          color: PosLotusClassicInvoicePdfLayout._ink,
          fontSize: 8.1,
          fontWeight: pw.FontWeight.bold,
          lineSpacing: 1.1,
        ),
      ),
    );
  }

  pw.Widget _eyebrow(String text,
      {PdfColor color = PosLotusClassicInvoicePdfLayout._gold}) {
    return pw.Text(
      text,
      style: pw.TextStyle(
        color: color,
        fontSize: 7.2,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.42,
      ),
    );
  }

  pw.Widget _metaPair({
    required String label,
    required String value,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            color: PosLotusClassicInvoicePdfLayout._ink,
            fontSize: 6.5,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: PosLotusClassicInvoicePdfLayout._ink,
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _totalLine(
    String label,
    double amount, {
    bool isBold = false,
    bool isDeduction = false,
    bool isGrand = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._ink,
              fontSize: isGrand ? 11.5 : 8.8,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            '${isDeduction ? '- ' : ''}${_amount(amount.abs())}',
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._ink,
              fontSize: isGrand ? 12.5 : 8.8,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _paymentChip(String label, double amount) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.55),
      ),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: const pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink, fontSize: 8.4),
            ),
            pw.TextSpan(
              text: _amount(amount),
              style: pw.TextStyle(
                color: PosLotusClassicInvoicePdfLayout._ink,
                fontSize: 8.4,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _statusBadge(PosInvoiceModel invoice) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(
        color: _statusFill(invoice),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Text(
        _paymentStatusLabel(invoice),
        style: pw.TextStyle(
          color: _statusColor(invoice),
          fontSize: 8.4,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _changeSettlement(PosInvoiceModel invoice) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._goldLight,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(
            color: PosLotusClassicInvoicePdfLayout._gold, width: 0.55),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'EXCESS PAYMENT SETTLEMENT',
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._ink,
              fontSize: 7.8,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 3),
          _miniRow('Excess Amount', _amount(invoice.changeSettlementAmount)),
          _miniRow(
            'Settlement',
            _changeSettlementLabel(invoice.changeSettlementMethod),
          ),
          if (invoice.changeSettlementPaymentMode != null)
            _miniRow(
              'Received Through',
              _paymentModeLabel(invoice.changeSettlementPaymentMode),
            ),
        ],
      ),
    );
  }

  pw.Widget _paymentSummary(PosInvoiceModel invoice) {
    final hasDue = invoice.balanceDue > posInvoiceMoneyEpsilon;
    if (hasDue) {
      return pw.Column(
        children: [
          _miniRow('Total Received', _amount(invoice.totalPaid)),
          _miniRow(
            'Balance Outstanding',
            _amount(invoice.balanceDue),
            valueColor: PosLotusClassicInvoicePdfLayout._danger,
          ),
          if (invoice.promiseDate != null)
            _miniRow(
              'Due Date',
              PosLotusClassicInvoicePdfLayout._dateFormat
                  .format(invoice.promiseDate!),
              valueColor: PosLotusClassicInvoicePdfLayout._danger,
            ),
        ],
      );
    }
    if (_isScopedSectionExcess(invoice)) {
      return _miniRow(
          'Adjusted in Final Bill', _amount(invoice.netPayable.abs()));
    }
    if (invoice.netPayable < -posInvoiceMoneyEpsilon) {
      return _miniRow('Refund Payable', _amount(invoice.netPayable.abs()));
    }
    return _miniRow(
      'Payment Status',
      'PAID',
      valueColor: PosLotusClassicInvoicePdfLayout._success,
    );
  }

  pw.Widget _miniRow(
    String label,
    String value, {
    PdfColor? labelColor,
    PdfColor? valueColor,
    bool strong = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 2.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: labelColor ?? PosLotusClassicInvoicePdfLayout._ink,
              fontSize: 8,
              fontWeight: strong ? pw.FontWeight.bold : null,
            ),
          ),
          pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              color: valueColor ?? PosLotusClassicInvoicePdfLayout._ink,
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
