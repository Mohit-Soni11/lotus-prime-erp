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

LotusPrintablePanel? _signatureProofPhotoPanel(
  LotusPrintableDocument document,
) {
  final panels = [
    document.primaryPanel,
    document.secondaryPanel,
    ...document.settlementPanels,
  ];
  for (final panel in panels) {
    if (panel.extractPhotoProof && panel.photoPath.trim().isNotEmpty) {
      return panel;
    }
  }
  return null;
}

LotusPrintablePanel _panelWithoutPhoto(LotusPrintablePanel panel) {
  return LotusPrintablePanel(
    title: panel.title,
    details: panel.details,
    extractPhotoProof: panel.extractPhotoProof,
    compactDetailDividers: panel.compactDetailDividers,
  );
}

pw.Widget? _signatureProofPhotoCard(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  final photo = _panelPhoto(
    panel,
    profile,
    compact: false,
    fit: pw.BoxFit.contain,
    width: 92,
    height: 72,
    showLabel: false,
  );
  if (photo == null) return null;

  final title = panel.photoLabel.trim().isNotEmpty
      ? panel.photoLabel.trim().toUpperCase()
      : 'PHOTO PROOF';

  return pw.Container(
    width: 116,
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: profile.borderColor, width: 0.8),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          title,
          textAlign: pw.TextAlign.center,
          maxLines: 1,
          style: pw.TextStyle(
            color: profile.accentColor,
            fontSize: 7.2,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Center(child: photo),
        pw.SizedBox(height: 6),
        pw.Text(
          'Captured for document proof',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            color: profile.bodyTextColor,
            fontSize: 5.8,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _signatureSettlementAndProofRow(
  List<LotusPrintablePanel> settlementPanels,
  pw.Widget? proofPhotoCard,
  PrintTemplatePdfProfile profile,
) {
  if (settlementPanels.isEmpty) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: proofPhotoCard!,
    );
  }

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (var index = 0; index < settlementPanels.length; index++) ...[
        if (index > 0) pw.SizedBox(width: 14),
        pw.Expanded(
          child: _signaturePanel(
            settlementPanels[index],
            profile,
          ),
        ),
      ],
      if (proofPhotoCard != null) ...[
        pw.SizedBox(width: 14),
        proofPhotoCard,
      ],
    ],
  );
}

pw.Widget _standardPanelBody(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
) {
  final details =
      panel.details.where((detail) => detail.value.trim().isNotEmpty).toList();
  final inlinePhoto = !panel.extractPhotoProof;
  final photo = inlinePhoto
      ? _inlinePanelPhotoSection(panel, profile, compact: true)
      : _panelPhoto(panel, profile, compact: true);
  if (photo == null) {
    return pw.Column(
      children: details
          .map((detail) => _standardDetail(detail, profile))
          .toList(growable: false),
    );
  }

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          children: details
              .map((detail) => _standardDetail(detail, profile))
              .toList(growable: false),
        ),
      ),
      pw.SizedBox(width: inlinePhoto ? 14 : 10),
      photo,
    ],
  );
}

pw.Widget _signaturePanelBody(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile,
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
  final inlinePhoto = !panel.extractPhotoProof;
  final photo = inlinePhoto
      ? _inlinePanelPhotoSection(panel, profile, compact: false)
      : _panelPhoto(panel, profile, compact: false);
  if (photo == null) {
    return pw.Column(children: detailWidgets);
  }

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(child: pw.Column(children: detailWidgets)),
      pw.SizedBox(width: inlinePhoto ? 18 : 10),
      photo,
    ],
  );
}

pw.Widget? _inlinePanelPhotoSection(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile, {
  required bool compact,
}) {
  final image = _loadLogoImage(panel.photoPath);
  if (image == null && panel.photoPath.trim().isEmpty) return null;

  final title = panel.photoLabel.trim().isEmpty
      ? 'ATTACHED PHOTO'
      : panel.photoLabel.trim().toUpperCase();
  final columnWidth = compact ? 118.0 : 182.0;

  return pw.SizedBox(
    width: columnWidth,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _inlinePhotoTitle(title, profile, compact: compact),
        pw.SizedBox(height: compact ? 6 : 8),
        image == null
            ? _missingPhotoPlaceholder(
                width: columnWidth,
                height: compact ? 104 : 126,
              )
            : _inlinePanelPhotoBox(image, profile, compact: compact),
      ],
    ),
  );
}

pw.Widget _inlinePanelPhotoBox(
  pw.MemoryImage image,
  PrintTemplatePdfProfile profile, {
  required bool compact,
}) {
  final size = _adaptiveInlinePhotoSize(image, compact: compact);
  return pw.Align(
    alignment: pw.Alignment.center,
    child: pw.Container(
      width: size.width,
      height: size.height,
      padding: const pw.EdgeInsets.all(2),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: profile.borderColor, width: 0.7),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Image(image, fit: pw.BoxFit.contain),
    ),
  );
}

({double width, double height}) _adaptiveInlinePhotoSize(
  pw.MemoryImage image, {
  required bool compact,
}) {
  final sourceWidth = (image.width ?? 1).toDouble();
  final sourceHeight = (image.height ?? 1).toDouble();
  final aspectRatio = sourceHeight <= 0 ? 1.0 : sourceWidth / sourceHeight;
  final maxWidth = compact ? 112.0 : 176.0;
  final maxHeight = compact ? 104.0 : 126.0;

  var width = maxWidth;
  var height = width / aspectRatio;
  if (height > maxHeight) {
    height = maxHeight;
    width = height * aspectRatio;
  }

  return (width: width, height: height);
}

pw.Widget _inlinePhotoTitle(
  String title,
  PrintTemplatePdfProfile profile, {
  required bool compact,
}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      _iconBadge(
        _sectionIconKey(title),
        profile,
        size: compact ? 18 : 20,
        padding: compact ? 2.5 : 3,
      ),
      pw.SizedBox(width: compact ? 5 : 7),
      pw.Expanded(
        child: pw.Text(
          title,
          maxLines: 2,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            fontSize: compact ? 7.4 : 8.8,
            fontWeight: pw.FontWeight.bold,
            color: profile.accentColor,
            letterSpacing: 0.2,
          ),
        ),
      ),
    ],
  );
}

pw.Widget? _panelPhoto(
  LotusPrintablePanel panel,
  PrintTemplatePdfProfile profile, {
  required bool compact,
  pw.BoxFit fit = pw.BoxFit.cover,
  double? width,
  double? height,
  bool showLabel = true,
}) {
  final image = _loadLogoImage(panel.photoPath);
  if (image == null && panel.photoPath.trim().isEmpty) return null;
  final photoWidth = width ?? (compact ? 54.0 : 64.0);
  final photoHeight = height ?? (compact ? 62.0 : 74.0);
  final label = panel.photoLabel.trim();
  return pw.Container(
    width: photoWidth,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          width: photoWidth,
          height: photoHeight,
          padding: const pw.EdgeInsets.all(2),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: profile.borderColor, width: 0.7),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: image == null
              ? _missingPhotoPlaceholder(
                  width: photoWidth,
                  height: photoHeight,
                )
              : pw.Image(image, fit: fit),
        ),
        if (showLabel && label.isNotEmpty) ...[
          pw.SizedBox(height: 3),
          pw.Text(
            label,
            textAlign: pw.TextAlign.center,
            maxLines: 1,
            style: pw.TextStyle(
              color: profile.bodyTextColor,
              fontSize: compact ? 5.8 : 6.2,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ],
    ),
  );
}

pw.Widget _itemTable(LotusPrintableTable table, PrintTemplatePdfProfile profile,
    {bool girviPrint = false}) {
  return pw.Table(
    columnWidths: {
      for (var index = 0; index < table.headers.length; index++)
        index: pw.FlexColumnWidth(_masterTableColumnFlex(table.headers[index])),
    },
    border: pw.TableBorder(
      top: pw.BorderSide(color: profile.tableBorderColor, width: 0.7),
      bottom: pw.BorderSide(color: profile.tableBorderColor, width: 0.7),
      horizontalInside:
          pw.BorderSide(color: profile.tableBorderColor, width: 0.35),
    ),
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: table.headers
            .map((value) =>
                _masterTableCellHeader(value, fontSize: girviPrint ? 9.1 : 8.1))
            .toList(),
      ),
      for (final row in table.rows)
        pw.TableRow(
          children: row
              .map((value) =>
                  _masterTableCell(value, fontSize: girviPrint ? 9.2 : 8.2))
              .toList(),
        ),
    ],
  );
}

pw.Widget _masterTableCellHeader(String value, {double fontSize = 8.1}) =>
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        value,
        maxLines: 1,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );

pw.Widget _masterTableCell(String value, {double fontSize = 8.2}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        value,
        maxLines: 4,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      ),
    );

double _masterTableColumnFlex(String header) => switch (header) {
      'S.No.' || 'S. No.' => 0.65,
      'Item Description' => 2.0,
      'Metal' => 0.9,
      'HSN' => 1.15,
      'Purity' || 'Qty' => 0.75,
      'Gross Wt.' => 0.95,
      'Less Wt.' || 'Net Wt.' || 'Fine Wt.' || 'Approx. Wt.' => 0.92,
      'Rate' || 'Making' || 'Labour' => 1.15,
      'Amount' || 'Value' || 'Estimate' || 'Advance' => 1.2,
      'Rate Type' => 1.1,
      'Delivery' || 'Delivery Date' => 1.2,
      _ => 1.0,
    };
