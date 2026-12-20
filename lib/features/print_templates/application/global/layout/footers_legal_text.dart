part of '../lotus_print_template_renderer_registry.dart';

List<pw.Widget> _footerMessageLines(
  String value,
  LotusPrintTemplateRenderContext context, {
  double? fontSize,
}) {
  final profile = context.document.profile;
  final textStyle = pw.TextStyle(
    fontSize: fontSize ?? _LotusDocumentLayoutEngine._legalFooterFontSize,
    color: profile.bodyTextColor,
    lineSpacing: 1.15,
  );
  return value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .where((line) => line.trim().isNotEmpty)
      .map(
        (line) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: context.textRenderer.text(
            line.trimRight(),
            maxWidth: 500,
            style: textStyle,
          ),
        ),
      )
      .toList(growable: false);
}

pw.Widget _girviLegalSignatureFooter(
  LotusPrintTemplateRenderContext context,
  String footerMessage,
) {
  final document = context.document;
  final profile = document.profile;
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.SizedBox(height: 10),
      pw.Divider(color: profile.borderColor),
      if (footerMessage.isNotEmpty) ...[
        pw.SizedBox(height: 7),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.fromLTRB(10, 7, 10, 7),
          decoration: pw.BoxDecoration(
            color: profile.policyPanelColor,
            border: pw.Border.all(color: profile.borderColor, width: 0.85),
            borderRadius: pw.BorderRadius.circular(7),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Acknowledgement',
                style: pw.TextStyle(
                  fontSize: 10.2,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                ),
              ),
              pw.SizedBox(height: 3),
              ..._footerMessageLines(
                footerMessage,
                context,
                fontSize: 8.8,
              ),
            ],
          ),
        ),
      ],
      pw.SizedBox(height: 13),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: _girviSignatureFooterBox(
              profile,
              title: 'Customer Signature',
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: _girviSignatureFooterBox(
              profile,
              title: 'Shop Stamp',
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: _girviSignatureFooterBox(
              profile,
              title: 'Authorised Signature',
              signature: profile.isStandard
                  ? _loadLogoImage(document.shopProfile.signaturePath)
                  : null,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 7),
      pw.Text(
        'Customer confirms that the pledge details, valuation, loan terms, interest policy and release conditions have been read and accepted.',
        style: pw.TextStyle(
          fontSize: 8.2,
          color: profile.bodyTextColor,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    ],
  );
}

pw.Widget _girviSignatureFooterBox(
  PrintTemplatePdfProfile profile, {
  required String title,
  pw.MemoryImage? signature,
}) {
  return pw.Container(
    height: 50,
    padding: const pw.EdgeInsets.fromLTRB(9, 8, 9, 8),
    decoration: pw.BoxDecoration(
      color: profile.policyPanelColor,
      border: pw.Border.all(color: profile.borderColor, width: 0.85),
      borderRadius: pw.BorderRadius.circular(7),
    ),
    child: pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (signature != null)
          pw.Expanded(child: pw.Image(signature, fit: pw.BoxFit.contain)),
        pw.Container(height: 0.85, color: profile.bodyTextColor),
        pw.SizedBox(height: 6),
        pw.Text(
          title,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 9.4,
            fontWeight: pw.FontWeight.bold,
            color: profile.bodyTextColor,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _headerShopNameText(
  String shopName, {
  required double fontSize,
  required PdfColor color,
  double letterSpacing = 0,
}) {
  return pw.FittedBox(
    fit: pw.BoxFit.scaleDown,
    alignment: pw.Alignment.centerLeft,
    child: pw.Text(
      shopName,
      maxLines: 1,
      style: pw.TextStyle(
        fontSize: fontSize,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: letterSpacing,
        color: color,
      ),
    ),
  );
}

pw.Widget _signatureFooterBlock(
  PrintTemplatePdfProfile profile, {
  required String title,
  required String caption,
  pw.MemoryImage? signature,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      if (signature != null)
        pw.Container(
          height: 32,
          alignment: pw.Alignment.center,
          child: pw.Image(signature, fit: pw.BoxFit.contain),
        ),
      pw.Container(height: 0.75, color: profile.borderColor),
      pw.SizedBox(height: 4),
      pw.Text(
        title,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: profile.bodyTextColor,
        ),
      ),
      pw.SizedBox(height: 1.5),
      pw.Text(
        caption,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 6.2,
          color: profile.bodyTextColor,
        ),
      ),
    ],
  );
}

pw.Widget _duplicateStamp(PrintTemplatePdfProfile profile) {
  return pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(bottom: 8),
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: pw.BoxDecoration(
      color: profile.duplicateStampColor,
      border: pw.Border.all(color: profile.accentColor, width: 0.8),
    ),
    child: pw.Text(
      'DUPLICATE COPY',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: profile.duplicateStampTextColor,
      ),
    ),
  );
}
