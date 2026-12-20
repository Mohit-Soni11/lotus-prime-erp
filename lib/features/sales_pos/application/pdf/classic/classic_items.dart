part of '../pos_lotus_classic_invoice_pdf_layout.dart';

extension _ClassicItems on PosLotusClassicInvoicePdfLayout {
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
      final config = _getMetalConfig(metal);
      final sectionTotal =
          items.fold(0.0, (sum, item) => sum + item.totalValue);
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _metalSectionHeader(metal, sectionTotal),
            _itemsTable(invoice, items, config),
          ],
        ),
      );
    }).toList();

    if (sections.isEmpty) {
      return _emptyPanel('No sale items recorded.');
    }
    return pw.Column(children: sections);
  }

  pw.Widget _metalSectionHeader(MetalType metal, double sectionTotal) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: const pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._surface,
        border: pw.Border(
          top: pw.BorderSide(
              color: PosLotusClassicInvoicePdfLayout._line, width: 0.7),
          left: pw.BorderSide(
              color: PosLotusClassicInvoicePdfLayout._line, width: 0.7),
          right: pw.BorderSide(
              color: PosLotusClassicInvoicePdfLayout._line, width: 0.7),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${metal.displayName.toUpperCase()} ITEM DETAILS',
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._ink,
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text(
            'Section Total: ${_amount(sectionTotal)}',
            style: pw.TextStyle(
              color: PosLotusClassicInvoicePdfLayout._ink,
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _itemsTable(
    PosInvoiceModel invoice,
    List<SaleItemModel> items,
    BillSettings config,
  ) {
    final isWholesale = invoice.billingMode == BillingMode.wholesale;
    final headers = <String>[
      'S/N',
      'Item Description',
      if (_showHsnCode(invoice, config)) 'HSN',
      if (config.showPurity) 'Purity',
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
      final row = <String>[
        '${entry.key + 1}',
        _itemDescription(item, config),
        if (_showHsnCode(invoice, config)) _hsnCode(item),
        if (config.showPurity) _formatPurity(item),
        if (config.showGrossWt) _weightText(item.grossCtrl.text),
        if (config.showLessWt) _weightText(item.totalLessWt.toStringAsFixed(3)),
        if (config.showNetWt)
          _weightText(
            isWholesale
                ? item.fineWt.toStringAsFixed(3)
                : item.netWt.toStringAsFixed(3),
          ),
        if (config.showFineWeight && !isWholesale)
          _weightText(item.fineWt.toStringAsFixed(3)),
        if (config.showRate) PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        if (config.showMaking || config.showMakingType)
          _formatMakingCharge(item, config, isWholesale: isWholesale),
        if (config.showAmount) _amount(item.totalValue),
      ];
      return row;
    }).toList();

    return _table(headers, rows);
  }

  pw.Widget _tradeInTable(PosInvoiceModel invoice) {
    final visibleItems = _visibleTradeInItems(invoice);
    final headers = [
      'S/N',
      'Metal',
      'Item',
      'Gross',
      'Less',
      visibleItems.any((item) => item.usesNetRate) ? 'Net / Fine' : 'Fine',
      'Rate',
      'Deduction',
    ];

    final rows = visibleItems.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.metal.displayName,
        _fallback(item.descCtrl.text, '${item.metal.displayName} Settlement'),
        _weightText(item.grossCtrl.text),
        _weightText(item.lessCtrl.text),
        item.usesNetRate
            ? 'Net ${_weightText(item.netWt.toStringAsFixed(3))}'
            : _weightText(item.fineWt.toStringAsFixed(3)),
        PosInvoicePdfValueFormatter.ratePerGram(item.rate),
        _amount(item.totalValue),
      ];
    }).toList();

    return _table(headers, rows);
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    return pw.Table(
      border: const pw.TableBorder(
        top: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._navy, width: 0.9),
        bottom: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.6),
        left: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.6),
        right: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.6),
        horizontalInside: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.45),
        verticalInside: pw.BorderSide(
            color: PosLotusClassicInvoicePdfLayout._line, width: 0.45),
      ),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
              color: PosLotusClassicInvoicePdfLayout._navy),
          children: headers.map(_headerCell).toList(),
        ),
        ...rows.asMap().entries.map(
              (entry) => pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: entry.key.isEven
                      ? PdfColors.white
                      : PosLotusClassicInvoicePdfLayout._surface,
                ),
                children: entry.value.map(_bodyCell).toList(),
              ),
            ),
      ],
    );
  }

  pw.Widget _totalsAndPayment(PosInvoiceModel invoice) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 5,
          child: _paymentBlock(invoice),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          flex: 4,
          child: _totalsBlock(invoice),
        ),
      ],
    );
  }

  pw.Widget _totalsBlock(PosInvoiceModel invoice) {
    final showGstBreakup = scopeService
        .collectMetals(invoice)
        .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
              invoice,
              _getMetalConfig(metal),
            ));
    final totalLines = PosInvoiceFinancialBreakdown.summaryRows(
      invoice,
      showGstBreakup: showGstBreakup,
    );

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PosLotusClassicInvoicePdfLayout._line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Column(
        children: [
          for (final row in totalLines) ...[
            if (row.isEmphasized)
              pw.Divider(
                  color: PosLotusClassicInvoicePdfLayout._gold, thickness: 0.8),
            _totalLine(
              row.label,
              row.amount,
              isBold: row.isEmphasized,
              isDeduction: row.isDeduction,
              isGrand: row.isEmphasized,
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _paymentBlock(PosInvoiceModel invoice) {
    final payments = PosInvoiceFinancialBreakdown.payments(invoice);
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._surface,
        border: pw.Border.all(color: PosLotusClassicInvoicePdfLayout._line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'PAYMENT RECEIVED',
                style: pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink,
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              _statusBadge(invoice),
            ],
          ),
          pw.SizedBox(height: 8),
          if (payments.isEmpty)
            pw.Text(
              'No payment has been recorded.',
              style: const pw.TextStyle(
                  color: PosLotusClassicInvoicePdfLayout._ink, fontSize: 8.5),
            )
          else
            pw.Wrap(
              spacing: 7,
              runSpacing: 6,
              children: payments
                  .map((payment) => _paymentChip(payment.label, payment.amount))
                  .toList(),
            ),
          if (duePaymentDateLabel != null) ...[
            pw.SizedBox(height: 8),
            _miniRow(
              duePaymentDateLabel,
              PosLotusClassicInvoicePdfLayout._dateFormat
                  .format(invoice.lastDuePaymentAt!),
              strong: true,
            ),
          ],
          if (invoice.changeSettlementMethod != null &&
              invoice.changeSettlementAmount > posInvoiceMoneyEpsilon) ...[
            pw.SizedBox(height: 8),
            _changeSettlement(invoice),
          ],
          pw.SizedBox(height: 8),
          _paymentSummary(invoice),
        ],
      ),
    );
  }
}
