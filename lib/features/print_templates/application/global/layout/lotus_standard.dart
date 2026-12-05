part of '../lotus_print_template_renderer_registry.dart';

List<pw.Widget> _buildLotusStandard(
  LotusPrintTemplateRenderContext context, {
  required bool isDuplicateCopy,
}) {
  final document = context.document;
  final profile = document.profile;
  return [
    if (isDuplicateCopy) _duplicateStamp(profile),
    _lotusStandardHeader(document),
    if (_hasPanelDetails(document.primaryPanel) ||
        _hasPanelDetails(document.secondaryPanel)) ...[
      pw.SizedBox(height: profile.sectionGap),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (_hasPanelDetails(document.primaryPanel))
            pw.Expanded(child: _panel(document.primaryPanel, profile)),
          if (_hasPanelDetails(document.primaryPanel) &&
              _hasPanelDetails(document.secondaryPanel))
            pw.SizedBox(width: 8),
          if (_hasPanelDetails(document.secondaryPanel))
            pw.Expanded(child: _panel(document.secondaryPanel, profile)),
        ],
      ),
    ],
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
        document.itemTable.title,
        style: pw.TextStyle(
          fontSize: 9.2,
          fontWeight: pw.FontWeight.bold,
          color: profile.bodyTextColor,
        ),
      ),
    ),
    pw.SizedBox(height: 4),
    _itemTable(document.itemTable, profile),
    for (final panel in document.settlementPanels.where(_hasPanelDetails)) ...[
      pw.SizedBox(height: profile.sectionGap),
      _panel(panel, profile),
    ],
    ..._policySections(context),
    _footer(context),
  ];
}

pw.Widget _lotusStandardHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  final logo = _loadLogoImage(document.shopProfile.logoPath);
  final name = _shopName(document);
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
              width: 55,
              height: 55,
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(width: 10),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (name.isNotEmpty)
                  LotusStandardHeaderPrimitives.shopName(name),
                if (document.shopProfile.primaryAddress.isNotEmpty)
                  LotusStandardHeaderPrimitives.infoLine(
                    'location',
                    document.shopProfile.primaryAddress,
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
                if (gstin.isNotEmpty)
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
                      fontSize: 9.1,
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
      pw.SizedBox(height: 8),
      pw.Container(height: 0.8, color: PdfColors.black),
    ],
  );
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
