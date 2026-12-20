part of '../girvi_payment_record_pdf_service.dart';

extension _PledgedItems on GirviPaymentRecordPdfService {
  pw.Widget _buildPledgedItemsTable(
    GirviLoanWithCustomer account,
    GirviLoanDetails? details,
  ) {
    final rows = buildPledgedPaymentRecordRows(account, details);
    return pw.TableHelper.fromTextArray(
      headers: const [
        'S/N',
        'Metal',
        'Item',
        'Pcs',
        'Purity',
        'Gross Wt.',
        'Less Wt.',
        'Net Wt.',
      ],
      data: rows
          .map(
            (row) => [
              row.serialNo.toString().padLeft(2, '0'),
              row.metal,
              row.itemName,
              row.pieces.toString(),
              row.purity,
              _weight(row.grossWeight),
              row.lessWeight > 0.001 ? _weight(row.lessWeight) : '-',
              _weight(row.netWeight),
            ],
          )
          .toList(growable: false),
      border: pw.TableBorder.all(
          color: GirviPaymentRecordPdfService._line, width: 0.55),
      headerDecoration:
          const pw.BoxDecoration(color: GirviPaymentRecordPdfService._navy),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 7.4,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: pw.TextStyle(
        color: GirviPaymentRecordPdfService._muted,
        fontSize: 7.8,
        fontWeight: pw.FontWeight.bold,
      ),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      oddRowDecoration:
          const pw.BoxDecoration(color: GirviPaymentRecordPdfService._rowTint),
      cellAlignments: const {
        0: pw.Alignment.center,
        3: pw.Alignment.center,
        5: pw.Alignment.centerRight,
        6: pw.Alignment.centerRight,
        7: pw.Alignment.centerRight,
      },
      columnWidths: const {
        0: pw.FlexColumnWidth(0.58),
        1: pw.FlexColumnWidth(0.85),
        2: pw.FlexColumnWidth(1.55),
        3: pw.FlexColumnWidth(0.55),
        4: pw.FlexColumnWidth(0.75),
        5: pw.FlexColumnWidth(0.85),
        6: pw.FlexColumnWidth(0.8),
        7: pw.FlexColumnWidth(0.85),
      },
    );
  }

  String _coverage(GirviPaymentModel payment) {
    final from = payment.interestFromDate;
    final to = payment.interestToDate;
    if (from != null && to != null) {
      return '${_date(from)} to ${_date(to)}';
    }

    final months = payment.monthsCovered ?? 0;
    if (months > 0) return '$months month${months == 1 ? '' : 's'} covered';
    return '';
  }

  String _money(double value) =>
      'Rs ${GirviPaymentRecordPdfService._moneyFormat.format(value)}';

  String _date(DateTime? value) {
    if (value == null) return '-';
    return GirviPaymentRecordPdfService._dateFormat.format(value);
  }

  String _dateTime(DateTime? value) {
    if (value == null) return '-';
    return GirviPaymentRecordPdfService._dateTimeFormat.format(value);
  }

  String _weight(double value) => '${value.toStringAsFixed(2)} g';

  String _emptyFallback(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return '-';
    return trimmed;
  }
}
