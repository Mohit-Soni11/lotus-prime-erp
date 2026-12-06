part of 'pos_lotus_standard_invoice_pdf_layout.dart';

extension _StandardBillSummary on PosLotusStandardInvoicePdfLayout {
  pw.Widget _billSummary(PosInvoiceModel invoice) {
    final makingCharge = invoice.totalMakingCharge;
    final showMaking = makingCharge > posInvoiceMoneyEpsilon &&
        makingCharge <= invoice.grossAmount + posInvoiceMoneyEpsilon;
    final isTaxInvoice = invoice.billType == BillType.gst;
    final hasGst = isTaxInvoice && invoice.totalGst > posInvoiceMoneyEpsilon;
    final hasExchange = invoice.billingMode != BillingMode.wholesale &&
        invoice.totalTradeInDeduction > posInvoiceMoneyEpsilon;
    final hasCrossMetal = invoice.billingMode != BillingMode.wholesale &&
        invoice.crossMetalAdjustmentDeduction > posInvoiceMoneyEpsilon;
    final hasRoundOff = invoice.roundOffAmount.abs() > posInvoiceMoneyEpsilon;
    final hasAdjustments = hasExchange || hasCrossMetal || hasRoundOff;

    return _panel('BILL SUMMARY', [
      if (showMaking) ...[
        _pair('Jewellery Value', _amount(invoice.grossAmount - makingCharge)),
        _pair(
          invoice.billingMode == BillingMode.wholesale
              ? 'Labour Charges'
              : 'Making Charges',
          _amount(makingCharge),
        ),
      ] else
        _pair('Jewellery Value', _amount(invoice.grossAmount)),
      if (invoice.discountAmount > posInvoiceMoneyEpsilon)
        _pair('Discount', '- ${_amount(invoice.discountAmount)}'),
      if (isTaxInvoice) ...[
        _summaryDivider(),
        _pair('Taxable Value', _amount(invoice.taxableAmount), strong: true),
        if (hasGst) ...[
          if (_showGstBreakup(invoice)) ...[
            if (invoice.hasIgstBreakup)
              _pair(_taxLabel('IGST', invoice.igst, invoice.taxableAmount),
                  _amount(invoice.igst))
            else ...[
              if (invoice.cgst > posInvoiceMoneyEpsilon)
                _pair(_taxLabel('CGST', invoice.cgst, invoice.taxableAmount),
                    _amount(invoice.cgst)),
              if (invoice.sgst > posInvoiceMoneyEpsilon)
                _pair(_taxLabel('SGST', invoice.sgst, invoice.taxableAmount),
                    _amount(invoice.sgst)),
            ],
          ],
          _pair(
            _taxLabel('Total GST', invoice.totalGst, invoice.taxableAmount),
            _amount(invoice.totalGst),
            strong: true,
          ),
        ],
      ],
      _summaryDivider(),
      if (hasAdjustments)
        _pair('Grand Total', _amount(invoice.grandTotal), strong: true)
      else
        _summaryTotal('GRAND TOTAL', invoice.grandTotal),
      if (hasExchange)
        _pair('Metal Exchange Adjustment',
            '- ${_amount(invoice.totalTradeInDeduction)}'),
      if (hasCrossMetal)
        _pair('Cross-Metal Adjustment',
            '- ${_amount(invoice.crossMetalAdjustmentDeduction)}'),
      if (hasRoundOff)
        _pair(
          'Round-Off Adjustment',
          '${invoice.roundOffAmount < 0 ? '- ' : '+ '}${_amount(invoice.roundOffAmount.abs())}',
        ),
      if (hasAdjustments) ...[
        _summaryDivider(),
        _summaryTotal(
          invoice.netPayable < -posInvoiceDueEpsilon
              ? 'REFUND PAYABLE'
              : 'AMOUNT PAYABLE',
          invoice.netPayable.abs(),
        ),
      ],
    ]);
  }

  String _taxLabel(String name, double tax, double taxable) {
    if (tax <= posInvoiceMoneyEpsilon || taxable <= posInvoiceMoneyEpsilon) {
      return name;
    }
    final rate = tax / taxable * 100;
    if (!rate.isFinite) return name;
    final percent = rate
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return '$name @ $percent%';
  }

  pw.Widget _summaryDivider() => pw.Container(
        height: 0.7,
        margin: const pw.EdgeInsets.only(top: 2, bottom: 7),
        color: PosLotusStandardInvoicePdfLayout._line,
      );

  pw.Widget _summaryTotal(String label, double amount) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 1),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        color: PdfColors.grey100,
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9.5,
                  color: PosLotusStandardInvoicePdfLayout._ink,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Text(
              _amount(amount),
              style: pw.TextStyle(
                fontSize: 11,
                color: PosLotusStandardInvoicePdfLayout._ink,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );
}
