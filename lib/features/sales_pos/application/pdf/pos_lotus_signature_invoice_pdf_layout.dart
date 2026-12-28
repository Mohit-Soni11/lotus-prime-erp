import 'dart:io';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../print_templates/application/standard/lotus_standard_header_primitives.dart';
import '../services/pos_invoice_scope_service.dart';
import 'pos_invoice_details.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_policy_copy.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_sale_table.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_statement.dart';
import 'pos_invoice_tax_display_policy.dart';
import 'signature/signature_style.dart';
import 'standard/standard_invoice_footer.dart';

part 'signature/signature_header.dart';
part 'signature/signature_items.dart';
part 'signature/signature_components.dart';

class PosLotusSignatureInvoicePdfLayout {
  static final _dateFormat = DateFormat('dd MMM yyyy');
  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosLotusSignatureInvoicePdfLayout({
    required this.scopeService,
    required this.metalPrintSettings,
    this.suppressPaymentSettlement = false,
    this.textRenderer,
  });

  BillSettings _configFor(MetalType metal) =>
      metalPrintSettings[metal] ??
      BillSettings(showHsnCode: true, showMakingType: true);

  pw.Widget build(PosInvoiceModel invoice, {bool includePolicyBlock = true}) =>
      pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children:
              buildSections(invoice, includePolicyBlock: includePolicyBlock));

  List<pw.Widget> buildSections(PosInvoiceModel invoice,
      {bool includePolicyBlock = false, bool groupSettlement = false}) {
    final metals = scopeService.collectMetals(invoice);
    final trade = invoice.tradeInItems
        .where((item) => _configFor(item.metal).showExchangeBreakdown)
        .toList();
    final sales = PosInvoiceSaleTable.forInvoice(
        invoice, metals, {for (final m in metals) m: _configFor(m)}).toList();
    // Tighten padding before adding an extra sheet, without shrinking text.
    final compact = sales.length + (trade.isEmpty ? 0 : 1) >= 3 ||
        invoice.saleItems.length + trade.length >= 8;
    final social = includePolicyBlock
        ? PosInvoiceShopPrintBlocks.socialSection(invoice,
            textRenderer: textRenderer,
            borderColor: SignatureStyle.line,
            accentColor: SignatureStyle.bronze)
        : null;
    final (amount, closing) = LotusStandardInvoiceFooter.signatureParts(
        invoice, metals.map(_configFor),
        textRenderer: textRenderer);
    final summary = _settlement(invoice);
    // Never leave the authorised signature on a sheet of its own.
    final keepTogether = groupSettlement && !includePolicyBlock;
    return [
      _header(invoice),
      pw.SizedBox(height: compact ? 7 : 12),
      PosInvoiceDetails.build(
        invoice,
        style: InvoiceDetailsStyle.signature,
        dateFormat: _dateFormat,
        paymentStatus: suppressPaymentSettlement
            ? null
            : PosInvoiceFinancialBreakdown.status(invoice).label,
      ),
      pw.SizedBox(height: compact ? 11 : 17),
      if (sales.isEmpty)
        pw.Text('No sale items recorded.', style: SignatureStyle.ink(10)),
      for (final group in sales) ...[
        pw.NewPage(freeSpace: 74),
        pw.Row(children: [
          pw.Expanded(child: SignatureStyle.heading(group.title, extend: true)),
          if (group.headers.contains('Amount') &&
              (sales.length > 1 || group.rows.length > 1)) ...[
            pw.SizedBox(width: 8),
            pw.Text(
                'Section Total  ${PosInvoiceStatement.amount(group.sectionTotal)}',
                style: SignatureStyle.ink(9, color: SignatureStyle.navy)),
          ]
        ]),
        pw.SizedBox(height: 7),
        _saleTable(group, compact: compact),
        if (!keepTogether || group != sales.last || trade.isNotEmpty)
          pw.SizedBox(height: compact ? 9 : 14),
      ],
      if (trade.isNotEmpty) ...[
        pw.NewPage(freeSpace: 74),
        SignatureStyle.heading('CUSTOMER METAL SETTLEMENT', extend: true),
        pw.SizedBox(height: 7),
        _tradeInTable(trade, compact: compact),
        if (!keepTogether) pw.SizedBox(height: 14),
      ],
      if (keepTogether)
        _anchoredSettlement(summary, amount, closing, compact: compact)
      else
        summary,
      if (includePolicyBlock) ...[
        for (final entry in PosInvoicePolicyCopy.entries(
            invoice: invoice,
            scopeService: scopeService,
            metalPrintSettings: metalPrintSettings)) ...[
          pw.SizedBox(height: 8),
          SignatureStyle.heading(entry.title.toUpperCase()),
          for (final line in PosInvoicePolicyCopy.lines(entry.body))
            textRenderer?.text(line,
                    maxWidth: 516, style: SignatureStyle.ink(9)) ??
                pw.Text(line, style: SignatureStyle.ink(9)),
        ],
        if (social != null) social,
      ],
      if (!keepTogether) ...[
        pw.SizedBox(height: 14),
        pw.Inseparable(
            child: pw.Column(children: [amount, if (closing != null) closing])),
      ],
    ];
  }
}
