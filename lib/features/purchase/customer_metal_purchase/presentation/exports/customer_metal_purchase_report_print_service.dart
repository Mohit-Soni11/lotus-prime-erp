import '../../domain/entities/melting_batch.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_models.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_entry.dart';

class CustomerMetalPurchaseReportPrintService {
  CustomerMetalPurchaseReportPrintService._();

  static Future<void> printReport({
    required String periodLabel,
    required CustomerMetalPurchaseDashboardSummary dashboard,
    required Map<CustomerMetalPurchaseMetal, CustomerMetalPurchaseMetalSummary>
        metalSummaries,
    required List<CustomerMetalPurchaseEntry> entries,
    List<MeltingBatch> batches = const [],
    String ledgerDateLabel = 'Date',
    DateTime Function(CustomerMetalPurchaseEntry entry)? ledgerDateSelector,
    String? fileName,
  }) async {
    await Printing.layoutPdf(
      name: fileName ?? 'metal-purchase-report-${_periodSlug(periodLabel)}.pdf',
      format: PdfPageFormat.a4.landscape,
      onLayout: (format) => buildReportBytes(
        pageFormat: format,
        periodLabel: periodLabel,
        dashboard: dashboard,
        metalSummaries: metalSummaries,
        entries: entries,
        batches: batches,
        ledgerDateLabel: ledgerDateLabel,
        ledgerDateSelector: ledgerDateSelector,
      ),
    );
  }

  static Future<String?> saveReportPdf({
    required String periodLabel,
    required CustomerMetalPurchaseDashboardSummary dashboard,
    required Map<CustomerMetalPurchaseMetal, CustomerMetalPurchaseMetalSummary>
        metalSummaries,
    required List<CustomerMetalPurchaseEntry> entries,
    List<MeltingBatch> batches = const [],
    String ledgerDateLabel = 'Date',
    DateTime Function(CustomerMetalPurchaseEntry entry)? ledgerDateSelector,
    String? fileName,
    String dialogTitle = 'Download Metal Purchase Report PDF',
  }) async {
    final outputFileName = _ensurePdfExtension(
      fileName ?? 'metal-purchase-report-${_periodSlug(periodLabel)}.pdf',
    );
    final bytes = await buildReportBytes(
      pageFormat: PdfPageFormat.a4.landscape,
      periodLabel: periodLabel,
      dashboard: dashboard,
      metalSummaries: metalSummaries,
      entries: entries,
      batches: batches,
      ledgerDateLabel: ledgerDateLabel,
      ledgerDateSelector: ledgerDateSelector,
    );

    final selectedPath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: outputFileName,
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      lockParentWindow: true,
    );
    if (selectedPath == null) {
      return null;
    }

    final exportPath = _ensurePdfExtension(selectedPath);
    final file = File(exportPath);
    final parent = file.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }

    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static Future<Uint8List> buildReportBytes({
    required PdfPageFormat pageFormat,
    required String periodLabel,
    required CustomerMetalPurchaseDashboardSummary dashboard,
    required Map<CustomerMetalPurchaseMetal, CustomerMetalPurchaseMetalSummary>
        metalSummaries,
    required List<CustomerMetalPurchaseEntry> entries,
    List<MeltingBatch> batches = const [],
    String ledgerDateLabel = 'Date',
    DateTime Function(CustomerMetalPurchaseEntry entry)? ledgerDateSelector,
  }) async {
    final document = pw.Document(
      title: 'Metal Purchase Report',
      author: 'Lotus ERP',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _header(periodLabel),
          pw.SizedBox(height: 12),
          _dashboard(dashboard),
          pw.SizedBox(height: 12),
          _metalSummary(metalSummaries),
          pw.SizedBox(height: 14),
          if (batches.isNotEmpty) ...[
            _sectionTitle('Melting batches and recovered stock (grams)'),
            _meltingTable(batches),
            pw.SizedBox(height: 14),
          ],
          _ledger(
            entries,
            dateLabel: ledgerDateLabel,
            dateSelector: ledgerDateSelector,
          ),
        ],
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
      ),
    );

    return document.save();
  }

  static pw.Widget _header(String periodLabel) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Metal Purchase Report',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              periodLabel,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
        pw.Text(
          DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ],
    );
  }

  static pw.Widget _dashboard(CustomerMetalPurchaseDashboardSummary summary) {
    final metrics = [
      ['Purchase Value', _amount(summary.amount)],
      ['Paid', _amount(summary.paidAmount)],
      ['Pending', _amount(summary.pendingAmount)],
      ['Fine Weight', _weight(summary.fineWeight)],
      ['Vouchers', summary.voucherCount.toString()],
      ['Sellers', summary.customerCount.toString()],
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            for (final metric in metrics)
              pw.Padding(
                padding: const pw.EdgeInsets.all(7),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      metric.first,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      metric.last,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _metalSummary(
    Map<CustomerMetalPurchaseMetal, CustomerMetalPurchaseMetalSummary>
        summaries,
  ) {
    final rows = summaries.entries.where((entry) => entry.value.hasBusiness);
    if (rows.isEmpty) {
      return pw.SizedBox();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Metal Summary'),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          headerStyle:
              pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 8),
          cellPadding: const pw.EdgeInsets.all(5),
          headers: const [
            'Metal',
            'Net Wt',
            'Fine Wt',
            'Value',
            'Paid',
            'Pending',
            'Lines',
            'Sellers',
          ],
          data: [
            for (final entry in rows)
              [
                entry.key.label,
                _weight(entry.value.netWeight),
                _weight(entry.value.fineWeight),
                _amount(entry.value.amount),
                _amount(entry.value.paidAmount),
                _amount(entry.value.pendingAmount),
                entry.value.entryCount.toString(),
                entry.value.customerCount.toString(),
              ],
          ],
        ),
      ],
    );
  }

  static pw.Widget _meltingTable(List<MeltingBatch> batches) {
    String grams(int? mg) => mg == null ? '-' : (mg / 1000).toStringAsFixed(3);
    return pw.TableHelper.fromTextArray(
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.45),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
        headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        cellStyle: const pw.TextStyle(fontSize: 8),
        cellPadding: const pw.EdgeInsets.all(4),
        headers: [
          'Batch',
          'Metal',
          'Status',
          'Sent net',
          'Expected fine',
          'Received',
          'Purity %',
          'Fine out',
          'Wt. loss',
          'Fine loss / gain',
          'Raw lot'
        ],
        data: [
          for (final b in batches)
            [
              b.number,
              b.metal,
              b.stage.label,
              grams(b.inputMg),
              b.expectedFineMg == null ? 'Unknown' : grams(b.expectedFineMg),
              grams(b.receivedMg),
              b.purityMilliPercent == null ? '-' : grams(b.purityMilliPercent),
              grams(b.recoveredFineMg),
              grams(b.weightLossMg),
              b.receivedMg == null
                  ? '-'
                  : b.fineLossMg == null
                      ? 'Unknown'
                      : b.fineLossMg! < 0
                          ? 'Gain ${grams(-b.fineLossMg!)}'
                          : 'Loss ${grams(b.fineLossMg)}',
              b.lotNumber ?? '-'
            ]
        ]);
  }

  static pw.Widget _ledger(
    List<CustomerMetalPurchaseEntry> entries, {
    required String dateLabel,
    DateTime Function(CustomerMetalPurchaseEntry entry)? dateSelector,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle(dateLabel == 'Checkout Date'
            ? 'Checkout Ledger'
            : 'Purchase Ledger'),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.45),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          headerStyle:
              pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 7),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 4,
          ),
          headers: [
            'S.No',
            'Seller',
            'Voucher',
            dateLabel,
            'Source',
            'Metal',
            'Net',
            'Purity',
            'Fine',
            'Value',
            'Paid',
            'Pending',
            'Metal Status',
            'Payout',
            'Photo',
          ],
          data: [
            for (var index = 0; index < entries.length; index++)
              [
                '${index + 1}',
                entries[index].customerName,
                entries[index].referenceNo,
                DateFormat('dd MMM yyyy').format(
                  dateSelector?.call(entries[index]) ?? entries[index].date,
                ),
                entries[index].displaySourceLabel,
                entries[index].metalType,
                _weight(entries[index].netWeight),
                _purity(entries[index].purity),
                _weight(entries[index].fineWeight),
                _amount(entries[index].amount),
                _amount(entries[index].paidAmount),
                _amount(entries[index].pendingAmount),
                [
                  entries[index].metalFlowStatusLabel,
                  if (entries[index].meltingBatchNo != null)
                    entries[index].meltingBatchNo!
                ].join('\n'),
                entries[index].payoutStatusLabel,
                entries[index].hasSellerPhoto ? 'Yes' : 'No',
              ],
          ],
        ),
      ],
    );
  }

  static pw.Widget _sectionTitle(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        value,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static String _amount(double value) {
    return 'Rs. ${NumberFormat('#,##,##0.00', 'en_IN').format(value)}';
  }

  static String _weight(double value) {
    return '${value.toStringAsFixed(3)} g';
  }

  static String _purity(double value) {
    return '${value.toStringAsFixed(2)}%';
  }

  static String _periodSlug(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  static String _ensurePdfExtension(String value) {
    return value.toLowerCase().endsWith('.pdf') ? value : '$value.pdf';
  }
}
