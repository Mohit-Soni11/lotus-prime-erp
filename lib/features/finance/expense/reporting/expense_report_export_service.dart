import 'dart:io';

import 'package:file_picker/file_picker.dart';

import 'expense_report_document.dart';
import 'expense_report_excel_builder.dart';
import 'expense_report_pdf_builder.dart';

enum ExpenseExportFormat { pdf, excel }

class ExpenseReportExportService {
  const ExpenseReportExportService._();

  static Future<String?> save(
      ExpenseReportDocument report, ExpenseExportFormat format) async {
    final extension = format == ExpenseExportFormat.pdf ? 'pdf' : 'xlsx';
    final snapshot = report.snapshot;
    final period = snapshot.periodLabel
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final baseName = [
      'Lotus-Expense',
      snapshot.kind.name,
      period,
      snapshot.scope?.name ?? 'all',
    ].join('-');
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save ${snapshot.title} as ${extension.toUpperCase()}',
      fileName: '$baseName.$extension',
      type: FileType.custom,
      allowedExtensions: [extension],
      lockParentWindow: true,
    );
    if (path == null) return null;
    final target =
        path.toLowerCase().endsWith('.$extension') ? path : '$path.$extension';
    final bytes = format == ExpenseExportFormat.pdf
        ? await ExpenseReportPdfBuilder.build(report)
        : ExpenseReportExcelBuilder.build(report);
    await File(target).writeAsBytes(bytes, flush: true);
    return target;
  }
}
