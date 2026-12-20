part of '../girvi_payment_record_pdf_service.dart';

extension _RecordHeader on GirviPaymentRecordPdfService {
  pw.Widget _buildHeroHeader(
    GirviLoanWithCustomer account,
    GirviInvoiceBranding branding,
    pw.MemoryImage? brandLogo,
  ) {
    final metadata = [
      (label: 'TICKET NUMBER', value: account.loan.ticketNo),
      (
        label: 'PRINT DATE',
        value:
            GirviPaymentRecordPdfService._dateTimeFormat.format(DateTime.now())
      ),
      (label: 'START DATE', value: _date(account.loan.startDate)),
      (label: 'MATURITY', value: _date(account.loan.maturityDate)),
    ];

    return pw.Container(
      decoration: const pw.BoxDecoration(
        color: GirviPaymentRecordPdfService._navy,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                _buildBrandMark(branding, brandLogo),
                pw.SizedBox(width: 14),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        branding.printShopName.toUpperCase(),
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 19,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      for (final line in branding.printHeaderLines.take(4))
                        if (line.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 2),
                          pw.Text(
                            line.trim(),
                            maxLines: 1,
                            overflow: pw.TextOverflow.clip,
                            style: pw.TextStyle(
                              color: GirviPaymentRecordPdfService._gold,
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: const pw.BoxDecoration(
                        color: GirviPaymentRecordPdfService._goldLight,
                        borderRadius:
                            pw.BorderRadius.all(pw.Radius.circular(5)),
                      ),
                      child: pw.Text(
                        'PAYMENT RECORD',
                        style: pw.TextStyle(
                          color: GirviPaymentRecordPdfService._navy,
                          fontSize: 9.4,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'ACCOUNT LEDGER COPY',
                      style: pw.TextStyle(
                        color: GirviPaymentRecordPdfService._gold,
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.Container(height: 1.4, color: GirviPaymentRecordPdfService._gold),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: pw.Row(
              children: [
                for (var index = 0; index < metadata.length; index++) ...[
                  if (index > 0) _buildHeaderDivider(),
                  pw.Expanded(
                    child: _buildHeaderMeta(
                      label: metadata[index].label,
                      value: metadata[index].value,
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
  ) {
    final content = brandLogo == null
        ? pw.Container(
            alignment: pw.Alignment.center,
            color: GirviPaymentRecordPdfService._gold,
            child: pw.Text(
              branding.initial,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          )
        : pw.Container(
            color: PdfColors.white,
            child: pw.Image(brandLogo, fit: pw.BoxFit.cover),
          );

    final clipped = branding.logoShape == 'square'
        ? pw.ClipRRect(
            horizontalRadius: 7,
            verticalRadius: 7,
            child: content,
          )
        : pw.ClipOval(child: content);

    return pw.Container(
      width: 52,
      height: 52,
      padding: const pw.EdgeInsets.all(2),
      decoration: pw.BoxDecoration(
        color: GirviPaymentRecordPdfService._gold,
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

  pw.Widget _buildHeaderDivider() {
    return pw.Container(
      width: 0.7,
      height: 27,
      margin: const pw.EdgeInsets.symmetric(horizontal: 14),
      color: GirviPaymentRecordPdfService._gold,
    );
  }

  pw.Widget _buildHeaderMeta({
    required String label,
    required String value,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          maxLines: 1,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            color: GirviPaymentRecordPdfService._goldLight,
            fontSize: 7.3,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          maxLines: 1,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 9.2,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
