import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_report_document.dart';

class ExpenseReportPdfBuilder {
  const ExpenseReportPdfBuilder._();

  static Future<Uint8List> build(ExpenseReportDocument report) async {
    final snapshot = report.snapshot;
    final pdf =
        pw.Document(title: '${snapshot.title} - ${snapshot.periodLabel}');
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 1000,
      margin: const pw.EdgeInsets.all(28),
      theme: await LotusPdfTheme.reportTheme(),
      header: (_) => pw.Column(children: [
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('LOTUS ERP',
              style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#A66C00'))),
          pw.Text('${snapshot.periodLabel}  |  ${snapshot.scopeLabel}',
              style: const pw.TextStyle(fontSize: 9)),
        ]),
        pw.Divider(color: PdfColor.fromHex('#D9C8A5')),
      ]),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8)),
      ),
      build: (_) => [
        pw.Text(snapshot.title,
            style: pw.TextStyle(fontSize: 19, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
            'Period: ${snapshot.periodLabel}    Scope: ${snapshot.scopeLabel}'),
        pw.SizedBox(height: 16),
        for (final table in report.tables) ...[
          pw.Text(table.title,
              style:
                  pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: table.columns,
            data: table.rows.isEmpty
                ? [List.filled(table.columns.length, 'No records')]
                : table.rows
                    .map((row) => row.map(_display).toList(growable: false))
                    .toList(growable: false),
            headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold),
            headerDecoration:
                pw.BoxDecoration(color: PdfColor.fromHex('#172238')),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            cellAlignments: {
              for (var index = 0; index < table.columns.length; index++)
                if (table.columns[index] == 'Amount' ||
                    table.columns[index] == 'Total' ||
                    table.columns[index] == 'Cash' ||
                    table.columns[index] == 'UPI' ||
                    table.columns[index] == 'Bank Transfer' ||
                    table.columns[index] == 'Other')
                  index: pw.Alignment.centerRight,
            },
            oddRowDecoration:
                pw.BoxDecoration(color: PdfColor.fromHex('#FAF6EF')),
            border: pw.TableBorder.all(
                color: PdfColor.fromHex('#E6DDCE'), width: 0.4),
          ),
          pw.SizedBox(height: 15),
        ],
      ],
    ));
    return pdf.save();
  }

  static String _display(Object value) =>
      value is double ? ExpenseModel.formatAmount(value) : value.toString();
}
