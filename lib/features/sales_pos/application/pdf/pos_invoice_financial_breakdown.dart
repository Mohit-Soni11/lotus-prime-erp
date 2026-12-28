import 'package:lotus_erp/core/domain/rupee_precision.dart';
import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../domain/services/pos_payment_labels.dart';

const double posInvoiceMoneyEpsilon = RupeePrecision.tolerance;
const double posInvoiceDueEpsilon = RupeePrecision.tolerance;

class PosInvoicePaymentEntry {
  final String label;
  final double amount;

  const PosInvoicePaymentEntry({
    required this.label,
    required this.amount,
  });
}

class PosInvoiceAmountSummaryEntry {
  final String label;
  final double amount;
  final bool isDeduction;
  final bool isEmphasized;

  const PosInvoiceAmountSummaryEntry({
    required this.label,
    required this.amount,
    this.isDeduction = false,
    this.isEmphasized = false,
  });
}

class PosInvoiceStatusView {
  final String label;
  final bool isDue;
  final bool isPaid;
  final bool isCredit;

  const PosInvoiceStatusView({
    required this.label,
    required this.isDue,
    required this.isPaid,
    required this.isCredit,
  });
}

class PosInvoiceFinancialBreakdown {
  PosInvoiceFinancialBreakdown._();

  static const totalPaymentApplied = 'Total Payment Applied';
  static const dueBalance = 'Due Balance';
  static const paymentDueBy = 'Payment Due By';

  static String? duePaymentDateLabel(PosInvoiceModel invoice) {
    if (invoice.lastDuePaymentAt == null ||
        invoice.dueCollectionPaid <= posInvoiceMoneyEpsilon) {
      return null;
    }
    return hasDue(invoice) ? 'Last Due Payment' : 'Due Cleared On';
  }

  static PosInvoiceStatusView status(PosInvoiceModel invoice) {
    switch (invoice.paymentStatus) {
      case PaymentStatus.paid:
        return const PosInvoiceStatusView(
          label: 'PAID',
          isDue: false,
          isPaid: true,
          isCredit: false,
        );
      case PaymentStatus.due:
        return const PosInvoiceStatusView(
          label: 'DUE',
          isDue: true,
          isPaid: false,
          isCredit: false,
        );
      case PaymentStatus.credit:
        return const PosInvoiceStatusView(
          label: 'CREDIT',
          isDue: false,
          isPaid: false,
          isCredit: true,
        );
    }
  }

  static bool hasDue(PosInvoiceModel invoice) {
    return invoice.paymentStatus == PaymentStatus.due;
  }

  static List<PosInvoicePaymentEntry> payments(PosInvoiceModel invoice) {
    return [
      if (invoice.cashPaid > posInvoiceMoneyEpsilon)
        PosInvoicePaymentEntry(label: 'Cash', amount: invoice.cashPaid),
      if (invoice.upiPaid > posInvoiceMoneyEpsilon)
        PosInvoicePaymentEntry(
          label: PosPaymentLabels.upi,
          amount: invoice.upiPaid,
        ),
      if (invoice.cardPaid > posInvoiceMoneyEpsilon)
        PosInvoicePaymentEntry(label: 'Card', amount: invoice.cardPaid),
      if (invoice.advancePaid > posInvoiceMoneyEpsilon)
        PosInvoicePaymentEntry(
          label: 'Customer Advance',
          amount: invoice.advancePaid,
        ),
      if (invoice.dueCollectionPaid > posInvoiceMoneyEpsilon)
        PosInvoicePaymentEntry(
          label: 'Due Collection',
          amount: invoice.dueCollectionPaid,
        ),
    ];
  }

  static List<PosInvoiceAmountSummaryEntry> summaryRows(
    PosInvoiceModel invoice, {
    required bool showGstBreakup,
  }) {
    final isTaxInvoice = invoice.billType == BillType.gst;
    return [
      PosInvoiceAmountSummaryEntry(
        label: 'Gross Sale Value',
        amount: invoice.grossAmount,
      ),
      if (invoice.discountAmount > posInvoiceMoneyEpsilon)
        PosInvoiceAmountSummaryEntry(
          label: 'Invoice Discount',
          amount: invoice.discountAmount,
          isDeduction: true,
        ),
      if (isTaxInvoice)
        PosInvoiceAmountSummaryEntry(
          label: 'Taxable Value',
          amount: invoice.taxableAmount,
        ),
      if (isTaxInvoice &&
          showGstBreakup &&
          invoice.totalGst > posInvoiceMoneyEpsilon) ...[
        if (invoice.hasIgstBreakup)
          PosInvoiceAmountSummaryEntry(
            label: 'IGST',
            amount: invoice.igst,
          )
        else ...[
          if (invoice.cgst > posInvoiceMoneyEpsilon)
            PosInvoiceAmountSummaryEntry(
              label: 'CGST',
              amount: invoice.cgst,
            ),
          if (invoice.sgst > posInvoiceMoneyEpsilon)
            PosInvoiceAmountSummaryEntry(
              label: 'SGST',
              amount: invoice.sgst,
            ),
        ],
      ],
      if (isTaxInvoice &&
          !showGstBreakup &&
          invoice.totalGst > posInvoiceMoneyEpsilon)
        PosInvoiceAmountSummaryEntry(
          label: combinedGstLabel(invoice),
          amount: invoice.totalGst,
        ),
      if (invoice.totalTradeInDeduction > posInvoiceMoneyEpsilon)
        PosInvoiceAmountSummaryEntry(
          label: 'Customer Metal Settlement',
          amount: invoice.totalTradeInDeduction,
          isDeduction: true,
        ),
      if (invoice.crossMetalAdjustmentDeduction > posInvoiceMoneyEpsilon)
        PosInvoiceAmountSummaryEntry(
          label: 'Cross-Metal Settlement',
          amount: invoice.crossMetalAdjustmentDeduction,
          isDeduction: true,
        ),
      if (invoice.roundOffAmount.abs() > posInvoiceMoneyEpsilon)
        PosInvoiceAmountSummaryEntry(
          label: 'Rounding Adjustment',
          amount: invoice.roundOffAmount.abs(),
          isDeduction: invoice.roundOffAmount < 0,
        ),
      PosInvoiceAmountSummaryEntry(
        label: invoice.netPayable < -posInvoiceDueEpsilon
            ? 'Refund Payable'
            : 'Net Payable',
        amount: invoice.netPayable.abs(),
        isEmphasized: true,
      ),
    ];
  }

  static String paymentModeSummary(PosInvoiceModel invoice) {
    final labels = payments(invoice).map((entry) => entry.label).toList();
    return labels.isEmpty ? 'No Payment Recorded' : labels.join(' + ');
  }

  static String combinedGstLabel(PosInvoiceModel invoice) {
    final tax = invoice.hasIgstBreakup ? 'IGST' : 'GST';
    final taxableValue = invoice.taxableAmount.abs();
    final gstValue = invoice.totalGst.abs();
    if (taxableValue <= posInvoiceMoneyEpsilon ||
        gstValue <= posInvoiceMoneyEpsilon) {
      return tax;
    }

    final rate = (gstValue / taxableValue) * 100;
    if (!rate.isFinite || rate <= 0) return tax;
    return '$tax ${_compactRate(rate)}%';
  }

  static String _compactRate(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.0001) {
      return rounded.toStringAsFixed(0);
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
