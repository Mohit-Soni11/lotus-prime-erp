part of '../girvi_payment_record_pdf_service.dart';

extension _LoanDetails on GirviPaymentRecordPdfService {
  pw.Widget _buildCustomerAndLoanPanel(GirviLoanWithCustomer account) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 5,
          child: pw.Container(
            height: 112,
            padding: const pw.EdgeInsets.all(13),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: GirviPaymentRecordPdfService._line),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildEyebrow('CUSTOMER DETAILS'),
                pw.SizedBox(height: 7),
                pw.Text(
                  account.customerName,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    color: GirviPaymentRecordPdfService._ink,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Spacer(),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Expanded(
                      flex: 4,
                      child: _buildCustomerMeta(
                        label: 'MOBILE',
                        value: account.customerMobile.trim().isEmpty
                            ? '--'
                            : account.customerMobile.trim(),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Expanded(
                      flex: 6,
                      child: _buildCustomerMeta(
                        label: 'ADDRESS',
                        value: _emptyFallback(account.customerAddress),
                        maxLines: 2,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          flex: 4,
          child: pw.Container(
            height: 112,
            padding: const pw.EdgeInsets.all(13),
            decoration: pw.BoxDecoration(
              color: GirviPaymentRecordPdfService._goldLight,
              border: pw.Border.all(
                  color: GirviPaymentRecordPdfService._gold, width: 0.8),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildEyebrow('LOAN AMOUNT',
                    color: GirviPaymentRecordPdfService._gold),
                pw.SizedBox(height: 6),
                pw.Text(
                  _money(account.originalPrincipal),
                  style: pw.TextStyle(
                    color: GirviPaymentRecordPdfService._navy,
                    fontSize: 19,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Spacer(),
                pw.Container(
                  width: double.infinity,
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 6),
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
                            'MONTHLY INTEREST',
                            style: pw.TextStyle(
                              color: GirviPaymentRecordPdfService._muted,
                              fontSize: 7.2,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                          pw.Spacer(),
                          pw.Text(
                            '${account.loan.interestRate.toStringAsFixed(2)}% monthly',
                            style: pw.TextStyle(
                              color: GirviPaymentRecordPdfService._navy,
                              fontSize: 9.2,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Current payable ${_money(account.totalPayable)}',
                        maxLines: 1,
                        overflow: pw.TextOverflow.clip,
                        style: pw.TextStyle(
                          color: account.totalPayable <= 0.01
                              ? GirviPaymentRecordPdfService._success
                              : GirviPaymentRecordPdfService._danger,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildCustomerMeta({
    required String label,
    required String value,
    int maxLines = 1,
    double fontSize = 9.5,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            color: GirviPaymentRecordPdfService._muted,
            fontSize: 7.2,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          maxLines: maxLines,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            color: GirviPaymentRecordPdfService._ink,
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildEyebrow(String label,
      {PdfColor color = GirviPaymentRecordPdfService._muted}) {
    return pw.Text(
      label,
      style: pw.TextStyle(
        color: color,
        fontSize: 7.5,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.45,
      ),
    );
  }

  pw.Widget _buildSettlementDeliveryPanel(GirviLoanWithCustomer account) {
    final summary = GirviAccountLifecycleSummary.fromAccount(
      account,
      dateLabel: _date,
      dateTimeLabel: _dateTime,
      moneyLabel: _money,
    );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionHeading(
          title: 'SETTLEMENT & DELIVERY',
          subtitle: 'Current closure status for this pledge account',
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: _statusCard(
                label: summary.settlement.title,
                value: summary.settlement.value,
                subtitle: summary.settlement.subtitle,
                color: summary.settlementComplete
                    ? GirviPaymentRecordPdfService._success
                    : GirviPaymentRecordPdfService._warning,
              ),
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: _statusCard(
                label: summary.delivery.title,
                value: summary.delivery.value,
                subtitle: summary.delivery.subtitle,
                color: summary.delivered
                    ? GirviPaymentRecordPdfService._success
                    : GirviPaymentRecordPdfService._warning,
              ),
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: _statusCard(
                label: summary.period.title,
                value: summary.period.value,
                subtitle: summary.period.subtitle,
                color: GirviPaymentRecordPdfService._navy,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        buildPaymentRecordDetailTable([
          ['Release Date', _date(account.loan.releaseDate)],
          ['Expected Pickup', _date(account.loan.expectedDeliveryDate)],
          ['Delivered At', _dateTime(account.loan.deliveredAt)],
          ['Processed By', _emptyFallback(account.loan.releasedBy)],
        ]),
      ],
    );
  }
}
