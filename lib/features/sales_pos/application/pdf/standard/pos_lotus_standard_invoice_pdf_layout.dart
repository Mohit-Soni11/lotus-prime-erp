import 'dart:io';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../services/pos_invoice_scope_service.dart';
import '../pos_invoice_financial_breakdown.dart';
import '../pos_invoice_pdf_text_renderer.dart';
import '../pos_invoice_pdf_value_formatter.dart';
import '../pos_invoice_print_config.dart';
import '../pos_invoice_quantity_text.dart';
import '../pos_invoice_shop_print_blocks.dart';
import '../pos_invoice_tax_display_policy.dart';
import '../../../../print_templates/application/standard/lotus_standard_header_primitives.dart';
import 'package:lotus_erp/core/pdf/standard_amount_words.dart';
import 'standard_invoice_footer.dart';

part 'standard_header.dart';
part 'standard_items.dart';
part 'standard_bill_summary.dart';
part 'standard_settlement.dart';

class PosLotusStandardInvoicePdfLayout {
  static const _ink = PdfColors.black;
  static const _line = PdfColors.grey600;
  static const _softLine = PdfColors.grey300;
  static final _dateFormat = DateFormat('dd MMM yyyy');

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosLotusStandardInvoicePdfLayout({
    required this.scopeService,
    required this.metalPrintSettings,
    this.suppressPaymentSettlement = false,
    this.textRenderer,
  });

  List<pw.Widget> buildSections(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    final visibleTradeIn = invoice.tradeInItems
        .where((item) => _settings(item.metal).showExchangeBreakdown)
        .toList(growable: false);
    return [
      _header(invoice),
      pw.SizedBox(height: 10),
      _customerAndInvoiceDetails(invoice),
      pw.SizedBox(height: 11),
      for (final metal in metals) ...[
        if (invoice.saleItems.any((item) => item.metal == metal)) ...[
          _sectionTitle('${metal.displayName.toUpperCase()} JEWELLERY DETAILS'),
          pw.SizedBox(height: 4),
          _saleTable(invoice, metal),
          pw.SizedBox(height: 11),
        ],
      ],
      if (visibleTradeIn.isNotEmpty) ...[
        _sectionTitle('CUSTOMER METAL SETTLEMENT'),
        pw.SizedBox(height: 4),
        _tradeInTable(visibleTradeIn),
        pw.SizedBox(height: 11),
      ],
      _paymentAndSummary(invoice),
      pw.SizedBox(height: 9),
      _amountWords(invoice),
      pw.SizedBox(height: 14),
      _signatureAndFooter(invoice),
    ];
  }

  BillSettings _settings(MetalType metal) =>
      metalPrintSettings[metal] ?? BillSettings();

  bool _showGstBreakup(PosInvoiceModel invoice) => scopeService
      .collectMetals(invoice)
      .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
            invoice,
            _settings(metal),
          ));

  pw.Widget _sectionTitle(String title) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.only(bottom: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.7)),
        ),
        child: pw.Text(title,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
      );

  pw.Widget _panel(String title, List<pw.Widget> children) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _line, width: 0.7),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title,
                style: pw.TextStyle(
                    fontSize: 9, color: _ink, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 5),
            pw.Container(height: 0.6, color: _line),
            pw.SizedBox(height: 7),
            ...children,
          ],
        ),
      );

  pw.Widget _pair(String label, String value, {bool strong = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 6,
              child: pw.Text(label,
                  style: pw.TextStyle(
                      fontSize: strong ? 9.3 : 8.7,
                      color: _ink,
                      fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(width: 4),
            pw.Expanded(
              flex: 4,
              child: pw.Text(value,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                      fontSize: strong ? 9.3 : 8.7,
                      color: _ink,
                      fontWeight: pw.FontWeight.bold)),
            ),
          ],
        ),
      );

  String _amount(double value) =>
      '₹${PosInvoicePdfValueFormatter.amount(value)}';

  pw.MemoryImage? _image(String rawPath) {
    var path = rawPath.trim();
    if (path.isEmpty) return null;
    try {
      final uri = Uri.tryParse(path);
      if (uri != null && uri.isScheme('file')) path = uri.toFilePath();
      final file = File(path);
      return file.existsSync() ? pw.MemoryImage(file.readAsBytesSync()) : null;
    } catch (_) {
      return null;
    }
  }
}
