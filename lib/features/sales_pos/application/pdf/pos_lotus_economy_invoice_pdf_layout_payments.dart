part of 'pos_lotus_economy_invoice_pdf_layout.dart';

extension _PosLotusEconomyInvoicePdfLayoutPayments
    on PosLotusEconomyInvoicePdfLayout {
  pw.Widget _totalsAndPayment(PosInvoiceModel invoice) {
    final payments = PosInvoiceFinancialBreakdown.payments(invoice);
    final duePaymentDateLabel =
        PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    final summaryRows = PosInvoiceFinancialBreakdown.summaryRows(
      invoice,
      showGstBreakup: _showGstBreakup(invoice),
    );
    final statusColor = PosInvoiceDetails.statusColor(invoice);

    if (suppressPaymentSettlement) {
      return _invoiceTotalsBox(summaryRows);
    }

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _box(
            title: 'PAYMENT RECEIVED',
            children: [
              if (payments.isEmpty)
                _keyLine('Payment Modes', 'No Payment Recorded')
              else
                for (final payment in payments)
                  _keyLine(payment.label, _amount(payment.amount)),
              _divider(),
              _keyLine(
                PosInvoiceFinancialBreakdown.totalPaymentApplied,
                _amount(invoice.totalPaid),
                strong: true,
                labelColor: PosInvoiceDetails.appliedColor(invoice),
                valueColor: PosInvoiceDetails.appliedColor(invoice),
              ),
              _keyLine(
                'Payment Status',
                status.label,
                strong: true,
                valueColor: statusColor,
              ),
              if (duePaymentDateLabel != null)
                _keyLine(
                  duePaymentDateLabel,
                  PosLotusEconomyInvoicePdfLayout._dateFormat
                      .format(invoice.lastDuePaymentAt!),
                  strong: true,
                ),
              if (status.isDue)
                _keyLine(
                  PosInvoiceFinancialBreakdown.dueBalance,
                  _amount(invoice.balanceDue),
                  strong: true,
                  labelColor: PosLotusEconomyInvoicePdfLayout._danger,
                  valueColor: PosLotusEconomyInvoicePdfLayout._danger,
                ),
              if (status.isDue && invoice.promiseDate != null)
                _keyLine(
                  PosInvoiceFinancialBreakdown.paymentDueBy,
                  PosLotusEconomyInvoicePdfLayout._dateFormat
                      .format(invoice.promiseDate!),
                  strong: true,
                  valueColor: PosLotusEconomyInvoicePdfLayout._danger,
                ),
              if (invoice.changeSettlementAmount > 0.005)
                _keyLine(
                  'Excess Payment Settlement',
                  _amount(invoice.changeSettlementAmount),
                  strong: true,
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _box(
            title: 'INVOICE TOTALS',
            children: _invoiceTotalRows(summaryRows),
          ),
        ),
      ],
    );
  }

  pw.Widget _invoiceTotalsBox(
    List<PosInvoiceAmountSummaryEntry> summaryRows,
  ) {
    return _box(
      title: 'INVOICE TOTALS',
      children: _invoiceTotalRows(summaryRows),
    );
  }

  List<pw.Widget> _invoiceTotalRows(
    List<PosInvoiceAmountSummaryEntry> summaryRows,
  ) {
    return [
      for (final row in summaryRows) ...[
        if (row.isEmphasized) _divider(),
        _keyLine(
          row.label,
          _summaryAmount(row),
          strong: row.isEmphasized,
        ),
      ],
    ];
  }

  pw.Widget _compactPolicyBlock(PosInvoiceModel invoice) {
    final lines = _policyLines(invoice);
    return _box(
      title: 'TERMS',
      children: lines.take(5).map(_policyLine).toList(growable: false),
    );
  }

  pw.Widget _policyLine(String value) {
    final style = pw.TextStyle(
      fontSize: 10.3,
      color: PosLotusEconomyInvoicePdfLayout._ink,
      fontWeight: pw.FontWeight.bold,
    );
    final renderer = textRenderer;
    if (renderer == null || value.trim().isEmpty) {
      return _smallText(value);
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: renderer.text(value, style: style, maxWidth: 500),
    );
  }
}
