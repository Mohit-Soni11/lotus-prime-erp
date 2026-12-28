part of '../pos_invoice_pdf_builder.dart';

extension _PolicyAssets on _PosInvoicePdfDocumentBuilder {
  Future<void> _warmPolicyText(
    List<PosInvoiceModel> invoices,
    PdfPageFormat pageFormat,
  ) async {
    final groups = invoices.map(_policyEntries).toList(growable: false);
    final lines = _footerTextLines(invoices)
        .followedBy(_policyPageShopNames(invoices))
        .followedBy(_shopPrintTextLines(invoices))
        .toSet();

    await textRenderer.warmPolicyLines(
      lines,
      specs: [
        if (options.format == PrintFormat.a4 &&
            InvoicePolicyStyle.forTemplate(options.templateId) ==
                InvoicePolicyStyle.signature)
          const PosInvoicePdfTextSpec(
              fontSize: 9.5, color: PdfColors.black, bold: true, maxWidth: 515),
        PosInvoicePdfTextSpec(
          fontSize: options.format == PrintFormat.a4
              ? 9
              : _thermalFontSize(options.format) - .5,
          color: PdfColors.black,
          bold: true,
          maxWidth: options.format == PrintFormat.a4 ? 519 : 149,
        ),
        PosInvoicePdfTextSpec(
          fontSize: _PosInvoicePdfDocumentBuilder._pdfPolicyBodySize,
          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
          bold: true,
          maxWidth: _fallbackPolicyBodyWidth(pageFormat),
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 12.6,
          color: PdfColors.black,
          bold: true,
          maxWidth: 456,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 12.0,
          color: PdfColors.black,
          bold: true,
          maxWidth: 456,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 8.3,
          color: PdfColors.black,
          bold: false,
          maxWidth: 470,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.8,
          color: PdfColors.black,
          bold: true,
          maxWidth: 360,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.2,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.7,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.3,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 9.8,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.2,
          color: PdfColors.black,
          bold: true,
          maxWidth: 360,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 9.8,
          color: PdfColors.black,
          bold: true,
          maxWidth: 220,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
          color: PdfColors.black,
          bold: false,
          maxWidth: 360,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 9,
          color: PdfColors.black,
          bold: true,
          maxWidth: 360,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 11.6,
          color: PdfColors.black,
          bold: true,
          maxWidth: 390,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 12.8,
          color: PdfColors.black,
          bold: true,
          maxWidth: 390,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 10.2,
          color: PdfColors.black,
          bold: true,
          maxWidth: 430,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 7.2,
          color: PdfColors.black,
          bold: true,
          maxWidth: 430,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 7.4,
          color: PdfColors.black,
          bold: false,
          maxWidth: 130,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 6.8,
          color: PdfColors.black,
          bold: false,
          maxWidth: 96,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 8,
          color: PdfColor.fromInt(0xFF111827),
          bold: false,
          maxWidth: 500,
        ),
        const PosInvoicePdfTextSpec(
          fontSize: 8.4,
          color: PdfColors.black,
          bold: false,
          maxWidth: 500,
        ),
      ],
    );
    if (options.format == PrintFormat.a4) {
      for (final entries in groups) {
        await PosLotusStandardPolicyPdfLayout.warm(textRenderer, entries,
            style: InvoicePolicyStyle.forTemplate(options.templateId));
      }
    } else {
      await textRenderer.warmPolicyLines(
        groups.expand((group) => group).expand((entry) =>
            PosInvoicePolicyCopy.lines(entry.body, keepBlankLines: false)),
        specs: [
          PosInvoicePdfTextSpec(
              fontSize: _thermalFontSize(options.format),
              color: PdfColors.black,
              bold: true,
              maxWidth: pageFormat.width - 12)
        ],
      );
    }
  }

  Iterable<String> _footerTextLines(List<PosInvoiceModel> invoices) sync* {
    for (final invoice in invoices) {
      for (final metal in scopeService.collectMetals(invoice)) {
        final config = options.metalPrintSettings[metal] ?? BillSettings();
        if (!config.printFooterMessage) continue;
        yield* PosInvoicePolicyCopy.lines(
          config.footerMessage.trim(),
          keepBlankLines: false,
        );
      }
    }
  }

  Iterable<String> _policyPageShopNames(List<PosInvoiceModel> invoices) {
    return invoices.map((invoice) {
      final printName = invoice.printShopName.trim();
      return printName.isEmpty ? invoice.shopName.trim() : printName;
    }).where((name) => name.isNotEmpty);
  }

  Iterable<String> _shopPrintTextLines(List<PosInvoiceModel> invoices) sync* {
    for (final invoice in invoices) {
      yield* PosInvoiceShopPrintBlocks.printableTextLines(invoice);
    }
  }

  double _fallbackPolicyBodyWidth(PdfPageFormat pageFormat) {
    return pageFormat.width - 56;
  }

  PdfPageFormat _pageFormatFor(PrintFormat format) {
    switch (format) {
      case PrintFormat.a4:
        return PdfPageFormat.a4;
      case PrintFormat.thermal3inch:
        return const PdfPageFormat(
          80 * PdfPageFormat.mm,
          250 * PdfPageFormat.mm,
          marginAll: 4 * PdfPageFormat.mm,
        );
      case PrintFormat.thermal2inch:
        return const PdfPageFormat(
          57 * PdfPageFormat.mm,
          250 * PdfPageFormat.mm,
          marginAll: 3 * PdfPageFormat.mm,
        );
    }
  }
}
