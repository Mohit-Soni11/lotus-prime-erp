part of 'girvi_invoice_pdf_service.dart';

extension _GirviInvoicePdfRenderSectionsLoanDetails on GirviInvoicePdfService {
  pw.Widget _buildCustomerAndLoanPanel(
    GirviInvoiceDraft draft,
    bool compact,
    GirviBillingModel settings,
  ) {
    final panelHeight = compact ? 90.0 : 112.0;
    final showLoanPanel = settings.showLoanAmount ||
        settings.showInterestRate ||
        settings.showMonthlyInterest;
    final customerMeta = <pw.Widget>[
      if (settings.showCustomerMobile)
        pw.Expanded(
          flex: 4,
          child: _buildCustomerMeta(
            label: 'MOBILE',
            value: draft.customerMobile.trim().isEmpty
                ? '--'
                : draft.customerMobile.trim(),
            compact: compact,
          ),
        ),
      if (settings.showCustomerMobile && settings.showCustomerCity)
        pw.SizedBox(width: compact ? 8 : 12),
      if (settings.showCustomerCity)
        pw.Expanded(
          flex: 6,
          child: _buildCustomerMeta(
            label: 'ADDRESS',
            value: draft.displayCustomerAddress,
            compact: compact,
            maxLines: 2,
            fontSize: compact ? 7.2 : 8.5,
          ),
        ),
    ];
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: showLoanPanel ? 5 : 1,
          child: pw.Container(
            height: panelHeight,
            padding: pw.EdgeInsets.all(compact ? 10 : 13),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: GirviInvoicePdfService._line),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildEyebrow('CUSTOMER DETAILS', compact),
                pw.SizedBox(height: compact ? 5 : 7),
                pw.Text(
                  draft.customerName,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    color: GirviInvoicePdfService._ink,
                    fontSize: compact ? 11 : 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (customerMeta.isNotEmpty) ...[
                  pw.Spacer(),
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: customerMeta,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showLoanPanel) ...[
          pw.SizedBox(width: compact ? 9 : 12),
          pw.Expanded(
            flex: 4,
            child: pw.Container(
              height: panelHeight,
              padding: pw.EdgeInsets.all(compact ? 10 : 13),
              decoration: pw.BoxDecoration(
                color: GirviInvoicePdfService._goldLight,
                border: pw.Border.all(
                  color: GirviInvoicePdfService._gold,
                  width: 0.8,
                ),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildEyebrow(
                    settings.showLoanAmount
                        ? 'LOAN AMOUNT'
                        : settings.showMonthlyInterest
                            ? 'MONTHLY INTEREST'
                            : 'INTEREST RATE',
                    compact,
                    color: GirviInvoicePdfService._gold,
                  ),
                  pw.SizedBox(height: compact ? 4 : 6),
                  pw.Text(
                    settings.showLoanAmount
                        ? _amount(draft.loanAmount)
                        : settings.showMonthlyInterest
                            ? _amount(draft.monthlyInterest)
                            : '${draft.interestRate.toStringAsFixed(2)}% monthly',
                    style: pw.TextStyle(
                      color: GirviInvoicePdfService._navy,
                      fontSize: compact ? 14 : 19,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if ((settings.showLoanAmount &&
                          (settings.showInterestRate ||
                              settings.showMonthlyInterest)) ||
                      (!settings.showLoanAmount &&
                          settings.showInterestRate &&
                          settings.showMonthlyInterest)) ...[
                    pw.Spacer(),
                    pw.Container(
                      width: double.infinity,
                      padding: pw.EdgeInsets.symmetric(
                        horizontal: compact ? 7 : 9,
                        vertical: compact ? 5 : 6,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(4)),
                        border: pw.Border.all(
                          color: const PdfColor.fromInt(0xFFEAD6A0),
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.Row(
                            children: [
                              pw.Text(
                                settings.showMonthlyInterest
                                    ? 'MONTHLY INTEREST'
                                    : 'MONTHLY RATE',
                                style: pw.TextStyle(
                                  color: GirviInvoicePdfService._muted,
                                  fontSize: compact ? 5.5 : 6.5,
                                  fontWeight: pw.FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              pw.Spacer(),
                              if (settings.showInterestRate)
                                pw.Text(
                                  '${draft.interestRate.toStringAsFixed(2)}% monthly',
                                  style: pw.TextStyle(
                                    color: GirviInvoicePdfService._navy,
                                    fontSize: compact ? 7 : 8.2,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          if (settings.showMonthlyInterest) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Rs ${GirviInvoicePdfService._compactAmountFormat.format(draft.monthlyInterest)} per month',
                              maxLines: 1,
                              overflow: pw.TextOverflow.clip,
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                color: GirviInvoicePdfService._gold,
                                fontSize: compact ? 7 : 8.4,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _buildEyebrow(
    String value,
    bool compact, {
    PdfColor color = GirviInvoicePdfService._muted,
  }) {
    return pw.Text(
      value,
      style: pw.TextStyle(
        color: color,
        fontSize: compact ? 7 : 8.2,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.7,
      ),
    );
  }

  pw.Widget _buildCustomerMeta({
    required String label,
    required String value,
    required bool compact,
    int maxLines = 1,
    double? fontSize,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildEyebrow(label, compact),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          maxLines: maxLines,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            color: PdfColors.black,
            fontSize: fontSize ?? (compact ? 8.5 : 10.2),
            fontWeight: pw.FontWeight.bold,
            lineSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSectionHeading({
    required String number,
    required String title,
    required String subtitle,
    required bool compact,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: compact ? 24 : 29,
          height: compact ? 24 : 29,
          alignment: pw.Alignment.center,
          decoration: const pw.BoxDecoration(
            color: GirviInvoicePdfService._navy,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
          ),
          child: pw.Text(
            number,
            style: pw.TextStyle(
              color: GirviInvoicePdfService._gold,
              fontSize: compact ? 7 : 8,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(width: compact ? 8 : 10),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(
                color: GirviInvoicePdfService._ink,
                fontSize: compact ? 9.5 : 11.5,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            pw.SizedBox(height: 1),
            pw.Text(
              subtitle,
              style: pw.TextStyle(
                color: GirviInvoicePdfService._muted,
                fontSize: compact ? 6.8 : 8,
              ),
            ),
          ],
        ),
        pw.SizedBox(width: compact ? 10 : 14),
        pw.Expanded(
          child: pw.Container(
            height: 0.7,
            color: GirviInvoicePdfService._line,
          ),
        ),
      ],
    );
  }

  GirviInvoiceFieldSettings _combinedItemSettings(
    List<GirviInvoiceItemDraft> items,
    GirviBillingModel settings,
  ) {
    final metals =
        items.map((item) => GirviBillingMetal.normalize(item.metal)).toSet();
    if (metals.isEmpty) return const GirviInvoiceFieldSettings();

    final metalSettings = [
      for (final metal in metals) settings.settingsForMetal(metal),
    ];
    bool enabled(bool Function(GirviInvoiceFieldSettings value) read) =>
        metalSettings.any(read);

    return GirviInvoiceFieldSettings(
      showSerialNumber: enabled((value) => value.showSerialNumber),
      showMetal: enabled((value) => value.showMetal),
      showItemName: enabled((value) => value.showItemName),
      showPieces: enabled((value) => value.showPieces),
      showHuid: enabled((value) => value.showHuid),
      showPurity: enabled((value) => value.showPurity),
      showGrossWeight: enabled((value) => value.showGrossWeight),
      showLessWeight: enabled((value) => value.showLessWeight),
      showNetWeight: enabled((value) => value.showNetWeight),
      showItemPhotos: enabled((value) => value.showItemPhotos),
    );
  }
}
