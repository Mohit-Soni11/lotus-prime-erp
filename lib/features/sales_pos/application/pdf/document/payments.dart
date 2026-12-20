part of '../pos_invoice_pdf_builder.dart';

extension _Payments on _PosInvoicePdfDocumentBuilder {
  pw.Widget _pdfTotalsBlock(PosInvoiceModel invoice) {
    final showGstBreakup = scopeService
        .collectMetals(invoice)
        .any((metal) => PosInvoiceTaxDisplayPolicy.shouldShowGstBreakup(
              invoice,
              _getMetalConfig(metal),
            ));

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.SizedBox(
          width: 240,
          child: pw.Column(
            children: [
              _totalRow('Gross Amount', invoice.grossAmount),
              if (invoice.discountAmount > 0)
                _totalRow(
                  'Discount',
                  -invoice.discountAmount,
                  isDeduction: true,
                ),
              if (invoice.billType == BillType.gst && showGstBreakup) ...[
                if (invoice.hasIgstBreakup)
                  _totalRow('IGST', invoice.igst)
                else ...[
                  _totalRow('CGST', invoice.cgst),
                  _totalRow('SGST', invoice.sgst),
                ],
              ] else if (invoice.billType == BillType.gst &&
                  invoice.totalGst > 0.005)
                _totalRow(
                  PosInvoiceFinancialBreakdown.combinedGstLabel(invoice),
                  invoice.totalGst,
                ),
              if (invoice.totalTradeInDeduction > 0)
                _totalRow(
                  'Less: Customer Metal Settlement',
                  -invoice.totalTradeInDeduction,
                  isDeduction: true,
                ),
              if (invoice.roundOffAmount.abs() > 0.005)
                _totalRow(
                  'Round Off',
                  invoice.roundOffAmount,
                  isDeduction: invoice.roundOffAmount < 0,
                ),
              pw.Divider(color: PdfColors.amber800, thickness: 1.0),
              _totalRow(
                'GRAND TOTAL',
                invoice.netPayable,
                isBold: true,
                isGrand: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _totalRow(
    String label,
    double amount, {
    bool isBold = false,
    bool isDeduction = false,
    bool isGrand = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isGrand
                  ? _PosInvoicePdfDocumentBuilder._pdfGrandLabelSize
                  : _PosInvoicePdfDocumentBuilder._pdfTotalSize,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            "${isDeduction ? '- ' : ''}${PosInvoicePdfValueFormatter.rupees(amount.abs())}",
            style: pw.TextStyle(
              fontSize: isGrand
                  ? _PosInvoicePdfDocumentBuilder._pdfGrandValueSize
                  : _PosInvoicePdfDocumentBuilder._pdfTotalSize,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfPaymentBlock(PosInvoiceModel invoice) {
    final totalCashPaid = invoice.totalPaid;
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    final hasChangeSettlement = invoice.changeSettlementMethod != null &&
        invoice.changeSettlementAmount > posInvoiceMoneyEpsilon;

    final payments = <Map<String, dynamic>>[
      if (invoice.cashPaid > 0) {'label': 'Cash', 'amount': invoice.cashPaid},
      if (invoice.upiPaid > 0)
        {'label': PosPaymentLabels.upi, 'amount': invoice.upiPaid},
      if (invoice.cardPaid > 0) {'label': 'Card', 'amount': invoice.cardPaid},
      if (invoice.advancePaid > 0)
        {'label': 'Advance', 'amount': invoice.advancePaid},
      if (invoice.dueCollectionPaid > 0)
        {'label': 'Due Collection', 'amount': invoice.dueCollectionPaid},
    ];

    final hasDue = invoice.balanceDue > posInvoiceMoneyEpsilon;
    final isPaid = !hasDue;

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: _PosInvoicePdfDocumentBuilder._pdfBorderColor, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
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
                  fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                ),
              ),
              if (isPaid)
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.green100,
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Text(
                    ' FULLY PAID',
                    style: pw.TextStyle(
                      fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green800,
                    ),
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 8),
          if (payments.isNotEmpty) ...[
            pw.Wrap(
              spacing: 12,
              runSpacing: 6,
              children: payments.map((payment) {
                return pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _PosInvoicePdfDocumentBuilder._pdfSoftFillColor,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(4)),
                    border: pw.Border.all(
                        color:
                            _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
                        width: 0.5),
                  ),
                  child: pw.RichText(
                    text: pw.TextSpan(
                      children: [
                        pw.TextSpan(
                          text: "${payment['label']}:  ",
                          style: const pw.TextStyle(
                            fontSize:
                                _PosInvoicePdfDocumentBuilder._pdfBodySize,
                            color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                          ),
                        ),
                        pw.TextSpan(
                          text: PosInvoicePdfValueFormatter.rupees(
                            payment['amount'] as double,
                          ),
                          style: pw.TextStyle(
                            fontSize:
                                _PosInvoicePdfDocumentBuilder._pdfBodySize,
                            fontWeight: pw.FontWeight.bold,
                            color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            pw.SizedBox(height: 10),
          ],
          if (duePaymentDateLabel != null) ...[
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(duePaymentDateLabel,
                    style: pw.TextStyle(
                        fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                        fontWeight: pw.FontWeight.bold,
                        color: _PosInvoicePdfDocumentBuilder._pdfTextColor)),
                pw.Text(
                    DateFormat('dd MMM yyyy').format(invoice.lastDuePaymentAt!),
                    style: pw.TextStyle(
                        fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                        fontWeight: pw.FontWeight.bold,
                        color: _PosInvoicePdfDocumentBuilder._pdfTextColor)),
              ],
            ),
            pw.SizedBox(height: 8),
          ],
          if (hasChangeSettlement) ...[
            _pdfChangeSettlementBlock(invoice),
            pw.SizedBox(height: 10),
          ],
          if (payments.length > 1) ...[
            pw.Divider(
                color: _PosInvoicePdfDocumentBuilder._pdfLightBorderColor,
                thickness: 0.5),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Total Paid',
                  style: const pw.TextStyle(
                    fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                    color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                  ),
                ),
                pw.Text(
                  PosInvoicePdfValueFormatter.rupees(totalCashPaid),
                  style: pw.TextStyle(
                    fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                    fontWeight: pw.FontWeight.bold,
                    color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
          ],
          pw.Divider(
              color: _PosInvoicePdfDocumentBuilder._pdfBorderColor,
              thickness: 0.8),
          pw.SizedBox(height: 6),
          if (hasDue) ...[
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Balance Outstanding',
                      style: pw.TextStyle(
                        fontSize: _PosInvoicePdfDocumentBuilder._pdfBodySize,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.red700,
                      ),
                    ),
                    if (invoice.promiseDate != null)
                      pw.Text(
                        'Pay by: ${invoice.promiseDate!.day.toString().padLeft(2, '0')}/${invoice.promiseDate!.month.toString().padLeft(2, '0')}/${invoice.promiseDate!.year}',
                        style: const pw.TextStyle(
                          fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
                          color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
                        ),
                      ),
                  ],
                ),
                pw.Text(
                  PosInvoicePdfValueFormatter.rupees(invoice.balanceDue),
                  style: pw.TextStyle(
                    fontSize: _PosInvoicePdfDocumentBuilder._pdfGrandValueSize,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _pdfChangeSettlementBlock(PosInvoiceModel invoice) {
    final method = invoice.changeSettlementMethod;
    final amount = invoice.changeSettlementAmount;
    final settlementLabel = _changeSettlementLabel(method);
    final sourceLabel = _paymentModeLabel(invoice.changeSettlementPaymentMode);
    final isRefundPayable = method == RefundMethod.refundPayable;

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: isRefundPayable ? PdfColors.green50 : PdfColors.amber50,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(
          color: isRefundPayable ? PdfColors.green700 : PdfColors.amber800,
          width: 0.65,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'EXCESS PAYMENT SETTLEMENT',
            style: pw.TextStyle(
              fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
              fontWeight: pw.FontWeight.bold,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
            ),
          ),
          pw.SizedBox(height: 5),
          _pdfMiniSettlementRow(
            'Excess Amount',
            PosInvoicePdfValueFormatter.rupees(amount),
          ),
          _pdfMiniSettlementRow('Settlement', settlementLabel),
          if (sourceLabel.isNotEmpty)
            _pdfMiniSettlementRow('Received Through', sourceLabel),
        ],
      ),
    );
  }

  pw.Widget _pdfMiniSettlementRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: _PosInvoicePdfDocumentBuilder._pdfLabelSize,
              fontWeight: pw.FontWeight.bold,
              color: _PosInvoicePdfDocumentBuilder._pdfTextColor,
            ),
          ),
        ],
      ),
    );
  }

  String _changeSettlementLabel(RefundMethod? method) {
    switch (method) {
      case RefundMethod.cash:
        return 'Returned to customer in Cash';
      case RefundMethod.upi:
        return 'Returned to customer through UPI';
      case RefundMethod.refundPayable:
        return 'Added to Customer Refund Payable';
      case null:
        return '';
    }
  }

  String _paymentModeLabel(PaymentMode? mode) {
    switch (mode) {
      case PaymentMode.cash:
        return 'Cash';
      case PaymentMode.upi:
        return PosPaymentLabels.upi;
      case PaymentMode.card:
        return 'Card';
      case PaymentMode.advance:
        return 'Customer Advance';
      case null:
        return '';
    }
  }
}
