part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardItems on PosLotusStandardInvoicePdfLayout {
  pw.Widget _saleTable(PosInvoiceModel invoice, MetalType metal) {
    final config = _settings(metal);
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final items = invoice.saleItems
        .where((item) => item.metal == metal)
        .toList(growable: false);
    final showHsn = PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(
      invoice,
      config,
    );
    final headers = <String>[
      'No.',
      'Jewellery / Particulars',
      if (showHsn) 'HSN',
      if (config.showPurity) 'Purity',
      if (config.showPcs) 'Qty',
      if (config.showGrossWt) 'Gross',
      if (config.showLessWt) 'Less',
      if (config.showNetWt) isWholesale ? 'Fine' : 'Net',
      if (config.showFineWeight && !isWholesale) 'Fine',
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
          'HUID ${item.huidText.trim()}',
        if (!config.showPcs && item.invoiceUnitLabelOverride != null)
          PosInvoiceQuantityText.format(item),
      ].join(' | ');
      return <String>[
        '${entry.key + 1}',
        description,
        if (showHsn) item.invoiceHsnCode?.trim() ?? '',
        if (config.showPurity) item.purityCtrl.text.trim(),
        if (config.showPcs) PosInvoiceQuantityText.format(item),
        if (config.showGrossWt)
          PosInvoicePdfValueFormatter.grams(
              double.tryParse(item.grossCtrl.text.trim()) ?? 0),
        if (config.showLessWt)
          PosInvoicePdfValueFormatter.grams(item.totalLessWt),
        if (config.showNetWt)
          PosInvoicePdfValueFormatter.grams(
              isWholesale ? item.fineWt : item.netWt),
        if (config.showFineWeight && !isWholesale)
          PosInvoicePdfValueFormatter.grams(item.fineWt),
        if (config.showRate) PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        if (config.showMaking || config.showMakingType)
          PosInvoicePdfValueFormatter.making(item, config,
              isWholesale: isWholesale),
        if (config.showAmount) _amount(item.totalValue),
      ];
    }).toList(growable: false);
    return _table(headers, rows);
  }

  pw.Widget _tradeInTable(List<TradeInItemModel> items) {
    final rows = items.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.metal.displayName,
        item.descCtrl.text.trim().isEmpty
            ? 'Customer metal'
            : item.descCtrl.text.trim(),
        PosInvoicePdfValueFormatter.grams(
            double.tryParse(item.grossCtrl.text.trim()) ?? 0),
        PosInvoicePdfValueFormatter.grams(item.netWt),
        PosInvoicePdfValueFormatter.grams(item.fineWt),
        PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        _amount(item.totalValue),
      ];
    }).toList(growable: false);
    return _table(
      const [
        'No.',
        'Metal',
        'Particulars',
        'Gross',
        'Net',
        'Fine',
        'Rate',
        'Value'
      ],
      rows,
    );
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) => pw.Table(
        border: const pw.TableBorder(
          top: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._line, width: 0.7),
          bottom: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._line, width: 0.7),
          horizontalInside: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._softLine, width: 0.35),
        ),
        columnWidths: {
          0: const pw.FixedColumnWidth(25),
          1: const pw.FlexColumnWidth(2.6),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children:
                headers.map((value) => _cell(value, header: true)).toList(),
          ),
          for (final row in rows)
            pw.TableRow(children: row.map((value) => _cell(value)).toList()),
        ],
      );

  pw.Widget _cell(String value, {bool header = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: pw.Text(
          value,
          maxLines: header ? 2 : 3,
          overflow: pw.TextOverflow.clip,
          style: pw.TextStyle(
            fontSize: header ? 7.2 : 7.4,
            fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );
}
