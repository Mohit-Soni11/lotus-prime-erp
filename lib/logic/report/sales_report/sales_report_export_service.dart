import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../models/reports/sales_report/sales_report_models.dart';
import '../../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'export/sales_report_csv_builder.dart';
import 'export/sales_report_excel_builder.dart';
import 'export/sales_report_export_formatters.dart';
import 'export/sales_report_pdf_builder.dart';
part 'sales_report_export_file_output.dart';
part 'export/sales_report_export_action.dart';

class SalesReportExportService {
  SalesReportExportService._();

  static Future<String?> exportCsv(SalesReportSnapshot snapshot) {
    return exportCompleteCsv(snapshot);
  }

  static Future<String?> exportCompleteCsv(
    SalesReportSnapshot snapshot, {
    String? filePrefix,
  }) {
    return _saveCsv(
      dialogTitle: 'Download Complete Sales Report',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-report',
        'csv',
      ),
      contents: SalesReportCsvBuilder.buildComplete(snapshot),
    );
  }

  static Future<String?> exportMetalCompleteCsv(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    String? filePrefix,
  }) {
    return _saveCsv(
      dialogTitle: 'Download $metalTitle Sales Ledger',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ??
            '${SalesReportExportFormatters.filePart(metalTitle)}-sales-ledger',
        'csv',
      ),
      contents: SalesReportCsvBuilder.buildMetalComplete(
        snapshot,
        metalTitle: metalTitle,
      ),
    );
  }

  static Future<Uint8List> buildCompletePreviewPdfBytes(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Sales Report',
  }) async {
    final identity = await _loadIdentity();
    return buildCompletePdfBytes(
      snapshot,
      reportTitle: reportTitle,
      identity: identity,
    );
  }

  static Future<Uint8List> buildGstLiabilityPreviewPdfBytes(
    SalesReportSnapshot snapshot,
  ) async {
    final identity = await _loadIdentity();
    return buildGstLiabilityPdfBytes(snapshot, identity: identity);
  }

  static Future<Uint8List> buildMetalCompletePreviewPdfBytes(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
  }) async {
    final identity = await _loadIdentity();
    return buildMetalCompletePdfBytes(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
  }

  static Future<Uint8List> buildGradeWisePreviewPdfBytes(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
  }) async {
    final identity = await _loadIdentity();
    return buildGradeWisePdfBytes(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
  }

  static Future<Uint8List> buildInvoiceLedgerPreviewPdfBytes(
    SalesReportSnapshot snapshot, {
    List<SalesReportInvoiceRow>? invoices,
    List<SalesReportItemRow>? items,
    String reportTitle = 'Invoice Ledger',
  }) async {
    final identity = await _loadIdentity();
    final scopedSnapshot = _copySnapshot(
      snapshot,
      invoices: invoices,
      items: items,
    );
    return buildInvoiceLedgerPdfBytes(
      scopedSnapshot,
      reportTitle: reportTitle,
      identity: identity,
    );
  }

  static Future<Uint8List> buildItemLedgerPreviewPdfBytes(
    SalesReportSnapshot snapshot, {
    List<SalesReportItemRow>? items,
    String reportTitle = 'Item Ledger',
  }) async {
    final identity = await _loadIdentity();
    final scopedSnapshot = _copySnapshot(
      snapshot,
      items: items,
    );
    return buildItemLedgerPdfBytes(
      scopedSnapshot,
      reportTitle: reportTitle,
      identity: identity,
    );
  }

  static Future<String?> exportCompleteExcel(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Sales Report',
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final bytes = SalesReportExcelBuilder.buildComplete(
      snapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
    return _saveBytes(
      dialogTitle: 'Download $reportTitle Excel',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-report',
        'xlsx',
      ),
      bytes: bytes,
      extension: 'xlsx',
    );
  }

  static Future<String?> exportMetalCompleteExcel(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final bytes = SalesReportExcelBuilder.buildMetalComplete(
      snapshot,
      identity: identity,
      metalTitle: metalTitle,
    );
    return _saveBytes(
      dialogTitle: 'Download $metalTitle Sales Ledger Excel',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ??
            '${SalesReportExportFormatters.filePart(metalTitle)}-sales-ledger',
        'xlsx',
      ),
      bytes: bytes,
      extension: 'xlsx',
    );
  }

  static Future<String?> exportInvoiceLedgerCsv(
    SalesReportSnapshot snapshot, {
    List<SalesReportInvoiceRow>? invoices,
    List<SalesReportItemRow>? items,
    String? filePrefix,
  }) {
    return _saveCsv(
      dialogTitle: 'Download Invoice Ledger',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-invoice-ledger',
        'csv',
      ),
      contents: SalesReportCsvBuilder.buildInvoiceLedger(
        invoices ?? snapshot.invoices,
        items ?? snapshot.items,
      ),
    );
  }

  static Future<String?> exportInvoiceLedgerPdf(
    SalesReportSnapshot snapshot, {
    List<SalesReportInvoiceRow>? invoices,
    List<SalesReportItemRow>? items,
    String reportTitle = 'Invoice Ledger',
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final scopedSnapshot = _copySnapshot(
      snapshot,
      invoices: invoices,
      items: items,
    );
    final bytes = await buildInvoiceLedgerPdfBytes(
      scopedSnapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
    return _savePdf(
      dialogTitle: 'Download $reportTitle PDF',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-invoice-ledger',
        'pdf',
      ),
      bytes: bytes,
    );
  }

  static Future<String?> exportItemLedgerCsv(
    SalesReportSnapshot snapshot, {
    List<SalesReportItemRow>? items,
    String? filePrefix,
  }) {
    return _saveCsv(
      dialogTitle: 'Download Item Ledger',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-item-ledger',
        'csv',
      ),
      contents: SalesReportCsvBuilder.buildItemLedger(items ?? snapshot.items),
    );
  }

  static Future<String?> exportItemLedgerPdf(
    SalesReportSnapshot snapshot, {
    List<SalesReportItemRow>? items,
    String reportTitle = 'Item Ledger',
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final scopedSnapshot = _copySnapshot(
      snapshot,
      items: items,
    );
    final bytes = await buildItemLedgerPdfBytes(
      scopedSnapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
    return _savePdf(
      dialogTitle: 'Download $reportTitle PDF',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-item-ledger',
        'pdf',
      ),
      bytes: bytes,
    );
  }

  static Future<String?> exportCompletePdf(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Sales Report',
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final bytes = await buildCompletePdfBytes(
      snapshot,
      reportTitle: reportTitle,
      identity: identity,
    );
    return _savePdf(
      dialogTitle: 'Download $reportTitle PDF',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ?? 'sales-report',
        'pdf',
      ),
      bytes: bytes,
    );
  }

  static Future<String?> exportMetalCompletePdf(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    String? filePrefix,
  }) async {
    final identity = await _loadIdentity();
    final bytes = await buildMetalCompletePdfBytes(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
    return _savePdf(
      dialogTitle: 'Download $metalTitle Sales Ledger PDF',
      fileName: _fileName(
        snapshot.filter,
        filePrefix ??
            '${SalesReportExportFormatters.filePart(metalTitle)}-sales-ledger',
        'pdf',
      ),
      bytes: bytes,
    );
  }

  static Future<String?> exportGstLiabilityPdf(
    SalesReportSnapshot snapshot,
  ) async {
    final identity = await _loadIdentity();
    final bytes = await buildGstLiabilityPdfBytes(
      snapshot,
      identity: identity,
    );
    return _savePdf(
      dialogTitle: 'Download Sales Overview',
      fileName: _fileName(snapshot.filter, 'sales-overview', 'pdf'),
      bytes: bytes,
    );
  }

  static Future<String?> exportGradeWisePdf(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
  }) async {
    final identity = await _loadIdentity();
    final bytes = await buildGradeWisePdfBytes(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
    return _savePdf(
      dialogTitle: 'Download $metalTitle Grade-wise Sales Report',
      fileName: _fileName(
        snapshot.filter,
        '${SalesReportExportFormatters.filePart(metalTitle)}-grade-sales-report',
        'pdf',
      ),
      bytes: bytes,
    );
  }

  @visibleForTesting
  static String buildCompleteCsvForTest(SalesReportSnapshot snapshot) {
    return SalesReportCsvBuilder.buildComplete(snapshot);
  }

  @visibleForTesting
  static String buildMetalCompleteCsvForTest(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
  }) {
    return SalesReportCsvBuilder.buildMetalComplete(
      snapshot,
      metalTitle: metalTitle,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildCompletePdfBytes(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Sales Report',
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildComplete(
      snapshot,
      reportTitle: reportTitle,
      identity: identity,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildGstLiabilityPdfBytes(
    SalesReportSnapshot snapshot, {
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildGstLiability(
      snapshot,
      identity: identity,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildMetalCompletePdfBytes(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildMetalComplete(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildGradeWisePdfBytes(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildGradeWise(
      snapshot,
      metalTitle: metalTitle,
      identity: identity,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildInvoiceLedgerPdfBytes(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Invoice Ledger',
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildInvoiceLedger(
      snapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
  }

  @visibleForTesting
  static Future<Uint8List> buildItemLedgerPdfBytes(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Item Ledger',
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportPdfBuilder.buildItemLedger(
      snapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
  }

  @visibleForTesting
  static Uint8List buildCompleteExcelBytes(
    SalesReportSnapshot snapshot, {
    String reportTitle = 'Sales Report',
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportExcelBuilder.buildComplete(
      snapshot,
      identity: identity,
      reportTitle: reportTitle,
    );
  }

  @visibleForTesting
  static Uint8List buildMetalCompleteExcelBytes(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    SalesReportExportIdentity identity = SalesReportExportIdentity.fallback,
  }) {
    return SalesReportExcelBuilder.buildMetalComplete(
      snapshot,
      identity: identity,
      metalTitle: metalTitle,
    );
  }

  @visibleForTesting
  static String buildFileNameForTest(
    SalesReportFilter filter,
    String prefix,
    String extension,
  ) {
    return _fileName(filter, prefix, extension);
  }
}
