import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';
import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../print_templates/application/standard/lotus_standard_header_primitives.dart';
import '../../domain/services/pos_payment_labels.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../services/pos_invoice_scope_service.dart';
import 'pos_invoice_details.dart';
import 'economy_invoice_style.dart';
import 'pos_invoice_policy_style.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_policy_copy.dart';
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_sale_table.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_statement.dart';
import 'pos_invoice_tax_display_policy.dart';
import 'standard/standard_invoice_footer.dart';
import 'standard/standard_items.dart';

part 'classic/classic_header.dart';
part 'classic/classic_items.dart';
part 'classic/classic_summary.dart';
part 'classic/classic_formatting.dart';

abstract class PosJewelleryInvoicePdfLayout {
  bool get isEconomy;
  static final _dateFormat = DateFormat('dd MMM yyyy');

  static const _navy = PdfColor.fromInt(0xFF172437);
  static const _gold = PdfColor.fromInt(0xFFC89421);
  static const _tableHeader = PdfColor.fromInt(0xFFFBF7EC);
  static const _tableInk = PdfColor.fromInt(0xFF536071);
  static const _ink = PdfColor.fromInt(0xFF111827);
  static const _line = PdfColor.fromInt(0xFFD8DEE8);
  static const _surface = PdfColor.fromInt(0xFFF6F8FB);

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosJewelleryInvoicePdfLayout({
    required this.scopeService,
    required this.metalPrintSettings,
    this.suppressPaymentSettlement = false,
    this.textRenderer,
  });

  pw.Widget build(
    PosInvoiceModel invoice, {
    bool includePolicyBlock = true,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: buildSections(invoice, includePolicyBlock: includePolicyBlock),
    );
  }

  List<pw.Widget> buildSections(PosInvoiceModel invoice,
      {bool? includePolicyBlock}) {
    return [
      _header(invoice),
      pw.SizedBox(height: 10),
      PosInvoiceDetails.build(
        invoice,
        dateFormat: _dateFormat,
        style: isEconomy
            ? InvoiceDetailsStyle.economy
            : InvoiceDetailsStyle.standard,
        paymentStatus:
            suppressPaymentSettlement ? null : _paymentStatusLabel(invoice),
      ),
      pw.SizedBox(height: 11),
      if (invoice.saleItems.isEmpty) ...[
        _emptyPanel('No sale items recorded.'),
        pw.SizedBox(height: 11),
      ] else
        for (final group in PosInvoiceSaleTable.forInvoice(invoice,
            scopeService.collectMetals(invoice), metalPrintSettings)) ...[
          if (isEconomy)
            EconomyInvoiceStyle.heading(group.title, extend: true)
          else
            _classicMetalTitle(group.title),
          pw.SizedBox(height: 6),
          _saleTable(group),
          pw.SizedBox(height: 11),
        ],
      if (_visibleTradeInItems(invoice).isNotEmpty) ...[
        if (isEconomy)
          EconomyInvoiceStyle.heading('CUSTOMER METAL SETTLEMENT', extend: true)
        else
          StandardInvoiceItems.sectionTitle('CUSTOMER METAL SETTLEMENT'),
        pw.SizedBox(height: 4),
        _tradeInTable(invoice),
        pw.SizedBox(height: 11),
      ],
      _totalsAndPayment(invoice),
      pw.SizedBox(height: 9),
      if (includePolicyBlock ?? !isEconomy) ...[
        _policyBlock(invoice),
        ..._shopPrintSocialSection(invoice),
      ],
      LotusStandardInvoiceFooter.forInvoice(
          invoice, scopeService.collectMetals(invoice).map(_getMetalConfig),
          policyStyle: isEconomy
              ? InvoicePolicyStyle.economy
              : InvoicePolicyStyle.standard,
          textRenderer: textRenderer),
    ];
  }

  List<pw.Widget> _shopPrintSocialSection(PosInvoiceModel invoice) {
    final section = PosInvoiceShopPrintBlocks.socialSection(
      invoice,
      textRenderer: textRenderer,
      borderColor: _line,
      accentColor: isEconomy ? EconomyInvoiceStyle.accent : _gold,
    );
    if (section == null) return const [];
    return [section, pw.SizedBox(height: 8)];
  }
}
