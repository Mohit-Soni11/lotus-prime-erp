import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../services/pos_invoice_scope_service.dart';
import 'pos_invoice_details.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_policy_copy.dart';
import 'pos_invoice_quantity_text.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_tax_display_policy.dart';
import 'standard/standard_invoice_footer.dart';
part 'signature/signature_header.dart';
part 'signature/signature_items.dart';
part 'signature/signature_policy.dart';
part 'signature/signature_metadata.dart';
part 'signature/signature_icons.dart';
part 'signature/signature_components.dart';
part 'signature/signature_formatting.dart';

class PosLotusSignatureInvoicePdfLayout {
  static final _dateFormat = DateFormat('dd MMM yyyy');

  static const _gold = PdfColor(0.72, 0.47, 0.10);
  static const _softGold = PdfColor(0.98, 0.95, 0.88);
  static const _ink = PdfColors.black;
  static const _line = PdfColor(0.76, 0.67, 0.53);
  static const _danger = PosInvoiceDetails.dueRed;
  static const _policyEnglishFontSize = 12.6;
  static const _policyHindiFontSize = 12.0;
  static const _footerMessageFontSize = 10.8;
  static const _footerMessageMaxWidth = 360.0;
  static const _policyPageShopNameMaxWidth = 220.0;

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final Map<String, pw.MemoryImage> policyIconImages;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosLotusSignatureInvoicePdfLayout({
    required this.scopeService,
    required this.metalPrintSettings,
    this.policyIconImages = const {},
    this.suppressPaymentSettlement = false,
    this.textRenderer,
  });

  pw.Widget build(
    PosInvoiceModel invoice, {
    bool includePolicyBlock = true,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(14, 16, 14, 12),
      decoration: frame,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children:
            buildSections(invoice, includePolicyBlock: includePolicyBlock),
      ),
    );
  }

  static final frame = pw.BoxDecoration(
    border: pw.Border.all(color: _gold, width: .9),
    borderRadius: pw.BorderRadius.circular(8),
  );

  List<pw.Widget> buildSections(PosInvoiceModel invoice,
          {bool includePolicyBlock = false}) =>
      [
        _header(invoice),
        pw.SizedBox(height: 9),
        _customerAndInvoiceDetails(invoice),
        pw.SizedBox(height: 9),
        ..._saleItemSections(invoice),
        if (_visibleTradeInItems(invoice).isNotEmpty) ...[
          pw.SizedBox(height: 10),
          _tradeInSection(invoice),
        ],
        pw.SizedBox(height: 9),
        suppressPaymentSettlement
            ? _amountSummary(invoice)
            : _paymentAndTotals(invoice),
        if (includePolicyBlock) ...[
          if (_policyLines(invoice).isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _policyPreview(invoice),
          ],
          ..._shopPrintSocialSection(invoice),
        ],
        pw.SizedBox(height: 9),
        LotusStandardInvoiceFooter.forInvoice(
            invoice, scopeService.collectMetals(invoice).map(_configFor),
            textRenderer: textRenderer),
      ];

  List<pw.Widget> _shopPrintSocialSection(PosInvoiceModel invoice) {
    final section = PosInvoiceShopPrintBlocks.socialSection(
      invoice,
      textRenderer: textRenderer,
      borderColor: _line,
      accentColor: _gold,
    );
    if (section == null) return const [];
    return [section, pw.SizedBox(height: 10)];
  }

  void addPolicyPages(
    pw.Document doc,
    PosInvoiceModel invoice,
    PdfPageFormat pageFormat, {
    required bool includeDuplicateStamp,
  }) {
    final entries = _policyEntries(invoice);
    if (entries.isEmpty &&
        !PosInvoiceShopPrintBlocks.hasPrintableSocialSection(invoice)) {
      return;
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(24),
          buildBackground: includeDuplicateStamp
              ? (_) => pw.Center(child: _duplicateWatermark(fontSize: 60))
              : null,
        ),
        footer: (context) => _policyPageFooter(invoice, context),
        build: (_) => _policyPageContent(invoice, entries),
      ),
    );
  }
}
