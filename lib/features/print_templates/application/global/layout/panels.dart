part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _panel(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  return pw.Container(
    width: double.infinity,
    padding: pw.EdgeInsets.all(profile.panelPadding),
    decoration: pw.BoxDecoration(
      color: profile.panelColor,
      border:
          pw.Border.all(color: profile.borderColor, width: profile.borderWidth),
      borderRadius: pw.BorderRadius.all(
        pw.Radius.circular(profile.isStandard ? 5 : profile.radius),
      ),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (panel.alignPhotoTitleWithPanel && !panel.extractPhotoProof)
          _alignedPhotoPanelTitle(panel, profile)
        else
          pw.Text(
            panel.title,
            style: pw.TextStyle(
              color: profile.accentColor,
              fontSize: profile.labelFontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        pw.SizedBox(height: 7),
        if (panel.alignPhotoTitleWithPanel && !panel.extractPhotoProof)
          _alignedPhotoPanelBody(panel, profile)
        else
          _standardPanelBody(panel, profile),
      ],
    ),
  );
}

pw.Widget _alignedPhotoPanelTitle(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  final title = panel.photoLabel.trim().isEmpty
      ? 'ATTACHED PHOTO'
      : panel.photoLabel.trim().toUpperCase();
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Expanded(
        child: pw.Text(
          panel.title,
          style: pw.TextStyle(
            color: profile.accentColor,
            fontSize: profile.labelFontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.SizedBox(width: 14),
      pw.SizedBox(
        width: 118,
        child: _inlinePhotoTitle(title, profile, compact: true),
      ),
    ],
  );
}

pw.Widget _alignedPhotoPanelBody(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  final details =
      panel.details.where((detail) => detail.value.trim().isNotEmpty).toList();
  final image = _loadLogoImage(panel.photoPath);
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          children: [
            for (final detail in details) _standardDetail(detail, profile),
          ],
        ),
      ),
      pw.SizedBox(width: 14),
      pw.SizedBox(
        width: 118,
        child: image == null
            ? _missingPhotoPlaceholder(width: 118, height: 104)
            : _inlinePanelPhotoBox(image, profile, compact: true),
      ),
    ],
  );
}

pw.Widget _signaturePanel(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  if (!panel.extractPhotoProof && panel.photoPath.trim().isNotEmpty) {
    final image = _loadLogoImage(panel.photoPath);
    if (image != null) {
      return _signaturePanelWithInlinePhoto(panel, profile, image);
    }
  }

  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: profile.borderColor, width: 0.8),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle(panel.title, profile),
        pw.SizedBox(height: 10),
        _signaturePanelBody(panel, profile),
      ],
    ),
  );
}

pw.Widget _signaturePanelWithInlinePhoto(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
  pw.MemoryImage image,
) {
  final details =
      panel.details.where((detail) => detail.value.trim().isNotEmpty).toList();
  final detailWidgets = [
    for (var index = 0; index < details.length; index++)
      _signatureDetail(
        details[index],
        profile,
        showDivider: index < details.length - 1,
        compactDivider: panel.compactDetailDividers,
      ),
  ];
  final photoTitle = panel.photoLabel.trim().isEmpty
      ? 'ATTACHED PHOTO'
      : panel.photoLabel.trim().toUpperCase();
  const photoColumnWidth = 182.0;

  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: profile.borderColor, width: 0.8),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: _sectionTitle(panel.title, profile)),
            pw.SizedBox(width: 18),
            pw.SizedBox(
              width: photoColumnWidth,
              child: _inlinePhotoTitle(
                photoTitle,
                profile,
                compact: false,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: pw.Column(children: detailWidgets)),
            pw.SizedBox(width: 18),
            pw.SizedBox(
              width: photoColumnWidth,
              child: _inlinePanelPhotoBox(
                image,
                profile,
                compact: false,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
