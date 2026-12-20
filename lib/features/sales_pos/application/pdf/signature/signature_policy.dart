part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignaturePolicy on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _policyPreview(PosInvoiceModel invoice) {
    return _outlinedBox(
      'TERMS & POLICIES',
      _policyLines(invoice).take(4).map(_bulletLine).toList(growable: false),
    );
  }

  pw.Widget _policyPageFooter(PosInvoiceModel invoice, pw.Context context) {
    final shopName = _fallback(invoice.printShopName, invoice.shopName);
    final footerLines = _splitFooterLines(_footerMessage(invoice));
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            top: pw.BorderSide(
                color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    for (final line in footerLines)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: _policyText(
                          line,
                          maxWidth: PosLotusSignatureInvoicePdfLayout
                              ._footerMessageMaxWidth,
                          style: pw.TextStyle(
                            fontSize: PosLotusSignatureInvoicePdfLayout
                                ._footerMessageFontSize,
                            color: PosLotusSignatureInvoicePdfLayout._ink,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              pw.Container(
                width: 128,
                child: pw.Column(
                  children: [
                    pw.Container(height: 12),
                    pw.Container(
                        height: 0.7,
                        color: PosLotusSignatureInvoicePdfLayout._ink),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Authorized Signature',
                      style: pw.TextStyle(
                        fontSize: 10.4,
                        color: PosLotusSignatureInvoicePdfLayout._ink,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _policyText(
                shopName.isEmpty ? _invoiceTitle(invoice) : shopName,
                maxWidth: PosLotusSignatureInvoicePdfLayout
                    ._policyPageShopNameMaxWidth,
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: 10.2,
                  color: PosLotusSignatureInvoicePdfLayout._ink,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 9.8,
                  color: PosLotusSignatureInvoicePdfLayout._ink,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _policyPageContent(
    PosInvoiceModel invoice,
    List<PosInvoicePolicyEntry> entries,
  ) {
    if (entries.isEmpty) {
      final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
        invoice,
        textRenderer: textRenderer,
        borderColor: PosLotusSignatureInvoicePdfLayout._line,
        accentColor: PosLotusSignatureInvoicePdfLayout._gold,
      );
      return socialPanel == null ? const [] : [socialPanel];
    }

    final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
      invoice,
      textRenderer: textRenderer,
      borderColor: PosLotusSignatureInvoicePdfLayout._line,
      accentColor: PosLotusSignatureInvoicePdfLayout._gold,
    );

    final widgets = <pw.Widget>[
      for (var index = 0; index < entries.length; index++) ...[
        if (index > 0) pw.SizedBox(height: 12),
        ..._policyEntryWidgets(entries[index]),
      ],
    ];
    if (socialPanel != null) {
      widgets.add(pw.SizedBox(height: 14));
      widgets.add(socialPanel);
    }
    return widgets;
  }

  List<pw.Widget> _policyEntryWidgets(PosInvoicePolicyEntry entry) {
    final groups = PosInvoicePolicyCopy.bilingualGroups(entry.body);
    return [
      _policyEntryHeader(entry),
      for (final chunk in _policyBodyChunks(groups))
        _policyBodyContainer(
          chunk.groups,
          isLastChunk: chunk.isLast,
        ),
    ];
  }

  pw.Widget _policyEntryHeader(PosInvoicePolicyEntry entry) {
    return pw.Container(
      width: double.infinity,
      decoration: pw.BoxDecoration(
        color: PosLotusSignatureInvoicePdfLayout._softGold,
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.85),
        borderRadius: const pw.BorderRadius.only(
          topLeft: pw.Radius.circular(8),
          topRight: pw.Radius.circular(8),
        ),
      ),
      padding: const pw.EdgeInsets.fromLTRB(11, 8, 11, 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          _policyIconBadge(_policyIconKey(entry.section)),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Text(
              entry.title.toUpperCase(),
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                color: PosLotusSignatureInvoicePdfLayout._ink,
                fontSize: 13.8,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _policyBodyContainer(
    List<List<String>> groups, {
    required bool isLastChunk,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(12, 8, 12, 7),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.85),
        borderRadius: isLastChunk
            ? const pw.BorderRadius.only(
                bottomLeft: pw.Radius.circular(8),
                bottomRight: pw.Radius.circular(8),
              )
            : null,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: groups.map(_policyBulletGroup).toList(growable: false),
      ),
    );
  }

  pw.Widget _policyIconBadge(String iconKey) {
    final image = policyIconImages[iconKey];
    if (image != null) {
      return pw.Container(
        width: 26,
        height: 26,
        alignment: pw.Alignment.center,
        child: pw.Image(image, fit: pw.BoxFit.contain),
      );
    }

    return pw.Container(
      width: 26,
      height: 26,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.9),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.SvgImage(svg: _headerIconSvg(iconKey)),
      ),
    );
  }

  String _policyIconKey(PosInvoicePolicySection section) {
    switch (section) {
      case PosInvoicePolicySection.termsAndConditions:
        return 'policy';
      case PosInvoicePolicySection.returnPolicy:
        return 'policy_return';
      case PosInvoicePolicySection.buybackPolicy:
        return 'policy_buyback';
    }
  }

  pw.Widget _policyBulletGroup(List<String> lines) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 3.8,
            height: 3.8,
            margin: const pw.EdgeInsets.only(top: 5.8, right: 8),
            decoration: const pw.BoxDecoration(
              color: PosLotusSignatureInvoicePdfLayout._gold,
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < lines.length; index++)
                  pw.Padding(
                    padding: pw.EdgeInsets.only(top: index == 0 ? 0 : 2),
                    child: _policyText(
                      lines[index],
                      maxWidth: 456,
                      style: pw.TextStyle(
                        fontSize: PosInvoicePolicyCopy.containsDevanagari(
                          lines[index],
                        )
                            ? PosLotusSignatureInvoicePdfLayout
                                ._policyHindiFontSize
                            : PosLotusSignatureInvoicePdfLayout
                                ._policyEnglishFontSize,
                        color: PosLotusSignatureInvoicePdfLayout._ink,
                        fontWeight: pw.FontWeight.bold,
                        lineSpacing: 1.05,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<({List<List<String>> groups, bool isLast})> _policyBodyChunks(
    List<List<String>> groups,
  ) {
    const groupsPerChunk = 20;
    final chunks = <({List<List<String>> groups, bool isLast})>[];
    for (var start = 0; start < groups.length; start += groupsPerChunk) {
      final end = (start + groupsPerChunk).clamp(0, groups.length);
      chunks.add((
        groups: groups.sublist(start, end),
        isLast: end == groups.length,
      ));
    }
    return chunks;
  }
}
