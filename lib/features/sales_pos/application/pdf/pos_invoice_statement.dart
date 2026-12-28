import 'package:intl/intl.dart';

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_pdf_value_formatter.dart';

/// Classic and Standard print the same invoice values with different layouts.
class InvoiceStatementLine {
  const InvoiceStatementLine(this.label, this.value,
      {this.strong = false, this.dividerBefore = false});

  final String label;
  final String value;
  final bool strong;
  final bool dividerBefore;
}

class PosInvoiceStatement {
  const PosInvoiceStatement._(this.lines, this.total);
  final List<InvoiceStatementLine> lines;
  final InvoiceStatementLine total;

  static String amount(double value) =>
      '₹${PosInvoicePdfValueFormatter.amount(value)}';

  static List<InvoiceStatementLine> receipts(PosInvoiceModel invoice) {
    final payments = PosInvoiceFinancialBreakdown.payments(invoice);
    return [
      if (payments.isEmpty)
        const InvoiceStatementLine('Payment Received', 'None'),
      for (final item in payments)
        InvoiceStatementLine(_paymentLabel(item.label), amount(item.amount)),
    ];
  }

  static String _paymentLabel(String label) => switch (label) {
        'Cash' => 'Cash Received',
        'UPI' => 'UPI Received',
        'Card' => 'Card Payment Received',
        'Customer Advance' => 'Advance Applied',
        'Due Collection' => 'Due Payment Received',
        _ => label,
      };

  static InvoiceStatementLine? collectionDate(
      PosInvoiceModel invoice, DateFormat format) {
    final label = PosInvoiceFinancialBreakdown.duePaymentDateLabel(invoice);
    return label == null
        ? null
        : InvoiceStatementLine(label, format.format(invoice.lastDuePaymentAt!),
            strong: true);
  }

  static PosInvoiceStatement bill(PosInvoiceModel invoice,
      {required bool showGstBreakup}) {
    final makingCharge = invoice.totalMakingCharge;
    final showMaking = makingCharge > posInvoiceMoneyEpsilon &&
        makingCharge <= invoice.grossAmount + posInvoiceMoneyEpsilon;
    final isTaxInvoice = invoice.billType == BillType.gst;
    final hasGst = isTaxInvoice && invoice.totalGst > posInvoiceMoneyEpsilon;
    final hasExchange = invoice.billingMode != BillingMode.wholesale &&
        invoice.totalTradeInDeduction > posInvoiceMoneyEpsilon;
    final hasCrossMetal = invoice.billingMode != BillingMode.wholesale &&
        invoice.crossMetalAdjustmentDeduction.abs() > posInvoiceMoneyEpsilon;
    final hasRoundOff = invoice.roundOffAmount.abs() > posInvoiceMoneyEpsilon;
    final hasAdjustments = hasExchange || hasCrossMetal || hasRoundOff;

    final lines = <InvoiceStatementLine>[
      if (showMaking) ...[
        InvoiceStatementLine(
            'Jewellery Value', amount(invoice.grossAmount - makingCharge)),
        InvoiceStatementLine(
          invoice.billingMode == BillingMode.wholesale
              ? 'Labour Charges'
              : 'Making Charges',
          amount(makingCharge),
        ),
      ] else
        InvoiceStatementLine('Jewellery Value', amount(invoice.grossAmount)),
      if (invoice.discountAmount > posInvoiceMoneyEpsilon)
        InvoiceStatementLine('Discount', '- ${amount(invoice.discountAmount)}'),
      if (isTaxInvoice) ...[
        InvoiceStatementLine('Taxable Value', amount(invoice.taxableAmount),
            strong: true, dividerBefore: true),
        if (hasGst) ...[
          if (showGstBreakup) ...[
            if (invoice.hasIgstBreakup)
              InvoiceStatementLine(
                  _taxLabel('IGST', invoice.igst, invoice.taxableAmount),
                  amount(invoice.igst))
            else ...[
              if (invoice.cgst > posInvoiceMoneyEpsilon)
                InvoiceStatementLine(
                    _taxLabel('CGST', invoice.cgst, invoice.taxableAmount),
                    amount(invoice.cgst)),
              if (invoice.sgst > posInvoiceMoneyEpsilon)
                InvoiceStatementLine(
                    _taxLabel('SGST', invoice.sgst, invoice.taxableAmount),
                    amount(invoice.sgst)),
            ],
          ],
          InvoiceStatementLine(
            _taxLabel(
                invoice.hasIgstBreakup && !showGstBreakup
                    ? 'IGST'
                    : 'Total GST',
                invoice.totalGst,
                invoice.taxableAmount),
            amount(invoice.totalGst),
            strong: true,
          ),
        ],
      ],
      if (hasAdjustments)
        InvoiceStatementLine('Grand Total', amount(invoice.grandTotal),
            strong: true, dividerBefore: true),
      if (hasExchange)
        InvoiceStatementLine('Metal Exchange Adjustment',
            '- ${amount(invoice.totalTradeInDeduction)}'),
      if (hasCrossMetal)
        InvoiceStatementLine('Cross-Metal Adjustment',
            '${invoice.crossMetalAdjustmentDeduction < 0 ? '+' : '-'} ${amount(invoice.crossMetalAdjustmentDeduction.abs())}'),
      if (hasRoundOff)
        InvoiceStatementLine(
          'Round-Off Adjustment',
          '${invoice.roundOffAmount < 0 ? '- ' : '+ '}${amount(invoice.roundOffAmount.abs())}',
        ),
    ];
    return PosInvoiceStatement._(
        lines,
        hasAdjustments
            ? InvoiceStatementLine(
                invoice.netPayable < -posInvoiceDueEpsilon
                    ? 'REFUND PAYABLE'
                    : 'AMOUNT PAYABLE',
                amount(invoice.netPayable.abs()))
            : InvoiceStatementLine('GRAND TOTAL', amount(invoice.grandTotal)));
  }

  static String _taxLabel(String name, double tax, double taxable) {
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
}
