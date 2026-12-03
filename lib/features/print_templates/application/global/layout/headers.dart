part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _standardHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  final shopName = _shopName(document);
  final hasDocumentHeader = _hasDocumentHeader(document);
  return pw.Container(
    width: double.infinity,
    padding: pw.EdgeInsets.all(profile.headerPadding),
    decoration: pw.BoxDecoration(
      color: profile.headerColor,
      border: pw.Border.all(
        color: profile.headerBorderColor,
        width: profile.headerBorderWidth,
      ),
      borderRadius: pw.BorderRadius.all(pw.Radius.circular(profile.radius)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (shopName.isNotEmpty)
                _headerShopNameText(
                  shopName,
                  fontSize: profile.titleFontSize,
                  color: profile.headerPrimaryTextColor,
                ),
              for (final line in document.shopProfile.headerLines.take(6))
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 2),
                  child: pw.Text(
                    line,
                    style: pw.TextStyle(
                      fontSize: 8.8,
                      color: profile.headerSecondaryTextColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasDocumentHeader) ...[
          pw.SizedBox(width: 16),
          _standardHeaderDocumentBlock(document, profile),
        ],
      ],
    ),
  );
}

pw.Widget _signatureHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  final shopName = _shopName(document);
  final hasDocumentHeader = _hasDocumentHeader(document);
  return pw.Container(
    padding: const pw.EdgeInsets.only(bottom: 12),
    decoration: pw.BoxDecoration(
      border: pw.Border(
        bottom: pw.BorderSide(color: profile.accentColor, width: 1),
      ),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 124,
          padding: const pw.EdgeInsets.only(right: 14),
          child: _brandMark(document),
        ),
        pw.Container(width: 1, height: 124, color: profile.borderColor),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (shopName.isNotEmpty) ...[
                      _headerShopNameText(
                        shopName,
                        fontSize: 24,
                        color: profile.bodyTextColor,
                        letterSpacing: 0.8,
                      ),
                      pw.SizedBox(height: 8),
                    ],
                    if (document.shopProfile.primaryAddress.isNotEmpty)
                      _headerLine(
                        'location',
                        _compact(document.shopProfile.primaryAddress),
                        profile,
                      ),
                    if (_shopPhoneLine(document).isNotEmpty)
                      _headerLine('phone', _shopPhoneLine(document), profile),
                    if (document.shopProfile
                        .valueOf('business_email')
                        .isNotEmpty)
                      _headerLine(
                        'mail',
                        document.shopProfile.valueOf('business_email'),
                        profile,
                      ),
                    if (document.shopProfile.gstin.isNotEmpty)
                      _headerLine('gst', 'GSTIN: ${document.shopProfile.gstin}',
                          profile),
                  ],
                ),
              ),
              if (hasDocumentHeader) ...[
                pw.SizedBox(width: 14),
                _signatureHeaderDocumentBlock(document, profile),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

bool _hasDocumentHeader(LotusPrintableDocument document) {
  return document.title.trim().isNotEmpty ||
      document.subtitle.trim().isNotEmpty ||
      (document.showHeaderBadge && document.badgeLabel.trim().isNotEmpty) ||
      document.showHeaderDocumentMeta;
}

pw.Widget _standardHeaderDocumentBlock(
  LotusPrintableDocument document,
  PrintTemplatePdfProfile profile,
) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      if (document.title.trim().isNotEmpty)
        pw.Text(
          document.title,
          textAlign: pw.TextAlign.right,
          style: pw.TextStyle(
            color: profile.headerPrimaryTextColor,
            fontSize: profile.documentTitleFontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      if (document.subtitle.trim().isNotEmpty) ...[
        pw.SizedBox(height: 4),
        pw.Text(
          document.subtitle,
          style: pw.TextStyle(
            color: profile.headerSecondaryTextColor,
            fontSize: profile.bodyFontSize,
          ),
        ),
      ],
      if (document.showHeaderDocumentMeta) ...[
        pw.SizedBox(height: 8),
        if (document.documentNumberLabel.trim().isNotEmpty ||
            document.documentNumber.trim().isNotEmpty)
          _metaText(
            document.documentNumberLabel,
            document.documentNumber,
            profile,
          ),
        if (document.documentDateLabel.trim().isNotEmpty ||
            document.documentDate.trim().isNotEmpty)
          _metaText(
            document.documentDateLabel,
            document.documentDate,
            profile,
          ),
      ],
    ],
  );
}

pw.Widget _signatureHeaderDocumentBlock(
  LotusPrintableDocument document,
  PrintTemplatePdfProfile profile,
) {
  return pw.Container(
    width: 132,
    padding: const pw.EdgeInsets.only(top: 3),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        if (document.title.trim().isNotEmpty) ...[
          pw.Text(
            document.title,
            textAlign: pw.TextAlign.right,
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: 16.5,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.4,
              color: profile.bodyTextColor,
            ),
          ),
          pw.Container(
            width: 58,
            height: 1,
            margin: const pw.EdgeInsets.only(top: 6, bottom: 4),
            color: profile.accentColor,
          ),
        ],
        if (document.showHeaderBadge && document.badgeLabel.trim().isNotEmpty)
          pw.Text(
            document.badgeLabel,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: 10.8,
              fontWeight: pw.FontWeight.bold,
              color: profile.accentColor,
              letterSpacing: 0.5,
            ),
          ),
        if (document.showHeaderDocumentMeta) ...[
          pw.SizedBox(height: 13),
          if (document.documentNumberLabel.trim().isNotEmpty ||
              document.documentNumber.trim().isNotEmpty)
            _invoiceMeta(
              document.documentNumberLabel,
              document.documentNumber,
              profile,
            ),
          if (document.documentDateLabel.trim().isNotEmpty ||
              document.documentDate.trim().isNotEmpty)
            _invoiceMeta(
              document.documentDateLabel,
              document.documentDate,
              profile,
            ),
        ],
      ],
    ),
  );
}
