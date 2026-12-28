part of '../pos_invoice_pdf_builder.dart';

extension _A4Items on _PosInvoicePdfDocumentBuilder {
  pw.Widget _pdfA4Header(PosInvoiceModel invoice) {
    final title = _invoiceTitle(invoice);
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (invoice.printShopName.trim().isNotEmpty)
              pw.Text(
                invoice.printShopName,
                style: pw.TextStyle(
                  fontSize: _PosInvoicePdfDocumentBuilder._pdfShopTitleSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                ),
              ),
            for (final line in invoice.shopPrintHeaderLines)
              pw.Text(
                line,
                style: const pw.TextStyle(
                  fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                  color: _PosInvoicePdfDocumentBuilder._pdfMutedTextColor,
                ),
              ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            if (title.isNotEmpty)
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: _PosInvoicePdfDocumentBuilder._pdfTitleSize,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.amber800,
                ),
              ),
            pw.SizedBox(height: 4),
            pw.Text(
              'No: ${invoice.invoiceNumber}',
              style: pw.TextStyle(
                fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'Date: ${invoice.invoiceDate.day}/${invoice.invoiceDate.month}/${invoice.invoiceDate.year}',
              style: const pw.TextStyle(
                fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _invoiceTitle(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    if (metals.length == 1) {
      return '${metals.first.displayName.toUpperCase()} INVOICE';
    }
    return 'SALES INVOICE';
  }

  pw.Widget _pdfCustomerBlock(PosInvoiceModel invoice) {
    final supply = PosInvoiceSupply.fromInvoice(invoice);
    final name = invoice.customerName.isEmpty
        ? 'Walk-in Customer'
        : invoice.customerName;
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: const pw.BoxDecoration(
        color: _PosInvoicePdfDocumentBuilder._pdfSoftFillColor,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CUSTOMER DETAILS',
                  style: const pw.TextStyle(
                    fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                    color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  name,
                  style: pw.TextStyle(
                    fontSize:
                        _PosInvoicePdfDocumentBuilder._pdfCustomerNameSize,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (invoice.customerMobile.isNotEmpty)
                  pw.Text(
                    invoice.customerMobile,
                    style: const pw.TextStyle(
                      fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                      color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                    ),
                  ),
                if (supply.address.isNotEmpty)
                  pw.Text(
                    '${supply.addressLabel}: ${supply.address}',
                    style: const pw.TextStyle(
                      fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                      color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                    ),
                  ),
                if (supply.place.isNotEmpty)
                  pw.Text('Place of Supply: ${supply.place}'),
                if (invoice.shouldPrintTaxRegistrationDetails &&
                    invoice.customerGstin.trim().isNotEmpty)
                  pw.Text('GSTIN: ${invoice.customerGstin}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfItemsTable(PosInvoiceModel invoice) {
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final itemsByMetal = <MetalType, List<SaleItemModel>>{};
    for (final item in invoice.saleItems) {
      itemsByMetal.putIfAbsent(item.metal, () => []).add(item);
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        ...scopeService
            .collectMetals(invoice)
            .where((metal) => (itemsByMetal[metal] ?? []).isNotEmpty)
            .map((metal) {
          final items = itemsByMetal[metal]!;
          final activeConfig = _getMetalConfig(metal);
          final sectionTotal =
              items.fold(0.0, (sum, item) => sum + item.totalValue);

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: double.infinity,
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: const pw.BoxDecoration(
                    color: _PosInvoicePdfDocumentBuilder._pdfHeaderFillColor),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${metal.displayName} ITEM DETAILS',
                      style: pw.TextStyle(
                        fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                        fontWeight: pw.FontWeight.bold,
                        color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                      ),
                    ),
                    pw.Text(
                      'Section Total: ${PosInvoicePdfValueFormatter.rupees(sectionTotal)}',
                      style: pw.TextStyle(
                        fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                        fontWeight: pw.FontWeight.bold,
                        color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Table(
                border: pw.TableBorder.all(
                    color: _PosInvoicePdfDocumentBuilder._pdfBorderColor,
                    width: 0.55),
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.amber50),
                    children: [
                      _th('#'),
                      _th('Item Description'),
                      if (_showHsnCode(invoice, activeConfig)) _th('HSN'),
                      if (activeConfig.showPurity) _th('Purity'),
                      if (activeConfig.showGrossWt) _th('Gross(g)'),
                      if (activeConfig.showLessWt) _th('Less(g)'),
                      if (activeConfig.showNetWt)
                        _th(isWholesale ? 'Fine(g)' : 'Net(g)'),
                      if (activeConfig.showFineWeight && !isWholesale)
                        _th('Fine(g)'),
                      if (activeConfig.showRate) _th('Rate'),
                      if (activeConfig.showMaking ||
                          activeConfig.showMakingType)
                        _th(isWholesale ? 'Labour' : 'Making'),
                      if (activeConfig.showAmount) _th('Amount'),
                    ],
                  ),
                  ...items.asMap().entries.map((entry) {
                    final item = entry.value;
                    var desc = item.descCtrl.text.isNotEmpty
                        ? item.descCtrl.text
                        : '${item.metal.name.toUpperCase()} ITEM';
                    if (activeConfig.showHuid && item.huidText.isNotEmpty) {
                      desc += '\n[HUID: ${item.huidText}]';
                    }
                    if (PosInvoiceQuantityText.showInDescription(
                        item, activeConfig.showPcs)) {
                      desc += ' (${PosInvoiceQuantityText.format(item)})';
                    }

                    return pw.TableRow(
                      children: [
                        _cell('${entry.key + 1}'),
                        _cell(desc),
                        if (_showHsnCode(invoice, activeConfig))
                          _cell(_hsnCode(item)),
                        if (activeConfig.showPurity) _cell(_formatPurity(item)),
                        if (activeConfig.showGrossWt)
                          _cell(_formatWeightText(
                            item.grossCtrl.text,
                            fallback: item.netWt,
                            includeUnit: false,
                          )),
                        if (activeConfig.showLessWt)
                          _cell(_formatWeightText(
                            item.totalLessWt.toStringAsFixed(3),
                            includeUnit: false,
                          )),
                        if (activeConfig.showNetWt)
                          _cell(_formatWeightText(
                            isWholesale
                                ? item.fineWt.toStringAsFixed(3)
                                : item.netWt.toStringAsFixed(3),
                            includeUnit: false,
                          )),
                        if (activeConfig.showFineWeight && !isWholesale)
                          _cell(_formatWeightText(
                            item.fineWt.toStringAsFixed(3),
                            includeUnit: false,
                          )),
                        if (activeConfig.showRate)
                          _cell(PosInvoicePdfValueFormatter.ratePerGram(
                              item.rate)),
                        if (activeConfig.showMaking ||
                            activeConfig.showMakingType)
                          _cell(
                            _formatMakingCharge(
                              item,
                              activeConfig,
                              isWholesale: isWholesale,
                            ),
                          ),
                        if (activeConfig.showAmount)
                          _cell(PosInvoicePdfValueFormatter.rupees(
                              item.totalValue)),
                      ],
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 10),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _th(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: _PosInvoicePdfDocumentBuilder._pdfTableHeaderSize,
          fontWeight: pw.FontWeight.bold,
          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
        ),
      ),
    );
  }

  pw.Widget _cell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: _PosInvoicePdfDocumentBuilder._pdfTableCellSize,
          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }
}
