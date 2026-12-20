part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _standardPolicyLanguageBar(
  String title,
  String language, {
  LotusPdfTextRenderer? textRenderer,
}) =>
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: const pw.BoxDecoration(
        border:
            pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          textRenderer == null
              ? pw.Text(title,
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ))
              : textRenderer.text(
                  title,
                  maxWidth: 400,
                  style: pw.TextStyle(
                    fontSize: 13,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
          pw.Text(language,
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              )),
        ],
      ),
    );

pw.Widget _standardEnglishPolicyClause(
    _StandardPolicyClause clause, double fontSize) {
  final delimiter = clause.text.indexOf('. ');
  final title = delimiter < 0 ? '' : clause.text.substring(0, delimiter + 1);
  final content =
      delimiter < 0 ? clause.text : clause.text.substring(delimiter + 2);
  return pw.Padding(
    padding: pw.EdgeInsets.zero,
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _standardPolicyNumber(clause.number, fontSize),
        pw.SizedBox(width: 7),
        pw.Expanded(
          child: pw.RichText(
            text: pw.TextSpan(
              style: pw.TextStyle(
                fontSize: fontSize,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              ),
              children: [
                if (title.isNotEmpty) pw.TextSpan(text: '$title '),
                pw.TextSpan(text: content),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _standardHindiPolicyClause(
  _StandardPolicyClause clause,
  LotusPdfTextRenderer textRenderer, {
  bool inlineTitleAndBody = false,
  double fontSize = 9,
}) {
  final delimiter = clause.text.indexOf('। ');
  final title = delimiter < 0 ? '' : clause.text.substring(0, delimiter + 1);
  final content =
      delimiter < 0 ? clause.text : clause.text.substring(delimiter + 2);
  return pw.Padding(
    padding: pw.EdgeInsets.zero,
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _standardPolicyNumber(clause.number, fontSize),
        pw.SizedBox(width: 7),
        pw.Expanded(
          child: inlineTitleAndBody
              ? textRenderer.text(
                  clause.text,
                  maxWidth: 520,
                  style: pw.TextStyle(
                    fontSize: fontSize,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ),
                )
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      textRenderer.text(
                        title,
                        maxWidth: 520,
                        style: pw.TextStyle(
                          fontSize: fontSize,
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    textRenderer.text(
                      content,
                      maxWidth: 520,
                      style: pw.TextStyle(
                        fontSize: fontSize,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    ),
  );
}

pw.Widget _standardPolicyNumber(String number, double fontSize) => pw.SizedBox(
      width: 22,
      child: pw.Text(number,
          style: pw.TextStyle(
            fontSize: fontSize,
            color: PdfColors.black,
            fontWeight: pw.FontWeight.bold,
          )),
    );

pw.Widget _standardPolicyParagraph(
  String text, {
  LotusPdfTextRenderer? textRenderer,
  double fontSize = 9,
}) {
  final style = pw.TextStyle(
    fontSize: fontSize,
    color: PdfColors.black,
    fontWeight: pw.FontWeight.bold,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2.5),
    child: textRenderer == null
        ? pw.Text(text, style: style)
        : textRenderer.text(text, maxWidth: 520, style: style),
  );
}

pw.Widget _standardPolicyPageFooter(
  LotusPrintableDocument document,
  pw.Context context,
) {
  final pageNote = 'This page forms part of the '
      '${document.title.trim().toLowerCase()}.';
  final footerTextStyle = pw.TextStyle(
    fontSize: 9,
    color: PdfColors.black,
    fontWeight: pw.FontWeight.bold,
  );
  final signature =
      StandardSignatureImage.load(document.shopProfile.signaturePath);
  final shopName = document.shopProfile.primaryName.trim();
  final girviDocument = document.title.toUpperCase().contains('GIRVI');
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(height: 0.7, color: PdfColors.black),
      pw.SizedBox(height: 8),
      _standardSignatureRow(document, signature),
      pw.SizedBox(height: 5),
      pw.Container(height: 0.7, color: PdfColors.black),
      pw.SizedBox(height: 4),
      pw.Center(
        child: pw.Column(
          children: [
            pw.Text(
                shopName.isEmpty
                    ? 'Thank you for choosing us.'
                    : 'Thank you for choosing $shopName.',
                style: footerTextStyle),
            pw.Text('Your Trust. Our Commitment.', style: footerTextStyle),
            pw.Text(
              girviDocument
                  ? 'Please retain this Girvi receipt for interest payments and redemption.'
                  : 'Please retain this invoice for future transactions.',
              style: footerTextStyle,
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(pageNote, style: footerTextStyle),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
              style: footerTextStyle),
        ],
      ),
    ],
  );
}

pw.Widget _policyPageHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  final shopName = _shopName(document);
  final isGirviDocument = _isGirviDocument(document);
  final headerTitle = isGirviDocument
      ? 'PLEDGE TERMS & CUSTOMER CONSENT'
      : 'METAL PURCHASE POLICY';
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: pw.BoxDecoration(
      color: profile.policyPanelColor,
      border: pw.Border.all(color: profile.accentColor, width: 0.9),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        _iconBadge('policy', profile, size: 28, padding: 4),
        pw.SizedBox(width: 10),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                headerTitle,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                  letterSpacing: 0.2,
                ),
              ),
              if (!isGirviDocument && shopName.isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  shopName,
                  style: pw.TextStyle(
                    fontSize: 9.8,
                    color: profile.bodyTextColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
