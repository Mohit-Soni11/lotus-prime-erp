part of '../pos_invoice_pdf_builder.dart';

extension _PageLayout on _PosInvoicePdfDocumentBuilder {
  void _addInvoicePage(pw.Document doc, PosInvoiceModel invoice,
      PrintFormat format, PdfPageFormat pageFormat,
      {required int copyIndex}) {
    final includeDuplicateStamp = _includeDuplicateStamp(copyIndex);
    if (format == PrintFormat.a4) {
      _addA4InvoicePage(
        doc,
        invoice,
        pageFormat,
        includeDuplicateStamp: includeDuplicateStamp,
      );
      _addA4PolicyPages(
        doc,
        invoice,
        pageFormat,
        includeDuplicateStamp: includeDuplicateStamp,
      );
      return;
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(6),
          buildBackground: _hasPageWatermark(includeDuplicateStamp)
              ? (_) => pw.Center(
                    child: options.watermarkText.trim().isNotEmpty
                        ? _statusWatermark(fontSize: 25)
                        : _duplicateWatermark(fontSize: 25),
                  )
              : null,
        ),
        build: (_) => [_buildThermalLayout(invoice, format)],
      ),
    );
    _addThermalPolicyPage(doc, invoice, pageFormat, includeDuplicateStamp);
  }

  void _addA4InvoicePage(
      pw.Document doc, PosInvoiceModel invoice, PdfPageFormat pageFormat,
      {required bool includeDuplicateStamp}) {
    final sections = PosInvoiceTemplateRendererRegistry.tryBuildA4Sections(
      templateId: options.templateId,
      invoice: invoice,
      context: PosInvoiceTemplateRenderContext(
        scopeService: scopeService,
        metalPrintSettings: options.metalPrintSettings,
        includePolicyBlock: false,
        suppressPaymentSettlement: options.suppressPaymentSettlement,
        textRenderer: textRenderer,
      ),
    );
    if (sections != null) {
      final signature = PrintTemplateRegistry.byId(options.templateId).id ==
          PrintTemplateRegistry.lotusSignature.id;
      final watermark = _hasPageWatermark(includeDuplicateStamp);
      final firstPage = doc.document.pdfPageList.pages.length + 1;
      doc.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            pageFormat: pageFormat,
            margin: signature
                ? SignatureStyle.pageMargin
                : const pw.EdgeInsets.all(24),
            buildForeground: signature ? (_) => SignatureStyle.frame() : null,
            buildBackground: watermark
                ? (_) => pw.FullPage(
                      ignoreMargins: true,
                      child: pw.Container(
                        margin: const pw.EdgeInsets.all(24),
                        child: pw.Center(
                            child: options.watermarkText.trim().isNotEmpty
                                ? _statusWatermark(fontSize: 64)
                                : _duplicateWatermark(fontSize: 60)),
                      ),
                    )
                : null,
          ),
          header: signature
              ? (context) => context.pageNumber == firstPage
                  ? pw.SizedBox()
                  : SignatureStyle.continuation(invoice.printShopName,
                      invoice.invoiceNumber, context.pageNumber - firstPage + 1)
              : null,
          build: (_) => sections,
        ),
      );
      return;
    }
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          final layout = _buildA4Layout(
            invoice,
            includePolicyBlock: false,
          );
          if (_hasPageWatermark(includeDuplicateStamp)) {
            return pw.Stack(
              alignment: pw.Alignment.center,
              children: [
                if (options.watermarkText.trim().isNotEmpty)
                  _statusWatermark(fontSize: 64),
                if (includeDuplicateStamp) _duplicateWatermark(fontSize: 60),
                layout,
              ],
            );
          }
          return layout;
        },
      ),
    );
  }

  void _addA4PolicyPages(
      pw.Document doc, PosInvoiceModel invoice, PdfPageFormat pageFormat,
      {required bool includeDuplicateStamp}) {
    final templateHandled =
        PosInvoiceTemplateRendererRegistry.tryAddA4PolicyPages(
      templateId: options.templateId,
      doc: doc,
      invoice: invoice,
      pageFormat: pageFormat,
      context: PosInvoiceTemplateRenderContext(
        scopeService: scopeService,
        metalPrintSettings: options.metalPrintSettings,
        textRenderer: textRenderer,
      ),
      includeDuplicateStamp: includeDuplicateStamp,
      buildBackground: _hasPageWatermark(includeDuplicateStamp)
          ? (_) => pw.Center(
                child: options.watermarkText.trim().isNotEmpty
                    ? _statusWatermark(fontSize: 64)
                    : _duplicateWatermark(fontSize: 60),
              )
          : null,
    );
    if (templateHandled) return;

    final entries = _policyEntries(invoice);
    if (entries.isEmpty &&
        !PosInvoiceShopPrintBlocks.hasPrintableSocialSection(invoice)) {
      return;
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(28),
          buildBackground: _hasPageWatermark(includeDuplicateStamp)
              ? (_) => pw.Center(
                    child: options.watermarkText.trim().isNotEmpty
                        ? _statusWatermark(fontSize: 64)
                        : _duplicateWatermark(fontSize: 60),
                  )
              : null,
        ),
        header: (_) => _policyPageHeader(invoice),
        footer: (context) => _policyPageFooter(invoice, context),
        build: (_) => _policyPageContent(
          invoice,
          entries,
          bodyWidth: _fallbackPolicyBodyWidth(pageFormat),
        ),
      ),
    );
  }

  bool _hasPageWatermark(bool includeDuplicateStamp) {
    return includeDuplicateStamp || options.watermarkText.trim().isNotEmpty;
  }

  pw.Widget _statusWatermark({required double fontSize}) {
    return pw.Opacity(
      opacity: 0.10,
      child: pw.Transform.rotate(
        angle: -0.45,
        child: pw.Text(
          options.watermarkText.trim().toUpperCase(),
          style: pw.TextStyle(
            color: options.watermarkColor,
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
    );
  }

  bool _includeDuplicateStamp(int copyIndex) {
    return options.includeDuplicateStamp && copyIndex > 0;
  }

  pw.Widget _duplicateWatermark({required double fontSize}) {
    return pw.Transform.rotate(
      angle: 0.785,
      child: pw.Text(
        'DUPLICATE',
        style: pw.TextStyle(
          color: PdfColors.grey300,
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _buildA4Layout(
    PosInvoiceModel invoice, {
    bool includePolicyBlock = true,
  }) {
    final templateLayout = PosInvoiceTemplateRendererRegistry.tryBuildA4(
      templateId: options.templateId,
      invoice: invoice,
      context: PosInvoiceTemplateRenderContext(
        scopeService: scopeService,
        metalPrintSettings: options.metalPrintSettings,
        includePolicyBlock: includePolicyBlock,
        suppressPaymentSettlement: options.suppressPaymentSettlement,
        textRenderer: textRenderer,
      ),
    );
    if (templateLayout != null) {
      return templateLayout;
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _pdfA4Header(invoice),
        pw.SizedBox(height: 16),
        _pdfCustomerBlock(invoice),
        pw.SizedBox(height: 14),
        _pdfItemsTable(invoice),
        pw.SizedBox(height: 14),
        _pdfTotalsBlock(invoice),
        if (!options.suppressPaymentSettlement) ...[
          pw.SizedBox(height: 14),
          _pdfPaymentBlock(invoice),
        ],
        if (includePolicyBlock) ...[
          _pdfPolicyBlock(invoice),
          ..._pdfShopPrintSocialSection(invoice),
        ],
        pw.SizedBox(height: 9),
        LotusStandardInvoiceFooter.forInvoice(
            invoice, scopeService.collectMetals(invoice).map(_getMetalConfig),
            textRenderer: textRenderer),
      ],
    );
  }

  List<pw.Widget> _pdfShopPrintSocialSection(PosInvoiceModel invoice) {
    final section = PosInvoiceShopPrintBlocks.socialSection(
      invoice,
      textRenderer: textRenderer,
      borderColor: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
      accentColor: _PosInvoicePdfDocumentBuilder._pdfBorderColor,
    );
    if (section == null) return const [];
    return [section, pw.SizedBox(height: 8)];
  }
}
