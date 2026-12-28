part of '../pos_invoice_pdf_builder.dart';

extension _ThermalItems on _PosInvoicePdfDocumentBuilder {
  pw.Widget _buildThermalLayout(
    PosInvoiceModel invoice,
    PrintFormat format,
  ) {
    final fontSize = _thermalFontSize(format);
    final supply = PosInvoiceSupply.fromInvoice(invoice);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalHeader(invoice, fontSize),
        _thermalSectionTitle('Customer Details', fontSize),
        _thermalKeyValue(
          'Name',
          invoice.customerName.trim().isEmpty
              ? 'Walk-in Customer'
              : invoice.customerName.trim(),
          fontSize,
        ),
        if (invoice.customerMobile.trim().isNotEmpty)
          _thermalKeyValue('Mobile', invoice.customerMobile.trim(), fontSize),
        if (supply.address.isNotEmpty)
          _thermalKeyValue(supply.addressLabel, supply.address, fontSize),
        if (supply.place.isNotEmpty)
          _thermalKeyValue('Place of Supply', supply.place, fontSize),
        if (invoice.shouldPrintTaxRegistrationDetails &&
            invoice.customerGstin.trim().isNotEmpty)
          _thermalKeyValue('GSTIN', invoice.customerGstin.trim(), fontSize),
        if (invoice.saleItems.isNotEmpty)
          _thermalSectionTitle('Item Details', fontSize),
        for (final entry in invoice.saleItems.asMap().entries) ...[
          if (entry.key > 0) _thermalDashedDivider(),
          _thermalItemBlock(entry.key + 1, entry.value, invoice, fontSize),
        ],
        if (_showCustomerMetalSettlement(invoice))
          _thermalMetalSettlement(invoice, fontSize),
        pw.Inseparable(
            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
              _thermalTotals(invoice, fontSize),
              if (!options.suppressPaymentSettlement)
                _thermalPayments(invoice, fontSize),
              pw.SizedBox(height: 5),
              LotusStandardInvoiceFooter.forInvoice(invoice,
                  scopeService.collectMetals(invoice).map(_getMetalConfig),
                  thermalFontSize: fontSize, textRenderer: textRenderer),
            ])),
      ],
    );
  }

  double _thermalFontSize(PrintFormat format) {
    return format == PrintFormat.thermal2inch ? 7.2 : 8.4;
  }

  pw.Widget _thermalHeader(PosInvoiceModel invoice, double fontSize) {
    final shopHeader = PosInvoiceShopHeaderDetails.fromInvoice(invoice);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (shopHeader.shopName.isNotEmpty)
          pw.Text(
            shopHeader.shopName.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: fontSize + 3,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        for (final line in shopHeader.thermalLines.take(5))
          if (line.trim().isNotEmpty)
            pw.Text(
              line.trim(),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: fontSize - 0.4),
            ),
        pw.SizedBox(height: 4),
        pw.Text(
          _invoiceTitle(invoice),
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: fontSize + 1,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        _thermalDivider(),
        _thermalKeyValue('Invoice No', invoice.invoiceNumber, fontSize),
        _thermalKeyValue('Date', _thermalDate(invoice.invoiceDate), fontSize),
        _thermalKeyValue(
          'Bill Type',
          _invoiceTypeLabel(invoice),
          fontSize,
        ),
      ],
    );
  }

  pw.Widget _thermalItemBlock(
    int lineNo,
    SaleItemModel item,
    PosInvoiceModel invoice,
    double fontSize,
  ) {
    final config = _getMetalConfig(item.metal);
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final description = item.descCtrl.text.trim().isEmpty
        ? '${item.metal.displayName} Item'
        : item.descCtrl.text.trim();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalKeyValue(
          '$lineNo. ${item.metal.displayName}',
          description,
          fontSize,
          boldValue: true,
        ),
        if (config.showHuid && item.huidText.trim().isNotEmpty)
          _thermalKeyValue('HUID', item.huidText.trim(), fontSize),
        if (_showHsnCode(invoice, config))
          _thermalKeyValue('HSN', _hsnCode(item), fontSize),
        if (config.showPcs)
          _thermalKeyValue(
              'Qty', PosInvoiceQuantityText.format(item), fontSize),
        if (config.showPurity)
          _thermalKeyValue('Purity', _formatPurity(item), fontSize),
        if (config.showGrossWt)
          _thermalKeyValue(
            'Gross',
            _formatWeightText(item.grossCtrl.text, fallback: item.netWt),
            fontSize,
          ),
        if (config.showLessWt)
          _thermalKeyValue(
            'Less',
            _formatWeightText(item.totalLessWt.toStringAsFixed(3)),
            fontSize,
          ),
        if (config.showNetWt)
          _thermalKeyValue(
            isWholesale ? 'Fine' : 'Net',
            _formatWeightText(
              (isWholesale ? item.fineWt : item.netWt).toStringAsFixed(3),
            ),
            fontSize,
          ),
        if (config.showFineWeight && !isWholesale)
          _thermalKeyValue(
            'Fine',
            _formatWeightText(item.fineWt.toStringAsFixed(3)),
            fontSize,
          ),
        if (config.showRate)
          _thermalKeyValue(
            'Rate',
            PosInvoicePdfValueFormatter.ratePerGram(item.rate),
            fontSize,
          ),
        if (config.showMaking || config.showMakingType)
          _thermalKeyValue(
            isWholesale ? 'Labour' : 'Making',
            _formatMakingCharge(item, config, isWholesale: isWholesale),
            fontSize,
          ),
        if (config.showAmount)
          _thermalKeyValue(
            'Amount',
            _thermalMoney(item.totalValue),
            fontSize,
            boldValue: true,
          ),
      ],
    );
  }

  bool _showCustomerMetalSettlement(PosInvoiceModel invoice) {
    return _visibleTradeInItems(invoice).isNotEmpty;
  }

  pw.Widget _thermalMetalSettlement(
    PosInvoiceModel invoice,
    double fontSize,
  ) {
    final visibleItems = _visibleTradeInItems(invoice);
    final settlementTotal = visibleItems.fold<double>(
      0,
      (sum, item) => sum + item.totalValue,
    );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalSectionTitle('Customer Metal Settlement', fontSize),
        for (var i = 0; i < visibleItems.length; i++) ...[
          _thermalTradeInBlock(i + 1, visibleItems[i], fontSize),
          if (i < visibleItems.length - 1) _thermalDashedDivider(),
        ],
        _thermalKeyValue(
          'Settlement Total',
          '- ${_thermalMoney(settlementTotal)}',
          fontSize,
          boldValue: true,
        ),
      ],
    );
  }

  List<TradeInItemModel> _visibleTradeInItems(PosInvoiceModel invoice) {
    return invoice.tradeInItems
        .where((item) => _getMetalConfig(item.metal).showExchangeBreakdown)
        .toList(growable: false);
  }

  pw.Widget _thermalTradeInBlock(
    int lineNo,
    TradeInItemModel item,
    double fontSize,
  ) {
    final description = item.descCtrl.text.trim().isEmpty
        ? '${item.metal.displayName} Metal'
        : item.descCtrl.text.trim();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalKeyValue(
          '$lineNo. ${item.metal.displayName}',
          description,
          fontSize,
          boldValue: true,
        ),
        _thermalKeyValue(
          'Gross / Net',
          '${_formatWeightText(item.grossCtrl.text, fallback: item.netWt)} / ${_formatWeightText(item.netWt.toStringAsFixed(3))}',
          fontSize,
        ),
        _thermalKeyValue(
          item.usesNetRate ? 'Net rate weight' : 'Purity / Fine',
          item.usesNetRate
              ? _formatWeightText(item.netWt.toStringAsFixed(3))
              : '${_formatCompactNumber(item.purityPercent)}% / ${_formatWeightText(item.fineWt.toStringAsFixed(3))}',
          fontSize,
        ),
        _thermalKeyValue(
          'Rate',
          PosInvoicePdfValueFormatter.ratePerGram(item.rate),
          fontSize,
        ),
        _thermalKeyValue(
          'Value',
          _thermalMoney(item.totalValue),
          fontSize,
          boldValue: true,
        ),
      ],
    );
  }
}
