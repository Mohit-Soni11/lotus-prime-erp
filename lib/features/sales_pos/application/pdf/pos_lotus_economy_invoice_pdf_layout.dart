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
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_shop_header_details.dart';
import 'pos_invoice_tax_display_policy.dart';
part 'pos_lotus_economy_invoice_pdf_layout_items.dart';
part 'pos_lotus_economy_invoice_pdf_layout_payments.dart';

class PosLotusEconomyInvoicePdfLayout {
  static final _dateFormat = DateFormat('dd MMM yyyy');

  static const _ink = PdfColors.black;
  static const _muted = PdfColors.black;
  static const _line = PdfColors.grey500;
  static const _lightLine = PdfColors.grey300;
  static const _success = PdfColor.fromInt(0xFF166534);
  static const _danger = PosInvoiceDetails.dueRed;

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final bool suppressPaymentSettlement;
  final PosInvoicePdfTextRenderer? textRenderer;

  const PosLotusEconomyInvoicePdfLayout({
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
        pw.SizedBox(height: 8),
        _partyAndTaxPanel(invoice),
        pw.SizedBox(height: 8),
        _saleItemSections(invoice),
        if (_visibleTradeInItems(invoice).isNotEmpty) ...[
          pw.SizedBox(height: 8),
          _tradeInSection(invoice),
        ],
        pw.SizedBox(height: 8),
        _totalsAndPayment(invoice),
        if (includePolicyBlock) ...[
          if (_policyLines(invoice).isNotEmpty) ...[
            pw.SizedBox(height: 8),
            _compactPolicyBlock(invoice),
          ],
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
      accentColor: _ink,
      compact: true,
    );
    if (section == null) return const [];
    return [section, pw.SizedBox(height: 6)];
  }

  pw.Widget _box({
    required String title,
    required List<pw.Widget> children,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.4,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
              letterSpacing: 0.2,
            ),
          ),
          pw.SizedBox(height: 5),
          ...children,
        ],
      ),
    );
  }

  pw.Widget _sectionBar(String title, String trailing) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _line, width: 0.7),
          bottom: pw.BorderSide(color: _line, width: 0.7),
        ),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
          pw.Text(
            trailing,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    return pw.Table(
      border: const pw.TableBorder(
        top: pw.BorderSide(color: _line, width: 0.7),
        bottom: pw.BorderSide(color: _line, width: 0.7),
        horizontalInside: pw.BorderSide(color: _lightLine, width: 0.35),
      ),
      children: [
        pw.TableRow(
          children: headers
              .map((header) => _tableCell(header, header: true))
              .toList(),
        ),
        ...rows.map(
          (row) => pw.TableRow(
            children: row.map(_tableCell).toList(),
          ),
        ),
      ],
    );
  }

  pw.Widget _tableCell(String value, {bool header = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pw.Text(
        value,
        maxLines: header ? 1 : 2,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: header ? 7.8 : 7.7,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
        ),
      ),
    );
  }

  pw.Widget _headerPair(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text(
            '$label: ',
            style: const pw.TextStyle(fontSize: 8.2, color: _muted),
          ),
          pw.Flexible(
              child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          )),
        ],
      ),
    );
  }

  pw.Widget _keyLine(
    String label,
    String value, {
    bool strong = false,
    PdfColor? labelColor,
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 4,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: strong ? 8.7 : 8.1,
                color: labelColor ?? (strong ? _ink : _muted),
                fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            flex: 5,
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: strong ? 9.2 : 8.1,
                color: valueColor ?? _ink,
                fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _smallText(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Text(
        value,
        maxLines: 1,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: 9.8,
          color: _ink,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _shopHeaderLine(PosInvoiceShopHeaderLine line) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '${line.label}: ',
            style: pw.TextStyle(
              fontSize: 7.8,
              color: _ink,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              line.value,
              style: const pw.TextStyle(
                fontSize: 7.8,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _divider() {
    return pw.Container(
      height: 0.6,
      margin: const pw.EdgeInsets.symmetric(vertical: 3),
      color: _lightLine,
    );
  }

  BillSettings _configFor(MetalType metal) {
    return metalPrintSettings[metal] ??
        BillSettings(
          showHsnCode: true,
          showMakingType: true,
        );
  }

  List<TradeInItemModel> _visibleTradeInItems(PosInvoiceModel invoice) {
    return invoice.tradeInItems
        .where((item) => _configFor(item.metal).showExchangeBreakdown)
        .toList(growable: false);
  }

  List<String> _policyLines(PosInvoiceModel invoice) {
    return PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: metalPrintSettings,
    )
        .expand((entry) => PosInvoicePolicyCopy.lines(entry.body))
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
  }

  BillSettings _primaryConfig(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    if (metals.isEmpty) return BillSettings();
    return _configFor(metals.first);
  }

  String _footerMessage(PosInvoiceModel invoice) {
    final config = _primaryConfig(invoice);
    if (!config.printFooterMessage) return '';
    return config.footerMessage.trim();
  }

  bool _showGstBreakup(PosInvoiceModel invoice) {
    return scopeService
        .collectMetals(invoice)
        .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
              invoice,
              _configFor(metal),
            ));
  }

  bool _showHsnCode(PosInvoiceModel invoice, BillSettings config) {
    return PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(invoice, config);
  }

  List<String> _splitFooterLines(String value) {
    return value
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map(_clean)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
  }

  String _invoiceTitle(PosInvoiceModel invoice) {
    return invoice.billType == BillType.gst ? 'TAX INVOICE' : 'SALES INVOICE';
  }

  String _billingModeLabel(PosInvoiceModel invoice) {
    if (invoice.billType == BillType.gst) {
      return invoice.customerGstin.trim().isEmpty ? 'B2C' : 'B2B';
    }
    final mode = invoice.billingMode;
    return mode == BillingMode.wholesale ? 'B2B' : 'B2C';
  }

  String _description(SaleItemModel item, BillSettings config) {
    final parts = <String>[
      _fallback(item.descCtrl.text, item.metal.displayName),
      if (config.showHuid && item.huidText.trim().isNotEmpty)
        'HUID ${item.huidText.trim()}',
      if (!config.showPcs && item.invoiceUnitLabelOverride != null)
        PosInvoiceQuantityText.format(item),
    ];
    return parts.join(' | ');
  }

  String _hsn(SaleItemModel item) {
    final value = item.invoiceHsnCode?.trim() ?? '';
    return value.isEmpty ? '-' : value;
  }

  String _making(
    SaleItemModel item,
    BillSettings config, {
    required bool isWholesale,
  }) {
    return PosInvoicePdfValueFormatter.making(
      item,
      config,
      isWholesale: isWholesale,
    );
  }

  String _weight(String value) {
    final number = double.tryParse(value.trim());
    if (number == null) return _fallback(value, '-');
    return PosInvoicePdfValueFormatter.grams(number);
  }

  String _amount(double value) => PosInvoicePdfValueFormatter.rupees(value);

  String _summaryAmount(PosInvoiceAmountSummaryEntry row) {
    final prefix = row.isDeduction ? '- ' : '';
    return '$prefix${_amount(row.amount.abs())}';
  }

  String _fallback(String value, String fallback) {
    final cleaned = _clean(value);
    return cleaned.isEmpty ? fallback : cleaned;
  }

  String _clean(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
