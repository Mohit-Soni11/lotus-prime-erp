part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _footer(LotusPrintTemplateRenderContext context) {
  final document = context.document;
  final profile = document.profile;
  if (profile.isStandard) {
    final signature =
        StandardSignatureImage.load(document.shopProfile.signaturePath);
    final footerLines = document.footerMessage
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .where((line) => line.trim().isNotEmpty);
    final customerPhoto = _loadLogoImage(document.customerPhotoPath);
    return pw.Column(
      children: [
        pw.Container(height: 0.7, color: PdfColors.black),
        pw.SizedBox(height: 8),
        _standardSignatureRow(document, signature),
        if (customerPhoto != null) ...[
          pw.SizedBox(height: 5),
          pw.Container(height: 0.7, color: PdfColors.black),
          pw.SizedBox(height: 5),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 200,
                child: pw.Column(
                  children: [
                    pw.Container(
                      width: 140,
                      height: 160,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: PdfColors.black,
                          width: 0.6,
                        ),
                      ),
                      child: pw.Image(customerPhoto, fit: pw.BoxFit.cover),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Customer Photo',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              pw.SizedBox(width: 200),
            ],
          ),
        ] else if (footerLines.isNotEmpty) ...[
          pw.SizedBox(height: 5),
          pw.Container(height: 0.7, color: PdfColors.black),
          pw.SizedBox(height: 5),
        ],
        for (final line in footerLines)
          pw.Text(line.trim(),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.black,
                  fontWeight: pw.FontWeight.bold)),
      ],
    );
  }
  if (document.showLegalSignatureFooter) {
    return pw.Inseparable(child: _legalSignatureFooter(context));
  }
  if (document.footerMessage.trim().isEmpty) {
    return pw.SizedBox();
  }
  return pw.Column(
    children: [
      pw.SizedBox(height: 12),
      pw.Divider(color: profile.borderColor),
      pw.SizedBox(height: 6),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              document.footerMessage,
              style: pw.TextStyle(
                fontSize: 9.5,
                color: profile.bodyTextColor,
              ),
            ),
          ),
          pw.Text(
            'E&OE',
            style: pw.TextStyle(
              fontSize: 9.5,
              color: profile.accentColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    ],
  );
}

pw.Widget _standardSignatureRow(
  LotusPrintableDocument document,
  pw.MemoryImage? signature,
) {
  final authorised = _standardSignatureBlock(
    'Authorised Signatory',
    signature: signature,
  );
  if (!document.showCustomerSignature) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: authorised,
    );
  }
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      _standardSignatureBlock('Customer Signature'),
      authorised,
    ],
  );
}

pw.Widget _standardSignatureBlock(
  String title, {
  pw.MemoryImage? signature,
}) =>
    pw.SizedBox(
      width: 200,
      child: pw.Column(
        children: [
          if (signature != null)
            pw.SizedBox(
              width: 175,
              height: 34,
              child: pw.Image(
                signature,
                fit: pw.BoxFit.contain,
                alignment: pw.Alignment.bottomCenter,
              ),
            )
          else
            pw.SizedBox(height: 30),
          pw.Container(height: 0.7, width: 175, color: PdfColors.black),
          pw.SizedBox(height: 2),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );

pw.Widget _legalSignatureFooter(
  LotusPrintTemplateRenderContext context,
) {
  final document = context.document;
  final profile = document.profile;
  final footerMessage = document.footerMessage.trim();
  final isGirviDocument = _isGirviDocument(document);
  if (isGirviDocument) {
    return _girviLegalSignatureFooter(context, footerMessage);
  }
  const customerSignatureTitle = 'Seller / Customer Signature';
  const customerSignatureCaption =
      'Customer confirms all terms and accepts full responsibility';
  const legalAcknowledgement =
      'By signing, the seller/customer confirms that all invoice terms, policies, valuation and payout details have been read and accepted, and takes full responsibility for the declaration.';
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.SizedBox(height: 8),
      pw.Divider(color: profile.borderColor),
      if (footerMessage.isNotEmpty) ...[
        pw.SizedBox(height: 5),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 5),
          decoration: pw.BoxDecoration(
            color: profile.policyPanelColor,
            border: pw.Border.all(color: profile.borderColor, width: 0.75),
            borderRadius: pw.BorderRadius.circular(7),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Acknowledgement',
                style: pw.TextStyle(
                  fontSize: 7.8,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.accentColor,
                ),
              ),
              pw.SizedBox(height: 2),
              ..._footerMessageLines(footerMessage, context),
            ],
          ),
        ),
      ],
      pw.SizedBox(height: 13),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: _signatureFooterBlock(
              profile,
              title: customerSignatureTitle,
              caption: customerSignatureCaption,
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Container(
            width: 112,
            height: 42,
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: profile.borderColor, width: 0.8),
              borderRadius: pw.BorderRadius.circular(7),
            ),
            child: pw.Center(
              child: pw.Text(
                'Shop Stamp',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                ),
              ),
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: _signatureFooterBlock(
              profile,
              title: 'Authorised Signatory',
              caption: _shopName(document).isEmpty
                  ? 'For business'
                  : 'For ${_shopName(document)}',
              signature: profile.isStandard
                  ? _loadLogoImage(document.shopProfile.signaturePath)
                  : null,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 5),
      pw.Text(
        legalAcknowledgement,
        style: pw.TextStyle(
          fontSize: 6.8,
          color: profile.bodyTextColor,
        ),
      ),
    ],
  );
}
