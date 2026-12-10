part of '../lotus_print_template_renderer_registry.dart';

List<pw.Widget> _buildLotusStandard(
  LotusPrintTemplateRenderContext context, {
  required bool isDuplicateCopy,
}) {
  final document = context.document;
  final profile = document.profile;
  if (document.interestReceiptLayout) {
    return _buildLotusStandardInterestReceipt(document,
        isDuplicateCopy: isDuplicateCopy);
  }
  if (document.releaseReceiptLayout) {
    return _buildLotusStandardReleaseReceipt(document,
        isDuplicateCopy: isDuplicateCopy);
  }
  final girviPrint = document.title.toUpperCase().contains('GIRVI') ||
      !document.showShopHeader;
  return [
    if (isDuplicateCopy) _duplicateStamp(profile),
    _lotusStandardHeader(document),
    if (_hasPanelDetails(document.primaryPanel) ||
        _hasPanelDetails(document.secondaryPanel)) ...[
      pw.SizedBox(height: profile.isStandard ? 10 : profile.sectionGap),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (_hasPanelDetails(document.primaryPanel))
            pw.Expanded(
                child: _standardDetailPanel(document.primaryPanel,
                    girviPrint: girviPrint)),
          if (_hasPanelDetails(document.primaryPanel) &&
              _hasPanelDetails(document.secondaryPanel))
            pw.SizedBox(width: 18),
          if (_hasPanelDetails(document.secondaryPanel))
            pw.Expanded(
                child: _standardDetailPanel(document.secondaryPanel,
                    girviPrint: girviPrint)),
        ],
      ),
      pw.SizedBox(height: 11),
      pw.Container(height: 0.65, color: PdfColors.black),
    ],
    for (final table in document.preItemTables)
      ..._lotusStandardTableWidgets(table, profile, girviPrint: girviPrint),
    ..._lotusStandardTableWidgets(document.itemTable, profile,
        girviPrint: girviPrint),
    if (document.settlementPanels.where(_hasPanelDetails).length == 2) ...[
      pw.SizedBox(height: profile.sectionGap),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(child: _panel(document.settlementPanels[0], profile)),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _panel(document.settlementPanels[1], profile)),
        ],
      ),
    ] else
      for (final panel
          in document.settlementPanels.where(_hasPanelDetails)) ...[
        pw.SizedBox(height: profile.sectionGap),
        _panel(panel, profile),
      ],
    if (document.amountInWords.trim().isNotEmpty) ...[
      pw.SizedBox(height: 9),
      _standardAmountWords(document),
    ],
    if (document.customerDeclaration.trim().isNotEmpty) ...[
      pw.SizedBox(height: 8),
      _standardCustomerDeclaration(
        document.customerDeclarationTitle,
        document.customerDeclaration,
        context.textRenderer,
      ),
    ],
    if (document.renderPolicySectionsAsPages && document.showFooter)
      pw.SizedBox(height: 14),
    if (document.renderPolicySectionsAsPages && document.showFooter)
      _footer(context),
    ..._policySections(context),
    if (!document.renderPolicySectionsAsPages && document.showFooter)
      _footer(context),
  ];
}

List<pw.Widget> _lotusStandardTableWidgets(
  LotusPrintableTable table,
  PrintTemplatePdfProfile profile, {
  required bool girviPrint,
}) =>
    [
      pw.SizedBox(height: profile.sectionGap),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.only(bottom: 4),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: profile.borderColor, width: 0.7),
          ),
        ),
        child: pw.Text(
          table.title,
          style: pw.TextStyle(
            fontSize: girviPrint ? 10 : 9.2,
            fontWeight: pw.FontWeight.bold,
            color: profile.bodyTextColor,
          ),
        ),
      ),
      pw.SizedBox(height: 4),
      _itemTable(table, profile, girviPrint: girviPrint),
    ];

pw.Widget _standardAmountWords(LotusPrintableDocument document) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600, width: 0.7),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            document.amountInWordsLabel,
            style: pw.TextStyle(
              fontSize: 8.7,
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            document.amountInWords,
            style: pw.TextStyle(
              fontSize: 9.1,
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );

pw.Widget _standardCustomerDeclaration(
  String title,
  String declaration,
  LotusPdfTextRenderer textRenderer,
) =>
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600, width: 0.7),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.7,
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          for (final line in declaration
              .split('\n')
              .where((line) => line.trim().isNotEmpty)) ...[
            if (line == 'ग्राहक की स्वीकृति') pw.SizedBox(height: 4),
            LotusPdfTextRenderer.containsDevanagari(line)
                ? textRenderer.text(
                    line,
                    maxWidth: 500,
                    style: pw.TextStyle(
                      fontSize: line == 'ग्राहक की स्वीकृति' ? 8.7 : 9.1,
                      color: PdfColors.black,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  )
                : pw.Text(
                    line,
                    style: pw.TextStyle(
                      fontSize: 9.1,
                      color: PdfColors.black,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
          ],
        ],
      ),
    );

pw.Widget _standardDetailPanel(LotusPrintablePanel panel,
    {bool girviPrint = false}) {
  final details = panel.details
      .where((detail) => detail.value.trim().isNotEmpty)
      .toList(growable: false);
  final isInvoiceDetails =
      panel.title.trim().toUpperCase() == 'INVOICE DETAILS';
  final isIdentityDetails = <String>{'CUSTOMER DETAILS', 'SELLER DETAILS'}
      .contains(panel.title.trim().toUpperCase());
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Padding(
        padding: pw.EdgeInsets.only(left: isInvoiceDetails ? 34 : 0),
        child: pw.Text(
          panel.title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: girviPrint ? 10 : 9.2,
            color: PdfColors.black,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.SizedBox(height: 4),
      if (panel.prominentFirstDetailValue && details.isNotEmpty) ...[
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 12, top: 3),
          child: pw.Text(
            details.first.value,
            style: pw.TextStyle(
              fontSize: 11,
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        for (final detail in details.skip(1))
          LotusStandardHeaderPrimitives.infoLine(
            detail.iconKey,
            detail.value,
            maxLines: detail.multiline ? 3 : 1,
          ),
      ] else
        for (final detail in details)
          pw.Padding(
            padding: pw.EdgeInsets.only(
              left: isInvoiceDetails ? 34 : 0,
              top: 3,
              bottom: 1,
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (isIdentityDetails) ...[
                  pw.SizedBox(
                    width: 86,
                    child: pw.Text(
                      detail.label,
                      style: pw.TextStyle(
                        fontSize: girviPrint ? 9.8 : 9.1,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: pw.Text(
                      detail.value,
                      maxLines: detail.multiline ? 2 : 1,
                      textAlign: pw.TextAlign.left,
                      style: pw.TextStyle(
                        fontSize: girviPrint ? 9.8 : 9.1,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ] else ...[
                  pw.Expanded(
                    child: pw.Text(
                      detail.label,
                      style: pw.TextStyle(
                        fontSize: girviPrint ? 9.8 : 9.1,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: pw.Text(
                      detail.value,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: girviPrint ? 9.8 : 9.1,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
    ],
  );
}

pw.Widget _lotusStandardHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  if (!document.showShopHeader) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          document.title,
          style: pw.TextStyle(
            fontSize: profile.documentTitleFontSize,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
        if (document.subtitle.trim().isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Text(
            document.subtitle.trim(),
            style: pw.TextStyle(
              fontSize: 9.8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black,
            ),
          ),
        ],
        pw.SizedBox(height: 9),
        pw.Container(height: 0.8, color: PdfColors.black),
      ],
    );
  }
  final girviPrint = document.title.toUpperCase().contains('GIRVI');
  final isBookingDocument = document.title.toUpperCase().contains('BOOKING');
  final isBookingOrPurchaseDocument =
      isBookingDocument || document.title.toUpperCase().contains('PURCHASE');
  final logo = _loadLogoImage(document.shopProfile.logoPath);
  final name = _shopName(document);
  final shopAddress = _shopHeaderAddress(
    document.shopProfile.primaryAddress,
    omitIndia: isBookingOrPurchaseDocument,
  );
  final phones = LotusStandardHeaderPrimitives.phoneNumbers(
    document.shopProfile.valueOf('owner_mobile'),
    document.shopProfile.valueOf('help_desk_number'),
  );
  final email = document.shopProfile.valueOf('business_email').trim();
  final gstin = document.shopProfile.gstin.trim();
  final bis = document.shopProfile.valueOf('bis_license').trim();
  return pw.Column(
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (logo != null) ...[
            pw.Container(
              width: 58,
              height: 58,
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(width: 10),
          ],
          pw.Expanded(
            child: pw.Transform.translate(
              offset: PdfPoint(0, isBookingOrPurchaseDocument ? 6 : 0),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (name.isNotEmpty)
                    LotusStandardHeaderPrimitives.shopName(name),
                  if (shopAddress.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'location',
                      shopAddress,
                    ),
                  if (phones.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'phone',
                      phones,
                      maxLines: 1,
                    ),
                  if (email.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'mail',
                      email,
                      maxLines: 1,
                    ),
                  if (document.showShopGstin && gstin.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine(
                      'gst',
                      'GSTIN: $gstin',
                      maxLines: 1,
                    ),
                  if (bis.isNotEmpty)
                    LotusStandardHeaderPrimitives.infoLine('bis', 'BIS: $bis'),
                ],
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                document.title,
                style: pw.TextStyle(
                  fontSize: profile.documentTitleFontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
              if (document.subtitle.trim().isNotEmpty)
                pw.Text(document.subtitle.trim(),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: girviPrint ? 9.8 : 9.1,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    )),
              if (document.showHeaderBadge && document.badgeLabel.isNotEmpty)
                pw.Text(document.badgeLabel,
                    style: pw.TextStyle(
                      fontSize: 9.1,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    )),
              if (document.showHeaderDocumentMeta) ...[
                if (document.documentNumber.trim().isNotEmpty)
                  _lotusStandardMeta(
                      document.documentNumberLabel, document.documentNumber),
                if (document.documentDate.trim().isNotEmpty)
                  _lotusStandardMeta(
                      document.documentDateLabel, document.documentDate),
              ],
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 9),
      pw.Container(height: 0.8, color: PdfColors.black),
    ],
  );
}

String _shopHeaderAddress(String value, {required bool omitIndia}) {
  final address = value.trim();
  if (!omitIndia) return address;
  return address
      .replaceFirst(RegExp(r'(?:,\s*|\s+)India\s*$', caseSensitive: false), '')
      .trim();
}

pw.Widget _lotusStandardMeta(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3),
      child: pw.Text(
        '${label.trim().isEmpty ? 'Reference' : label.trim()}: $value',
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(
          fontSize: 9.1,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );
