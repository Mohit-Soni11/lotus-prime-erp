part of 'girvi_invoice_pdf_service.dart';

extension _GirviInvoicePdfRenderSections on GirviInvoicePdfService {
  pw.Widget _buildHeroHeader(
    GirviInvoiceDraft draft,
    bool compact,
    String copyLabel,
    GirviBillingModel settings,
    GirviInvoiceBranding branding,
    pw.MemoryImage? brandLogo,
  ) {
    final issueDateMatchesStartDate = GirviInvoicePdfService.sameCalendarDate(
      draft.createdAt,
      draft.startDate,
    );
    final metadata = <({String label, String value})>[
      (label: 'INVOICE NUMBER', value: draft.ticketNo),
      if (settings.showStartDate)
        (
          label: 'START DATE',
          value: GirviInvoicePdfService._dateFormat.format(draft.startDate)
        ),
      if (settings.showMaturityDate || settings.showDuration)
        (
          label: settings.showMaturityDate ? 'MATURITY / DUE' : 'LOAN TENURE',
          value: settings.showMaturityDate
              ? '${GirviInvoicePdfService._dateFormat.format(draft.maturityDate)}'
                  '${settings.showDuration ? ' | ${draft.durationMonths} months' : ''}'
              : '${draft.durationMonths} months',
        ),
      if (draft.isReleaseReceipt && draft.deliveredAt != null)
        (
          label: 'DELIVERED AT',
          value: GirviInvoicePdfService._dateFormat.format(draft.deliveredAt!)
        ),
    ];
    if (!settings.showStartDate && issueDateMatchesStartDate) {
      metadata.removeWhere((entry) => entry.label == 'START DATE');
    }

    return pw.Container(
      decoration: const pw.BoxDecoration(
        color: GirviInvoicePdfService._navy,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Padding(
            padding: pw.EdgeInsets.fromLTRB(
              compact ? 12 : 16,
              compact ? 11 : 15,
              compact ? 12 : 16,
              compact ? 9 : 12,
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                _buildBrandMark(
                  branding,
                  brandLogo,
                  compact,
                ),
                pw.SizedBox(width: compact ? 10 : 14),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        branding.printShopName.toUpperCase(),
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: compact ? 14 : 19,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      for (final line
                          in _girviHeaderLines(branding).take(compact ? 2 : 4))
                        if (line.trim().isNotEmpty) ...[
                          pw.SizedBox(height: compact ? 2 : 3),
                          pw.Text(
                            line.trim(),
                            maxLines: 1,
                            overflow: pw.TextOverflow.clip,
                            style: pw.TextStyle(
                              color: GirviInvoicePdfService._gold,
                              fontSize: compact ? 6.2 : 7.2,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.25,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
                pw.SizedBox(width: compact ? 8 : 12),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: pw.EdgeInsets.symmetric(
                        horizontal: compact ? 8 : 11,
                        vertical: compact ? 5 : 7,
                      ),
                      decoration: const pw.BoxDecoration(
                        color: GirviInvoicePdfService._goldLight,
                        borderRadius:
                            pw.BorderRadius.all(pw.Radius.circular(5)),
                      ),
                      child: pw.Text(
                        'GIRVI INVOICE',
                        style: pw.TextStyle(
                          color: GirviInvoicePdfService._navy,
                          fontSize: compact ? 7 : 8.5,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: compact ? 4 : 5),
                    pw.Text(
                      copyLabel,
                      style: pw.TextStyle(
                        color: GirviInvoicePdfService._gold,
                        fontSize: compact ? 5.5 : 6.5,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.Container(
            height: 1.4,
            color: GirviInvoicePdfService._gold,
          ),
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(
              horizontal: compact ? 12 : 16,
              vertical: compact ? 7 : 9,
            ),
            child: pw.Row(
              children: [
                for (var index = 0; index < metadata.length; index++) ...[
                  if (index > 0) _buildHeaderDivider(compact),
                  pw.Expanded(
                    child: _buildHeaderMeta(
                      label: metadata[index].label,
                      value: metadata[index].value,
                      compact: compact,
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

  pw.Widget _buildBrandMark(
    GirviInvoiceBranding branding,
    pw.MemoryImage? brandLogo,
    bool compact,
  ) {
    final size = compact ? 40.0 : 52.0;
    final content = brandLogo == null
        ? pw.Container(
            alignment: pw.Alignment.center,
            color: GirviInvoicePdfService._gold,
            child: pw.Text(
              branding.initial,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: compact ? 17 : 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          )
        : pw.Container(
            color: PdfColors.white,
            child: pw.Image(
              brandLogo,
              fit: pw.BoxFit.cover,
            ),
          );
    final clipped = branding.logoShape == 'square'
        ? pw.ClipRRect(
            horizontalRadius: compact ? 5 : 7,
            verticalRadius: compact ? 5 : 7,
            child: content,
          )
        : pw.ClipOval(child: content);

    return pw.Container(
      width: size,
      height: size,
      padding: pw.EdgeInsets.all(compact ? 1.5 : 2),
      decoration: pw.BoxDecoration(
        color: GirviInvoicePdfService._gold,
        shape: branding.logoShape == 'square'
            ? pw.BoxShape.rectangle
            : pw.BoxShape.circle,
        borderRadius: branding.logoShape == 'square'
            ? const pw.BorderRadius.all(pw.Radius.circular(8))
            : null,
      ),
      child: clipped,
    );
  }

  pw.Widget _buildHeaderDivider(bool compact) {
    return pw.Container(
      width: 0.7,
      height: compact ? 22 : 27,
      margin: pw.EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
      ),
      color: GirviInvoicePdfService._gold,
    );
  }

  pw.Widget _buildHeaderMeta({
    required String label,
    required String value,
    required bool compact,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: compact ? 6.5 : 7.5,
            letterSpacing: 0.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: compact ? 8.5 : 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
