part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureItems on PosLotusSignatureInvoicePdfLayout {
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
      return _metalSection(
        invoice: invoice,
        metal: metal,
        items: items,
        config: _configFor(metal),
      );
    }).toList(growable: false);

    if (sections.isEmpty) {
      return _emptySection('ITEM DETAILS', 'No sale items recorded.');
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('ITEM DETAILS'),
        pw.SizedBox(height: 8),
        ...sections,
      ],
    );
  }

  pw.Widget _metalSection({
    required PosInvoiceModel invoice,
    required MetalType metal,
    required List<SaleItemModel> items,
    required BillSettings config,
  }) {
    final table = _itemsTable(invoice, items, config);
    final sectionTotal = items.fold<double>(
      0,
      (sum, item) => sum + item.totalValue,
    );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        table,
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(
                  color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7),
              right: pw.BorderSide(
                  color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7),
              bottom: pw.BorderSide(
                  color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Text(
                'Section Total (${metal.displayName})',
                style:
                    pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(width: 28),
              pw.Text(
                _amount(sectionTotal),
                style:
                    pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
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
      'S.No.',
      'Item Description',
      if (_showHsnCode(invoice, config)) 'HSN',
      if (config.showPurity) 'Purity',
      if (config.showGrossWt) 'Gross Wt.',
      if (config.showLessWt) 'Less Wt.',
      if (config.showNetWt) isWholesale ? 'Fine Wt.' : 'Net Wt.',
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
        if (config.showAmount) _plainAmount(item.totalValue),
      ];
    }).toList(growable: false);

    return pw.Table(
      border: pw.TableBorder.all(
          color: PosLotusSignatureInvoicePdfLayout._line, width: 0.7),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
              color: PosLotusSignatureInvoicePdfLayout._softGold),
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
        _plainAmount(item.totalValue),
      ];
    }).toList(growable: false);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('CUSTOMER METAL SETTLEMENT'),
        pw.SizedBox(height: 8),
        _simpleTable(
          [
            'S.No.',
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

  pw.Widget _paymentAndTotals(PosInvoiceModel invoice) {
    final payments = PosInvoiceFinancialBreakdown.payments(invoice);
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    final statusColor = status.isDue
        ? PosLotusSignatureInvoicePdfLayout._danger
        : PosLotusSignatureInvoicePdfLayout._success;

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _outlinedBox(
            'PAYMENT RECEIVED',
            [
              if (payments.isEmpty)
                _pair('Payment Modes', 'No Payment Recorded')
              else
                for (final payment in payments)
                  _pair(payment.label, _amount(payment.amount)),
              _pair('Total Received', _amount(invoice.totalPaid)),
              _pair(
                'Payment Status',
                status.label,
                valueColor: statusColor,
              ),
              if (duePaymentDateLabel != null)
                _pair(
                  duePaymentDateLabel,
                  PosLotusSignatureInvoicePdfLayout._dateFormat
                      .format(invoice.lastDuePaymentAt!),
                ),
              if (invoice.balanceDue > 0.005)
                _pair(
                  'Balance Outstanding',
                  _amount(invoice.balanceDue),
                  valueColor: PosLotusSignatureInvoicePdfLayout._danger,
                ),
              if (status.isDue && invoice.promiseDate != null)
                _pair(
                  'Due Date',
                  _dueDate(invoice),
                  valueColor: PosLotusSignatureInvoicePdfLayout._danger,
                ),
              if (invoice.changeSettlementAmount > 0.005)
                _pair(
                  'Excess Payment Settlement',
                  _amount(invoice.changeSettlementAmount),
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 36),
        pw.Expanded(
          child: _amountSummary(invoice),
        ),
      ],
    );
  }

  pw.Widget _amountSummary(PosInvoiceModel invoice) {
    final showGstBreakup = scopeService
        .collectMetals(invoice)
        .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
              invoice,
              _configFor(metal),
            ));
    final summaryRows = PosInvoiceFinancialBreakdown.summaryRows(
      invoice,
      showGstBreakup: showGstBreakup,
    );

    return _outlinedBox(
      'AMOUNT SUMMARY',
      [
        for (final row in summaryRows) ...[
          if (row.isEmphasized)
            pw.Container(
              height: 1,
              margin: const pw.EdgeInsets.symmetric(vertical: 8),
              color: PosLotusSignatureInvoicePdfLayout._gold,
            ),
          _summaryLine(
            row.isEmphasized ? row.label.toUpperCase() : row.label,
            _summaryAmount(row),
            strong: row.isEmphasized,
          ),
        ],
      ],
    );
  }
}
