part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _standardDetail(
    LotusPrintableDetail detail, PrintTemplatePdfProfile profile) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 5),
    child: pw.Row(
      children: [
        pw.Expanded(
          child: pw.Text(
            detail.label,
            style: pw.TextStyle(
              color: profile.bodyTextColor,
              fontSize: profile.bodyFontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Text(
          detail.value,
          style: pw.TextStyle(
            color: detail.danger
                ? _lotusDetailDangerTextColor
                : detail.highlight
                    ? profile.accentColor
                    : profile.bodyTextColor,
            fontSize: profile.bodyFontSize,
            fontWeight: profile.isStandard || detail.highlight
                ? pw.FontWeight.bold
                : pw.FontWeight.normal,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _signatureDetail(
  LotusPrintableDetail detail,
  PrintTemplatePdfProfile profile, {
  required bool showDivider,
  bool compactDivider = false,
}) {
  if (!compactDivider) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 7),
      child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: showDivider
            ? pw.BoxDecoration(
                border: pw.Border(
                  bottom:
                      pw.BorderSide(color: profile.borderColor, width: 0.45),
                ),
              )
            : null,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _iconBadge(detail.iconKey, profile),
            pw.SizedBox(width: 8),
            pw.SizedBox(
              width: 82,
              child: pw.Text(
                detail.label,
                maxLines: 2,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: 9.8,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                ),
              ),
            ),
            pw.SizedBox(width: 5),
            pw.Text(
              ':',
              style: pw.TextStyle(
                fontSize: 10.1,
                fontWeight: pw.FontWeight.bold,
                color: profile.bodyTextColor,
              ),
            ),
            pw.SizedBox(width: 7),
            pw.Expanded(
              child: pw.Text(
                detail.value,
                style: pw.TextStyle(
                  fontSize: 10.4,
                  fontWeight: pw.FontWeight.bold,
                  color: detail.danger
                      ? _lotusDetailDangerTextColor
                      : detail.highlight
                          ? profile.accentColor
                          : profile.bodyTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 7),
    child: pw.Align(
      alignment: pw.Alignment.centerLeft,
      child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: showDivider
            ? pw.BoxDecoration(
                border: pw.Border(
                  bottom:
                      pw.BorderSide(color: profile.borderColor, width: 0.45),
                ),
              )
            : null,
        child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _iconBadge(detail.iconKey, profile),
            pw.SizedBox(width: 8),
            pw.SizedBox(
              width: 82,
              child: pw.Text(
                detail.label,
                maxLines: 2,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: 9.8,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                ),
              ),
            ),
            pw.SizedBox(width: 5),
            pw.Text(
              ':',
              style: pw.TextStyle(
                fontSize: 10.1,
                fontWeight: pw.FontWeight.bold,
                color: profile.bodyTextColor,
              ),
            ),
            pw.SizedBox(width: 7),
            pw.ConstrainedBox(
              constraints: const pw.BoxConstraints(maxWidth: 250),
              child: pw.Text(
                detail.value,
                style: pw.TextStyle(
                  fontSize: 10.4,
                  fontWeight: pw.FontWeight.bold,
                  color: detail.danger
                      ? _lotusDetailDangerTextColor
                      : detail.highlight
                          ? profile.accentColor
                          : profile.bodyTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

pw.Widget _sectionTitle(String title, PrintTemplatePdfProfile profile) {
  return pw.Row(
    children: [
      _iconBadge(_sectionIconKey(title), profile, size: 24, padding: 3),
      pw.SizedBox(width: 8),
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 12.2,
          fontWeight: pw.FontWeight.bold,
          color: profile.accentColor,
          letterSpacing: 0.4,
        ),
      ),
    ],
  );
}

pw.Widget _headerLine(
    String iconKey, String value, PrintTemplatePdfProfile profile) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _iconBadge(iconKey, profile, size: 18, padding: 3),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: pw.Text(
            value,
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: 10.2,
              fontWeight: pw.FontWeight.bold,
              color: profile.bodyTextColor,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _invoiceMeta(
    String label, String value, PrintTemplatePdfProfile profile) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 5),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 10.3,
            fontWeight: pw.FontWeight.bold,
            color: profile.bodyTextColor,
          ),
        ),
        pw.SizedBox(width: 5),
        pw.Text(
          ':',
          style: pw.TextStyle(
            fontSize: 10.3,
            fontWeight: pw.FontWeight.bold,
            color: profile.bodyTextColor,
          ),
        ),
        pw.SizedBox(width: 6),
        pw.Container(
          width: value.length <= 12 ? 70 : 92,
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.left,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: 10.7,
              fontWeight: pw.FontWeight.bold,
              color: profile.bodyTextColor,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _metaText(
    String label, String value, PrintTemplatePdfProfile profile) {
  return pw.Text(
    '$label: $value',
    style: pw.TextStyle(
      color: profile.headerPrimaryTextColor,
      fontSize: profile.bodyFontSize,
      fontWeight: pw.FontWeight.bold,
    ),
  );
}
