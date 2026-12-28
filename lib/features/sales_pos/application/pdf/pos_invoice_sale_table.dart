import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_quantity_text.dart';
import 'pos_invoice_tax_display_policy.dart';

/// Printed values and their order are shared by A4 designs.
/// Each template draws its own headings, cells and borders.
class PosInvoiceSaleTable {
  const PosInvoiceSaleTable._(
      this.title, this.headers, this.rows, this.sectionTotal);

  static const serialHeader = 'S.No.';

  final String title;
  final double sectionTotal;
  final List<String> headers;
  final List<List<String>> rows;

  static Iterable<PosInvoiceSaleTable> forInvoice(PosInvoiceModel invoice,
      Iterable<MetalType> metals, Map<MetalType, BillSettings> settings) sync* {
    for (final metal in metals) {
      final items = invoice.saleItems
          .where((item) => item.metal == metal)
          .toList(growable: false);
      if (items.isEmpty) continue;
      yield _build(invoice, metal, settings[metal] ?? BillSettings(), items);
    }
  }

  static PosInvoiceSaleTable _build(PosInvoiceModel invoice, MetalType metal,
      BillSettings config, List<SaleItemModel> items) {
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final showHsn = PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(
      invoice,
      config,
    );
    final headers = <String>[
      serialHeader,
      'Item Description',
      if (showHsn) 'HSN',
      if (config.showPurity) 'Purity',
      if (config.showPcs) 'Qty',
      if (config.showGrossWt) 'Gross Wt.',
      if (config.showLessWt) 'Less Wt.',
      if (config.showNetWt) isWholesale ? 'Fine Wt.' : 'Net Wt.',
      if (config.showFineWeight && !isWholesale) 'Fine Wt.',
      if (config.showRate) 'Rate',
      if (config.showMaking || config.showMakingType)
        isWholesale ? 'Labour' : 'Making',
      if (config.showAmount) 'Amount',
    ];
    final rows = items.asMap().entries.map((entry) {
      final item = entry.value;
      final description = [
        item.descCtrl.text.trim().isEmpty
            ? metal.displayName
            : item.descCtrl.text.trim(),
        if (config.showHuid && item.huidText.trim().isNotEmpty)
          'HUID: ${item.huidText.trim()}',
        if (!config.showPcs && item.invoiceUnitLabelOverride != null)
          PosInvoiceQuantityText.format(item),
      ].join('\n');
      return <String>[
        '${entry.key + 1}',
        description,
        if (showHsn) item.invoiceHsnCode?.trim() ?? '',
        if (config.showPurity) item.purityCtrl.text.trim(),
        if (config.showPcs) PosInvoiceQuantityText.format(item),
        if (config.showGrossWt)
          _weightInGrams(double.tryParse(item.grossCtrl.text.trim()) ?? 0),
        if (config.showLessWt) _weightInGrams(item.totalLessWt),
        if (config.showNetWt)
          _weightInGrams(isWholesale ? item.fineWt : item.netWt),
        if (config.showFineWeight && !isWholesale) _weightInGrams(item.fineWt),
        if (config.showRate) '${_amount(item.rate)}/g',
        if (config.showMaking || config.showMakingType)
          PosInvoicePdfValueFormatter.making(item, config,
                  isWholesale: isWholesale)
              .replaceAll('Rs ', '₹'),
        if (config.showAmount) _amount(item.totalValue),
      ];
    }).toList(growable: false);
    return PosInvoiceSaleTable._(
        '${metal.displayName.toUpperCase()} JEWELLERY DETAILS',
        headers,
        rows,
        items.fold<double>(0, (sum, item) => sum + item.totalValue));
  }

  static String _amount(double value) =>
      '₹${PosInvoicePdfValueFormatter.amount(value)}';
  static String _weightInGrams(double value) =>
      '${PosInvoicePdfValueFormatter.grams(value)} g';
}
