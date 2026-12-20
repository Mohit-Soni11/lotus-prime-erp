import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../domain/services/pos_payment_labels.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../services/pos_invoice_scope_service.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_policy_copy.dart';
import 'pos_invoice_quantity_text.dart';
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_shop_header_details.dart';
import 'pos_invoice_tax_display_policy.dart';
part 'classic/classic_header.dart';
part 'classic/classic_items.dart';
part 'classic/classic_summary.dart';
part 'classic/classic_formatting.dart';

class PosLotusClassicInvoicePdfLayout {
  static final _dateFormat = DateFormat('dd MMM yyyy');

  static const _navy = PdfColor.fromInt(0xFF172437);
  static const _gold = PdfColor.fromInt(0xFFC89421);
  static const _goldLight = PdfColor.fromInt(0xFFFBF6E9);
  static const _ink = PdfColor.fromInt(0xFF111827);
  static const _line = PdfColor.fromInt(0xFFD8DEE8);
  static const _surface = PdfColor.fromInt(0xFFF6F8FB);
  static const _success = PdfColor.fromInt(0xFF166534);
  static const _danger = PdfColor.fromInt(0xFFB91C1C);

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosLotusClassicInvoicePdfLayout({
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
      children: [
        _header(invoice),
        pw.SizedBox(height: 10),
        _customerAndAmountPanel(invoice),
        pw.SizedBox(height: 10),
        _sectionHeading(
          number: '01',
          title: 'ITEM DETAILS',
          subtitle: '',
        ),
        pw.SizedBox(height: 8),
        _saleItemSections(invoice),
        if (_visibleTradeInItems(invoice).isNotEmpty) ...[
          pw.SizedBox(height: 8),
          _sectionHeading(
            number: '02',
            title: 'CUSTOMER METAL SETTLEMENT',
            subtitle: 'Customer metal adjustment recorded against this invoice',
          ),
          pw.SizedBox(height: 8),
          _tradeInTable(invoice),
        ],
        pw.SizedBox(height: 10),
        suppressPaymentSettlement
            ? _totalsBlock(invoice)
            : _totalsAndPayment(invoice),
        pw.SizedBox(height: 10),
        if (includePolicyBlock) ...[
          _policyBlock(invoice),
          ..._shopPrintSocialSection(invoice),
        ],
        pw.Spacer(),
        _footer(invoice),
      ],
    );
  }

  List<pw.Widget> _shopPrintSocialSection(PosInvoiceModel invoice) {
    final section = PosInvoiceShopPrintBlocks.socialSection(
      invoice,
      textRenderer: textRenderer,
      borderColor: _line,
      accentColor: _gold,
    );
    if (section == null) return const [];
    return [section, pw.SizedBox(height: 8)];
  }
}
