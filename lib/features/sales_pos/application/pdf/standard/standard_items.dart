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
      'S.No.',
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
          top: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._line, width: 0.7),
          bottom: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._line, width: 0.7),
          horizontalInside: pw.BorderSide(
              color: PosLotusStandardInvoicePdfLayout._softLine, width: 0.35),
        ),
        columnWidths: {
          for (var index = 0; index < headers.length; index++)
            index: pw.FlexColumnWidth(_columnFlex(headers[index])),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children:
                headers.map((value) => _cell(value, header: true)).toList(),
          ),
          for (final row in rows)
            pw.TableRow(
              children: [
                for (var index = 0; index < row.length; index++)
                  _cell(row[index], singleLine: headers[index] == 'HSN'),
              ],
            ),
        ],
      );

  pw.Widget _cell(String value,
          {bool header = false, bool singleLine = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: singleLine && value.isNotEmpty
            ? pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  value,
                  maxLines: 1,
                  style: pw.TextStyle(
                    fontSize: 8.2,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
              )
            : pw.Text(
                value,
                maxLines: header ? 1 : 4,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: header ? 8.1 : 8.2,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
      );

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
