part of '../girvi_payment_record_pdf_service.dart';

extension _PaymentTable on GirviPaymentRecordPdfService {
  pw.Widget _statusCard({
    required String label,
    required String value,
    required String subtitle,
    required PdfColor color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: color, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              color: GirviPaymentRecordPdfService._ink,
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            subtitle,
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
            style: const pw.TextStyle(
              color: GirviPaymentRecordPdfService._muted,
              fontSize: 7.6,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFinancialStrip(
    GirviLoanWithCustomer account,
    List<GirviPaymentModel> payments,
  ) {
    final totalReceived =
        payments.fold<double>(0, (sum, payment) => sum + payment.amount);
    final totalDiscount = payments.fold<double>(
      0,
      (sum, payment) => sum + payment.discountAmount,
    );
    final balanceColor = account.totalPayable <= 0.01
        ? GirviPaymentRecordPdfService._success
        : GirviPaymentRecordPdfService._danger;

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(
            color: GirviPaymentRecordPdfService._line, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Row(
        children: [
          _metricBox('Total Received', _money(totalReceived),
              GirviPaymentRecordPdfService._success),
          _metricBox(
            'Principal Paid',
            _money(account.principalPaidTotal +
                account.legacyPrincipalRepaidTotal),
            GirviPaymentRecordPdfService._ink,
          ),
          _metricBox('Interest Paid', _money(account.interestPaidTotal),
              GirviPaymentRecordPdfService._gold),
          _metricBox('Discount', _money(totalDiscount),
              GirviPaymentRecordPdfService._warning),
          _metricBox('Net Payable', _money(account.totalPayable), balanceColor),
        ],
      ),
    );
  }

  pw.Widget _metricBox(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
                color: GirviPaymentRecordPdfService._muted, fontSize: 8),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionHeading({
    required String title,
    required String subtitle,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 4,
          height: 24,
          alignment: pw.Alignment.center,
          decoration: const pw.BoxDecoration(
            color: GirviPaymentRecordPdfService._gold,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(2)),
          ),
        ),
        pw.SizedBox(width: 9),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  color: GirviPaymentRecordPdfService._navy,
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(
                    color: GirviPaymentRecordPdfService._muted, fontSize: 8.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<pw.Widget> _buildPaymentRecord(List<GirviPaymentModel> payments) {
    if (payments.isEmpty) {
      return [
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: GirviPaymentRecordPdfService._line),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
          ),
          child: pw.Text(
            'No payment has been recorded for this pledge account.',
            style: const pw.TextStyle(
                color: GirviPaymentRecordPdfService._ink, fontSize: 10),
          ),
        ),
      ];
    }

    return [
      _paymentHeaderRow(),
      for (var index = 0; index < payments.length; index++)
        _paymentDataRow(payments[index], index),
    ];
  }

  pw.Widget _paymentHeaderRow() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: const pw.BoxDecoration(
        color: GirviPaymentRecordPdfService._navy,
        borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(6)),
      ),
      child: pw.Row(
        children: [
          _cell('Date', 1.05, header: true),
          _cell('Entry Details', 2.25, header: true),
          _cell('Mode / Coverage', 1.55, header: true),
          _cell('Principal', 1, header: true, alignRight: true),
          _cell('Interest', 1, header: true, alignRight: true),
          _cell('Discount', 1, header: true, alignRight: true),
          _cell('Received', 1, header: true, alignRight: true),
          _cell('Balance', 1, header: true, alignRight: true),
        ],
      ),
    );
  }

  pw.Widget _paymentDataRow(GirviPaymentModel payment, int index) {
    final receipt = payment.receiptNo?.trim();
    final hasReceipt = receipt != null && receipt.isNotEmpty;
    final coverage = _coverage(payment);
    final bgColor =
        index.isEven ? PdfColors.white : GirviPaymentRecordPdfService._rowTint;
    final notes = payment.notes?.trim();

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: pw.BoxDecoration(
        color: bgColor,
        border: const pw.Border(
          left: pw.BorderSide(
              color: GirviPaymentRecordPdfService._line, width: 0.6),
          right: pw.BorderSide(
              color: GirviPaymentRecordPdfService._line, width: 0.6),
          bottom: pw.BorderSide(
              color: GirviPaymentRecordPdfService._line, width: 0.6),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _cell(_date(payment.paymentDate), 1.05),
          _richCell(
            flex: 2.25,
            title: payment.type.displayName,
            subtitle: [
              if (hasReceipt) 'Receipt: $receipt',
              if (notes != null && notes.isNotEmpty) notes,
            ].join(' | '),
          ),
          _richCell(
            flex: 1.55,
            title: payment.mode.displayName,
            subtitle: coverage,
          ),
          _cell(_money(payment.principalComponent), 1, alignRight: true),
          _cell(_money(payment.interestComponent), 1, alignRight: true),
          _cell(_money(payment.discountAmount), 1, alignRight: true),
          _cell(_money(payment.amount), 1,
              alignRight: true,
              valueColor: GirviPaymentRecordPdfService._success),
          _cell(_money(payment.balanceAfter), 1, alignRight: true),
        ],
      ),
    );
  }

  pw.Widget _cell(
    String value,
    double flex, {
    bool header = false,
    bool alignRight = false,
    PdfColor? valueColor,
  }) {
    return pw.Expanded(
      flex: (flex * 100).round(),
      child: pw.Text(
        value,
        maxLines: header ? 1 : 2,
        overflow: pw.TextOverflow.clip,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          color: header
              ? PdfColors.white
              : valueColor ?? GirviPaymentRecordPdfService._muted,
          fontSize: header ? 7.3 : 7.5,
          fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _richCell({
    required double flex,
    required String title,
    required String subtitle,
  }) {
    return pw.Expanded(
      flex: (flex * 100).round(),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              color: GirviPaymentRecordPdfService._ink,
              fontSize: 7.7,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (subtitle.trim().isNotEmpty) ...[
            pw.SizedBox(height: 1.5),
            pw.Text(
              subtitle,
              maxLines: 2,
              overflow: pw.TextOverflow.clip,
              style: const pw.TextStyle(
                  color: GirviPaymentRecordPdfService._muted, fontSize: 7),
            ),
          ],
        ],
      ),
    );
  }

  String _pledgedItemsSubtitle(
    GirviLoanWithCustomer account,
    GirviLoanDetails? details,
  ) {
    final count = details?.items.length ?? account.loan.itemCount;
    return '$count item${count == 1 ? '' : 's'} | Net weight ${_weight(account.loan.netWeight)}';
  }
}
