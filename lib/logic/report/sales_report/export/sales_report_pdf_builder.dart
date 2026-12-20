import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';
import '../../../../models/reports/sales_report/sales_report_models.dart';
import 'sales_report_export_formatters.dart';

part 'sales_report_pdf_models.dart';
part 'pdf/report_layout.dart';
part 'pdf/metal_report.dart';
part 'pdf/sales_rows.dart';
part 'pdf/metal_rows.dart';
part 'pdf/settlement_rows.dart';
part 'pdf/amounts.dart';

class SalesReportPdfBuilder {
  SalesReportPdfBuilder._();

  static const PdfColor _black = PdfColors.black;
  static const PdfColor _dark = PdfColors.black;
  static const PdfColor _gold = PdfColor.fromInt(0xFFF2C94C);
  static const PdfColor _softGold = PdfColor.fromInt(0xFFFFF6D8);
  static const PdfColor _paper = PdfColor.fromInt(0xFFFFFCF4);
  static const PdfColor _white = PdfColors.white;

  static Future<Uint8List> buildComplete(
    SalesReportSnapshot snapshot, {
    required String reportTitle,
    required SalesReportExportIdentity identity,
  }) async {
    final document = pw.Document(
      title:
          '$reportTitle - ${SalesReportExportFormatters.periodLabel(snapshot.filter)}',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => _completeReportWidgets(
          reportTitle: reportTitle,
          snapshot: snapshot,
          identity: identity,
        ),
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildGstLiability(
    SalesReportSnapshot snapshot, {
    required SalesReportExportIdentity identity,
  }) async {
    final document = pw.Document(
      title:
          'Sales Overview - ${SalesReportExportFormatters.periodLabel(snapshot.filter)}',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => [
          _pdfHeader('Sales Overview', snapshot.filter, identity),
          pw.SizedBox(height: 16),
          _pdfSection(
            'Sales Overview',
            const ['Metric', 'Value'],
            SalesReportExportFormatters.gstLiabilityRows(snapshot.gstLiability),
          ),
          pw.SizedBox(height: 16),
          _pdfSection(
            'Invoice Tax Audit',
            const [
              'Invoice',
              'Date',
              'Customer',
              'Type',
              'Taxable',
              'GST',
              'Final',
            ],
            snapshot.invoices
                .map(
                  (invoice) => [
                    invoice.billNo,
                    SalesReportExportFormatters.date(invoice.billDate),
                    invoice.customerName,
                    invoice.isGst ? 'GST BILL' : 'NORMAL',
                    SalesReportExportFormatters.money(invoice.taxableAmount),
                    SalesReportExportFormatters.money(invoice.gstAmount),
                    SalesReportExportFormatters.money(invoice.finalAmount),
                  ],
                )
                .toList(growable: false),
          ),
        ],
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildMetalComplete(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    required SalesReportExportIdentity identity,
  }) async {
    final document = pw.Document(
      title:
          '$metalTitle Sales Report - ${SalesReportExportFormatters.periodLabel(snapshot.filter)}',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => _metalCompleteReportWidgets(
          metalTitle: metalTitle,
          snapshot: snapshot,
          identity: identity,
        ),
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildInvoiceLedger(
    SalesReportSnapshot snapshot, {
    required SalesReportExportIdentity identity,
    String reportTitle = 'Invoice Ledger',
  }) async {
    final document = pw.Document(
      title:
          '$reportTitle - ${SalesReportExportFormatters.periodLabel(snapshot.filter)}',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => [
          _pdfHeader(reportTitle, snapshot.filter, identity),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Invoice Register',
            const [
              'S.No',
              'Invoice',
              'Date/Time',
              'Status',
              'Customer',
              'Mobile',
              'GSTIN',
              'B2B/B2C',
              'Place',
              'Bill Status',
            ],
            _invoiceIdentityRegisterRows(snapshot.invoices),
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Invoice Tax Register',
            const [
              'S.No',
              'Invoice',
              'Gross',
              'Discount',
              'Taxable',
              'CGST',
              'SGST',
              'IGST',
              'Round',
              'Invoice Total',
            ],
            _invoiceTaxRegisterRows(snapshot.invoices),
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Payment Collection Register',
            const [
              'S.No',
              'Invoice',
              'Date/Time',
              'Customer',
              'Mobile',
              'Invoice Total',
              'Cash',
              'UPI',
              'Card',
              'Bank',
              'Paid',
              'Due',
              'Payment Status',
            ],
            _paymentCollectionRows(snapshot.invoices),
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Payment Adjustment Register',
            const [
              'S.No',
              'Invoice',
              'Advance',
              'Old Gold Adj.',
              'Return/Credit',
              'Bill Status',
            ],
            _paymentAdjustmentRows(snapshot.invoices),
          ),
        ],
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildItemLedger(
    SalesReportSnapshot snapshot, {
    required SalesReportExportIdentity identity,
    String reportTitle = 'Item Ledger',
  }) async {
    final document = pw.Document(
      title:
          '$reportTitle - ${SalesReportExportFormatters.periodLabel(snapshot.filter)}',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(22),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => [
          _pdfHeader(reportTitle, snapshot.filter, identity),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Item Ledger',
            const [
              'S.No',
              'Invoice',
              'Date',
              'Customer',
              'Type',
              'Metal',
              'Item',
              'HUID',
              'Purity',
              'Pcs',
            ],
            _itemIdentityRows(snapshot.items),
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            'Item Weight & Amount Ledger',
            const [
              'S.No',
              'Invoice',
              'Metal',
              'Item',
              'Gross',
              'Less',
              'Net',
              'Rate',
              'Making',
              'Total',
            ],
            _itemAmountRows(snapshot.items),
          ),
        ],
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildGradeWise(
    SalesReportSnapshot snapshot, {
    required String metalTitle,
    required SalesReportExportIdentity identity,
  }) async {
    final document = pw.Document(
      title: '$metalTitle Grade-wise Sales Report',
      author: identity.shopName,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        theme: await LotusPdfTheme.reportTheme(),
        footer: _pdfFooter,
        build: (_) => [
          _pdfHeader(
            '$metalTitle Grade-wise Sales Report',
            snapshot.filter,
            identity,
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            '$metalTitle Grade Summary',
            const [
              'Grade',
              'Invoices',
              'Items',
              'Pcs',
              'Gross Wt',
              'Net Wt',
              'Making',
              'Sales',
            ],
            SalesReportExportFormatters.gradeRows(snapshot.items),
          ),
          pw.SizedBox(height: 14),
          _pdfSection(
            '$metalTitle Item Ledger',
            const [
              'S.No',
              'Invoice',
              'Customer',
              'Item',
              'HUID',
              'Grade',
              'Pcs',
              'Gross',
              'Net',
              'Rate',
              'Total',
            ],
            _gradeItemRows(snapshot.items),
          ),
        ],
      ),
    );

    return document.save();
  }
}
