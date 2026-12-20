part of '../pos_invoice_pdf_builder.dart';

extension _PolicyPages on _PosInvoicePdfDocumentBuilder {
  List<PosInvoicePolicyEntry> _policyEntries(PosInvoiceModel invoice) {
    return PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: options.metalPrintSettings,
    );
  }

  pw.Widget _policyPageHeader(PosInvoiceModel invoice) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 9),
      padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: pw.BoxDecoration(
        color: _PosInvoicePdfDocumentBuilder._pdfHeaderFillColor,
        border: pw.Border.all(
            color: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
            width: 0.6),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'TERMS & POLICIES',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                invoice.printShopName.trim().isEmpty
                    ? _invoiceTitle(invoice)
                    : '${invoice.printShopName} | ${_invoiceTitle(invoice)}',
                style: const pw.TextStyle(
                  fontSize: 8.8,
                  color: _PosInvoicePdfDocumentBuilder._pdfMutedTextColor,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Invoice No.',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: _PosInvoicePdfDocumentBuilder._pdfMutedTextColor,
                ),
              ),
              pw.Text(
                invoice.invoiceNumber,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _policyPageFooter(PosInvoiceModel invoice, pw.Context context) {
    final footerLines = _footerTextLinesForInvoice(invoice);
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 7),
      padding: const pw.EdgeInsets.only(top: 5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            top: pw.BorderSide(
                color: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final line in footerLines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 2),
                    child: textRenderer.text(
                      line,
                      maxWidth: 360,
                      style: pw.TextStyle(
                        fontSize: 10.2,
                        color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: 20),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(
              fontSize: 9.8,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _policyPageContent(
    PosInvoiceModel invoice,
    List<PosInvoicePolicyEntry> entries, {
    required double bodyWidth,
  }) {
    final widgets = <pw.Widget>[];

    if (entries.isEmpty) {
      final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
        invoice,
        textRenderer: textRenderer,
        borderColor: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
        accentColor: _PosInvoicePdfDocumentBuilder._pdfBorderColor,
      );
      if (socialPanel != null) {
        widgets.add(socialPanel);
      }
      return widgets;
    }

    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      if (index > 0) {
        widgets.add(pw.SizedBox(height: 12));
      }
      widgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: PdfColors.black, width: 0.55),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Text(
            entry.title.toUpperCase(),
            style: pw.TextStyle(
              fontSize: _PosInvoicePdfDocumentBuilder._pdfPolicyTitleSize,
              fontWeight: pw.FontWeight.bold,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
            ),
          ),
        ),
      );
      widgets.add(pw.SizedBox(height: 4));
      widgets.addAll(_policyBodyLines(entry.body, bodyWidth: bodyWidth));
    }

    final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
      invoice,
      textRenderer: textRenderer,
      borderColor: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
      accentColor: _PosInvoicePdfDocumentBuilder._pdfBorderColor,
    );
    if (socialPanel != null) {
      widgets.add(pw.SizedBox(height: 14));
      widgets.add(socialPanel);
    }

    return widgets;
  }

  List<pw.Widget> _policyBodyLines(
    String body, {
    required double bodyWidth,
  }) {
    final rawLines = PosInvoicePolicyCopy.lines(body);
    final widgets = <pw.Widget>[];

    for (final rawLine in rawLines) {
      final line = rawLine.trimRight();
      if (line.trim().isEmpty) {
        widgets.add(pw.SizedBox(height: 5));
        continue;
      }
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: textRenderer.text(
            line,
            maxWidth: bodyWidth,
            style: pw.TextStyle(
              fontSize: _PosInvoicePdfDocumentBuilder._pdfPolicyBodySize,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              fontWeight: pw.FontWeight.bold,
              lineSpacing: 1.05,
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  pw.Widget _pdfPolicyBlock(PosInvoiceModel invoice) {
    final entries = <pw.Widget>[];

    for (final entry in _policyEntries(invoice)) {
      _addPolicyEntry(
        entries,
        title: entry.title.toUpperCase(),
        body: entry.body,
      );
    }

    if (entries.isEmpty) return pw.SizedBox.shrink();

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: _PosInvoicePdfDocumentBuilder._pdfBorderColor, width: 0.6),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: entries,
      ),
    );
  }

  void _addPolicyEntry(
    List<pw.Widget> entries, {
    required String title,
    required String body,
  }) {
    if (!_hasPrintableCopy(body)) return;

    if (entries.isNotEmpty) {
      entries.add(pw.SizedBox(height: 7));
    }
    entries.add(
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: _PosInvoicePdfDocumentBuilder._pdfPolicyTitleSize,
          fontWeight: pw.FontWeight.bold,
          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
        ),
      ),
    );
    entries.add(pw.SizedBox(height: 2));
    entries.addAll(_policyBodyLines(body, bodyWidth: 500));
  }

  pw.Widget _pdfFooter(PosInvoiceModel invoice) {
    final footerLines = _footerTextLinesForInvoice(invoice);

    return pw.Column(
      children: [
        pw.Divider(color: _PosInvoicePdfDocumentBuilder._pdfBorderColor),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final line in footerLines)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: textRenderer.text(
                        line,
                        maxWidth: 360,
                        style: const pw.TextStyle(
                          fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            pw.Text(
              invoice.printShopName.trim().isEmpty
                  ? 'E&OE'
                  : '${invoice.printShopName}  E&OE',
              style: const pw.TextStyle(
                fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<String> _footerTextLinesForInvoice(PosInvoiceModel invoice) {
    return _footerMessages(invoice)
        .expand(
          (message) => PosInvoicePolicyCopy.lines(
            message,
            keepBlankLines: false,
          ),
        )
        .toList(growable: false);
  }

  List<String> _footerMessages(PosInvoiceModel invoice) {
    return scopeService
        .collectMetals(invoice)
        .map((metal) {
          final config = _getMetalConfig(metal);
          return config.printFooterMessage ? config.footerMessage.trim() : '';
        })
        .where((message) => message.isNotEmpty)
        .where(_hasPrintableCopy)
        .toSet()
        .toList(growable: false);
  }

  bool _hasPrintableCopy(String value) {
    final text = value.trim();
    return text.isNotEmpty && text != '0' && text != '-';
  }
}
