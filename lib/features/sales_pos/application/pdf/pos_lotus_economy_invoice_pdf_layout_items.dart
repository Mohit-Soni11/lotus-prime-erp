part of 'pos_lotus_economy_invoice_pdf_layout.dart';

extension _PosLotusEconomyInvoicePdfLayoutItems
    on PosLotusEconomyInvoicePdfLayout {
  pw.Widget _header(PosInvoiceModel invoice) {
    final shopHeader = PosInvoiceShopHeaderDetails.fromInvoice(invoice);
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusEconomyInvoicePdfLayout._ink, width: 0.9),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 6,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  shopHeader.shopName,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PosLotusEconomyInvoicePdfLayout._ink,
                  ),
                ),
                pw.SizedBox(height: 3),
                for (final line in shopHeader.lines.take(4))
                  _shopHeaderLine(line),
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            flex: 4,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  _invoiceTitle(invoice),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PosLotusEconomyInvoicePdfLayout._ink,
                  ),
                ),
                pw.SizedBox(height: 5),
                _headerPair('Invoice No.', invoice.invoiceNumber),
                _headerPair(
                    'Date',
                    PosLotusEconomyInvoicePdfLayout._dateFormat
                        .format(invoice.invoiceDate)),
                _headerPair('Mode', _billingModeLabel(invoice.billingMode)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _partyAndTaxPanel(PosInvoiceModel invoice) {
    final showGstBreakup = _showGstBreakup(invoice);
    final isGstInvoice = invoice.billType == BillType.gst;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _box(
            title: 'CUSTOMER DETAILS',
            children: [
              pw.Text(
                _fallback(invoice.customerName, 'Walk-in Customer'),
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
                style: pw.TextStyle(
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              if (invoice.customerMobile.trim().isNotEmpty)
                _keyLine('Mobile', invoice.customerMobile),
              if (invoice.printCustomerAddress.isNotEmpty)
                _keyLine('Address', invoice.printCustomerAddress),
              if (isGstInvoice && invoice.customerGstin.trim().isNotEmpty)
                _keyLine('GSTIN', invoice.customerGstin),
              if (isGstInvoice && invoice.customerStateCode.trim().isNotEmpty)
                _keyLine('State Code', invoice.customerStateCode),
            ],
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _box(
            title: isGstInvoice ? 'TAX SNAPSHOT' : 'BILL SNAPSHOT',
            children: [
              _keyLine(
                isGstInvoice ? 'Taxable Value' : 'Net Payable',
                _amount(
                    isGstInvoice ? invoice.taxableAmount : invoice.netPayable),
              ),
              if (isGstInvoice) ...[
                if (showGstBreakup) ...[
                  if (invoice.hasIgstBreakup)
                    _keyLine('IGST', _amount(invoice.igst))
                  else ...[
                    if (invoice.cgst > posInvoiceMoneyEpsilon)
                      _keyLine('CGST', _amount(invoice.cgst)),
                    if (invoice.sgst > posInvoiceMoneyEpsilon)
                      _keyLine('SGST', _amount(invoice.sgst)),
                  ],
                  _keyLine('Total GST', _amount(invoice.totalGst)),
                ] else if (invoice.totalGst > posInvoiceMoneyEpsilon)
                  _keyLine(
                    PosInvoiceFinancialBreakdown.combinedGstLabel(invoice),
                    _amount(invoice.totalGst),
                  ),
                _keyLine(
                  'Place of Supply',
                  _fallback(invoice.placeOfSupply, invoice.customerStateCode),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _saleItemSections(PosInvoiceModel invoice) {
    final itemsByMetal = <MetalType, List<SaleItemModel>>{};
    for (final item in invoice.saleItems) {
      itemsByMetal.putIfAbsent(item.metal, () => []).add(item);
    }

    final sections = scopeService
        .collectMetals(invoice)
        .where((metal) => (itemsByMetal[metal] ?? const []).isNotEmpty)
        .map((metal) {
      final items = itemsByMetal[metal]!;
      final config = _configFor(metal);
      final sectionTotal = items.fold<double>(
        0,
        (sum, item) => sum + item.totalValue,
      );
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _sectionBar(
            '${metal.displayName.toUpperCase()} ITEMS',
            'Section Total ${_amount(sectionTotal)}',
          ),
          _itemsTable(invoice, items, config),
        ],
      );
    }).toList(growable: false);

    if (sections.isEmpty) {
      return _box(
        title: 'ITEM DETAILS',
        children: [_smallText('No sale items recorded.')],
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionBar('ITEM DETAILS', '${invoice.saleItems.length} line item(s)'),
        pw.SizedBox(height: 4),
        ...sections,
      ],
    );
  }

  pw.Widget _itemsTable(
    PosInvoiceModel invoice,
    List<SaleItemModel> items,
    BillSettings config,
  ) {
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final headers = <String>[
      '#',
      'Description',
      if (_showHsnCode(invoice, config)) 'HSN',
      if (config.showPurity) 'Purity',
      if (config.showPcs) 'Qty',
      if (config.showGrossWt) 'Gross',
      if (config.showLessWt) 'Less',
      if (config.showNetWt) isWholesale ? 'Fine' : 'Net',
      if (config.showRate) 'Rate',
      if (config.showMaking || config.showMakingType)
        isWholesale ? 'Labour' : 'Making',
      if (config.showAmount) 'Amount',
    ];

    final rows = items.asMap().entries.map((entry) {
      final item = entry.value;
      return <String>[
        '${entry.key + 1}',
        _description(item, config),
        if (_showHsnCode(invoice, config)) _hsn(item),
        if (config.showPurity) _clean(item.purityCtrl.text),
        if (config.showPcs) PosInvoiceQuantityText.format(item),
        if (config.showGrossWt) _weight(item.grossCtrl.text),
        if (config.showLessWt) _weight(item.totalLessWt.toStringAsFixed(3)),
        if (config.showNetWt)
          _weight(
            isWholesale
                ? item.fineWt.toStringAsFixed(3)
                : item.netWt.toStringAsFixed(3),
          ),
        if (config.showRate) PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        if (config.showMaking || config.showMakingType)
          _making(item, config, isWholesale: isWholesale),
        if (config.showAmount) _amount(item.totalValue),
      ];
    }).toList(growable: false);

    return _table(headers, rows);
  }

  pw.Widget _tradeInSection(PosInvoiceModel invoice) {
    final visibleItems = _visibleTradeInItems(invoice);
    final rows = visibleItems.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.metal.displayName,
        _fallback(item.descCtrl.text, '${item.metal.displayName} Settlement'),
        _weight(item.grossCtrl.text),
        _weight(item.lessCtrl.text),
        item.usesNetRate
            ? 'Net ${_weight(item.netWt.toStringAsFixed(3))}'
            : _weight(item.fineWt.toStringAsFixed(3)),
        PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        _amount(item.totalValue),
      ];
    }).toList(growable: false);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionBar('CUSTOMER METAL SETTLEMENT', 'Exchange or purchase entry'),
        pw.SizedBox(height: 4),
        _table(
          [
            '#',
            'Metal',
            'Description',
            'Gross',
            'Less',
            visibleItems.any((item) => item.usesNetRate)
                ? 'Net / Fine'
                : 'Fine',
            'Rate',
            'Value'
          ],
          rows,
        ),
      ],
    );
  }
}
