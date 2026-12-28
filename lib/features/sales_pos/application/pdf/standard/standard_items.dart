import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../pos_invoice_pdf_value_formatter.dart';
import '../pos_invoice_print_config.dart';
import '../pos_invoice_sale_table.dart';

class StandardInvoiceItems {
  const StandardInvoiceItems(this.metalPrintSettings);
  final Map<MetalType, BillSettings> metalPrintSettings;

  List<pw.Widget> saleSections(
          PosInvoiceModel invoice, Iterable<MetalType> metals) =>
      [
        for (final group in PosInvoiceSaleTable.forInvoice(
            invoice, metals, metalPrintSettings)) ...[
          sectionTitle(group.title),
          pw.SizedBox(height: 4),
          _table(group.headers, group.rows),
          pw.SizedBox(height: 11),
        ],
      ];

  static pw.Widget sectionTitle(String title) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.only(bottom: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.7)),
        ),
        child: pw.Text(title,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
      );

  String _amount(double value) =>
      '₹${PosInvoicePdfValueFormatter.amount(value)}';

  pw.Widget tradeInTable(List<TradeInItemModel> items) {
    final rows = items.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.metal.displayName,
        item.descCtrl.text.trim().isEmpty
            ? 'Customer metal'
            : item.descCtrl.text.trim(),
        _weightInGrams(double.tryParse(item.grossCtrl.text.trim()) ?? 0),
        _weightInGrams(item.netWt),
        item.usesNetRate
            ? 'Net ${_weightInGrams(item.netWt)}'
            : _weightInGrams(item.fineWt),
        '${_amount(item.rate)}/g',
        _amount(item.totalValue),
      ];
    }).toList(growable: false);
    return _table(
      [
        'S.No.',
        'Metal',
        'Item Description',
        'Gross Wt.',
        'Net Wt.',
        items.any((item) => item.usesNetRate) ? 'Net / Fine' : 'Fine Wt.',
        'Rate',
        'Value'
      ],
      rows,
    );
  }

  String _weightInGrams(double value) =>
      '${PosInvoicePdfValueFormatter.grams(value)} g';

  pw.Widget _table(List<String> headers, List<List<String>> rows) => pw.Table(
        border: const pw.TableBorder(
          top: pw.BorderSide(color: PdfColors.grey600, width: 0.7),
          bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.7),
          horizontalInside:
              pw.BorderSide(color: PdfColors.grey300, width: 0.35),
        ),
        columnWidths: {
          for (var index = 0; index < headers.length; index++)
            index: pw.FlexColumnWidth(_columnFlex(headers[index])),
        },
        children: [
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children:
                headers.map((value) => _cell(value, header: true)).toList(),
          ),
          for (final row in rows)
            pw.TableRow(
              children: [
                for (var index = 0; index < row.length; index++)
                  _cell(row[index],
                      singleLine: headers[index] != 'Item Description'),
              ],
            ),
        ],
      );

  pw.Widget _cell(String value,
      {bool header = false, bool singleLine = false}) {
    final fit = (header || singleLine) && value.isNotEmpty;
    final text = pw.Text(
      value,
      maxLines: fit ? 1 : null,
      style: pw.TextStyle(
        fontSize: header ? 8.1 : 8.2,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.black,
      ),
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: fit
          ? pw.SizedBox(
              height: 11,
              child: pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.topLeft,
                child: text,
              ))
          : text,
    );
  }

  double _columnFlex(String header) => switch (header) {
        'S.No.' => 0.65,
        'Item Description' => 2.0,
        'Metal' => 0.9,
        'HSN' => 1.15,
        'Purity' || 'Qty' => 0.75,
        'Gross Wt.' => 0.95,
        'Less Wt.' || 'Net Wt.' || 'Fine Wt.' => 0.92,
        'Rate' || 'Making' || 'Labour' => 1.15,
        'Amount' || 'Value' => 1.2,
        _ => 1.0,
      };
}
