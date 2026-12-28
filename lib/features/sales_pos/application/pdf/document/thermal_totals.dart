part of '../pos_invoice_pdf_builder.dart';

extension _ThermalTotals on _PosInvoicePdfDocumentBuilder {
  pw.Widget _thermalTotals(PosInvoiceModel invoice, double fontSize) {
    final showGstBreakup = scopeService
        .collectMetals(invoice)
        .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
              invoice,
              _getMetalConfig(metal),
            ));
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalSectionTitle('Bill Summary', fontSize),
        _thermalKeyValue(
            'Gross Value', _thermalMoney(invoice.grossAmount), fontSize),
        if (invoice.discountAmount > posInvoiceMoneyEpsilon)
          _thermalKeyValue(
            'Discount',
            '- ${_thermalMoney(invoice.discountAmount)}',
            fontSize,
          ),
        if (invoice.billType == BillType.gst) ...[
          _thermalKeyValue(
              'Taxable Value', _thermalMoney(invoice.taxableAmount), fontSize),
          if (showGstBreakup) ...[
            if (invoice.hasIgstBreakup)
              _thermalKeyValue('IGST', _thermalMoney(invoice.igst), fontSize)
            else ...[
              if (invoice.cgst > posInvoiceMoneyEpsilon)
                _thermalKeyValue('CGST', _thermalMoney(invoice.cgst), fontSize),
              if (invoice.sgst > posInvoiceMoneyEpsilon)
                _thermalKeyValue('SGST', _thermalMoney(invoice.sgst), fontSize),
            ],
            _thermalKeyValue(
                'Total GST', _thermalMoney(invoice.totalGst), fontSize),
          ] else if (invoice.totalGst > posInvoiceMoneyEpsilon)
            _thermalKeyValue(
              PosInvoiceFinancialBreakdown.combinedGstLabel(invoice),
              _thermalMoney(invoice.totalGst),
              fontSize,
            ),
        ],
        if (invoice.totalTradeInDeduction > posInvoiceMoneyEpsilon)
          _thermalKeyValue(
            'Metal Adjusted',
            '- ${_thermalMoney(invoice.totalTradeInDeduction)}',
            fontSize,
          ),
        if (invoice.roundOffAmount.abs() > 0.005)
          _thermalKeyValue(
            'Round Off',
            invoice.roundOffAmount < 0
                ? '- ${_thermalMoney(invoice.roundOffAmount.abs())}'
                : _thermalMoney(invoice.roundOffAmount),
            fontSize,
          ),
        _thermalDivider(),
        _thermalKeyValue(
          'Net Payable',
          _thermalMoney(invoice.netPayable),
          fontSize + 0.8,
          boldLabel: true,
          boldValue: true,
        ),
      ],
    );
  }

  pw.Widget _thermalPayments(PosInvoiceModel invoice, double fontSize) {
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalSectionTitle('Payment', fontSize),
        if (invoice.cashPaid > posInvoiceMoneyEpsilon)
          _thermalKeyValue('Cash', _thermalMoney(invoice.cashPaid), fontSize),
        if (invoice.upiPaid > posInvoiceMoneyEpsilon)
          _thermalKeyValue(
              PosPaymentLabels.upi, _thermalMoney(invoice.upiPaid), fontSize),
        if (invoice.cardPaid > posInvoiceMoneyEpsilon)
          _thermalKeyValue('Card', _thermalMoney(invoice.cardPaid), fontSize),
        if (invoice.advancePaid > posInvoiceMoneyEpsilon)
          _thermalKeyValue(
              'Advance', _thermalMoney(invoice.advancePaid), fontSize),
        if (invoice.dueCollectionPaid > posInvoiceMoneyEpsilon)
          _thermalKeyValue('Due Collection',
              _thermalMoney(invoice.dueCollectionPaid), fontSize),
        if (duePaymentDateLabel != null)
          _thermalKeyValue(
            duePaymentDateLabel,
            DateFormat('dd MMM yyyy').format(invoice.lastDuePaymentAt!),
            fontSize,
          ),
        _thermalPaymentTotal(PosInvoiceFinancialBreakdown.totalPaymentApplied,
            invoice.totalPaid, fontSize),
        _thermalKeyValue('Status', status.label, fontSize,
            boldLabel: true,
            boldValue: true,
            valueColor: status.isDue ? PosInvoiceDetails.dueRed : null),
        if (status.isDue)
          _thermalPaymentTotal(PosInvoiceFinancialBreakdown.dueBalance,
              invoice.balanceDue, fontSize,
              color: PosInvoiceDetails.dueRed),
        if (status.isDue && invoice.promiseDate != null)
          _thermalKeyValue(PosInvoiceFinancialBreakdown.paymentDueBy,
              DateFormat('dd MMM yyyy').format(invoice.promiseDate!), fontSize,
              boldValue: true, valueColor: PosInvoiceDetails.dueRed),
        if (invoice.changeSettlementMethod != null &&
            invoice.changeSettlementAmount > posInvoiceMoneyEpsilon) ...[
          _thermalKeyValue(
            'Excess',
            _thermalMoney(invoice.changeSettlementAmount),
            fontSize,
            boldValue: true,
          ),
          _thermalKeyValue(
            'Returned',
            _changeSettlementLabel(invoice.changeSettlementMethod),
            fontSize,
          ),
        ],
      ],
    );
  }

  pw.Widget _thermalFooter(PosInvoiceModel invoice, double fontSize) {
    final footerMessages = scopeService
        .collectMetals(invoice)
        .map((metal) {
          final config = _getMetalConfig(metal);
          return config.printFooterMessage ? config.footerMessage.trim() : '';
        })
        .where((message) => message.isNotEmpty)
        .where(_hasPrintableCopy)
        .toSet()
        .toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalDivider(),
        if (footerMessages.isNotEmpty)
          pw.Text(
            footerMessages.join(' | '),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: fontSize - 0.4),
          ),
        if (footerMessages.isNotEmpty) pw.SizedBox(height: 3),
        pw.Text(
          'E&OE',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: fontSize - 0.8),
        ),
      ],
    );
  }

  pw.Widget _thermalSectionTitle(String title, double fontSize) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _thermalDivider(),
        pw.Text(
          title.toUpperCase(),
          textAlign: pw.TextAlign.left,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
      ],
    );
  }

  // Let the amount take its natural width on narrow receipt rolls.
  pw.Widget _thermalPaymentTotal(String label, double amount, double fontSize,
      {PdfColor? color}) {
    final style = pw.TextStyle(
      fontSize: fontSize,
      color: color,
      fontWeight: pw.FontWeight.bold,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.SizedBox(width: 4),
          pw.Text(_thermalMoney(amount), style: style),
        ],
      ),
    );
  }

  pw.Widget _thermalKeyValue(
    String label,
    String value,
    double fontSize, {
    bool boldLabel = false,
    bool boldValue = false,
    PdfColor? valueColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: fontSize * 8.2,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: boldLabel ? pw.FontWeight.bold : null,
              ),
            ),
          ),
          pw.Text(': ', style: pw.TextStyle(fontSize: fontSize)),
          pw.Expanded(
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: fontSize,
                color: valueColor,
                fontWeight: boldValue ? pw.FontWeight.bold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _thermalDivider() {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Container(
          height: 0.7, color: _PosInvoicePdfDocumentBuilder._pdfBorderColor),
    );
  }

  pw.Widget _thermalDashedDivider() {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Text(
        '--------------------------------',
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(
            fontSize: 6,
            color: _PosInvoicePdfDocumentBuilder._pdfMutedTextColor),
      ),
    );
  }

  String _thermalDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _thermalMoney(double amount) {
    return PosInvoicePdfValueFormatter.rupees(amount);
  }

  String _invoiceTypeLabel(PosInvoiceModel invoice) {
    if (invoice.billType != BillType.gst) return 'Sales Invoice';
    return invoice.gstPricingMode == GstPricingMode.inclusive
        ? 'Legacy GST Included Tax Invoice'
        : 'Tax Invoice';
  }

  BillSettings _getMetalConfig(MetalType metal) {
    return options.metalPrintSettings[metal] ?? BillSettings();
  }

  bool _showHsnCode(PosInvoiceModel invoice, BillSettings config) {
    return PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(invoice, config);
  }
}
