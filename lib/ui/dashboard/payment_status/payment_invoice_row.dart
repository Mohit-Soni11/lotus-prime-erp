import '../../../theme/dashboard/dashboard_palette.dart';
import '../../../theme/lotus_tokens.dart';
import '../../shared/workspace_card_motion.dart';
import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:flutter/material.dart';

import '../../../logic/dashboard/payment_status/payment_status_logic.dart';
import '../../../models/dashboard/payment_bill_item.dart';
import '../../../theme/dashboard/payment_status/payment_status_theme.dart';

class PaymentInvoiceRow extends StatelessWidget {
  const PaymentInvoiceRow({
    super.key,
    required this.bill,
    required this.onOpenCustomer,
    required this.onOpenInvoice,
  });

  final PaymentBillItem bill;
  final ValueChanged<int> onOpenCustomer;
  final VoidCallback onOpenInvoice;

  static double extent(BuildContext context) =>
      28 + MediaQuery.textScalerOf(context).scale(14) * 5.65;

  @override
  Widget build(BuildContext context) {
    final accent = PaymentStatusColors.accentFor(bill.status);
    final name = Text(bill.customerName,
        style: DashboardPalette.body,
        maxLines: 1,
        overflow: TextOverflow.ellipsis);
    return SizedBox(
        height: extent(context),
        child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: WorkspaceCardMotion(
                radius: LotusLayout.radius,
                accent: accent,
                child: Material(
                    color: PaymentStatusColors.rowBg,
                    shape: RoundedRectangleBorder(
                        borderRadius: LotusLayout.radius,
                        side: BorderSide(color: accent.withValues(alpha: .56))),
                    child: InkWell(
                      key: ValueKey('open-invoice-${bill.billId}'),
                      borderRadius: LotusLayout.radius,
                      onTap: onOpenInvoice,
                      child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(children: [
                                  CircleAvatar(
                                      radius: 16,
                                      backgroundColor:
                                          PaymentStatusColors.accentDimFor(
                                              bill.status),
                                      child: FittedBox(
                                          child: Text(bill.customerInitials,
                                              style:
                                                  DashboardPalette.caption))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        if (bill.customerId == null)
                                          name
                                        else
                                          InkWell(
                                              key: ValueKey(
                                                  'open-customer-${bill.billId}'),
                                              onTap: () => onOpenCustomer(
                                                  bill.customerId!),
                                              child: name),
                                        Row(children: [
                                          Flexible(child: LayoutBuilder(
                                              builder: (context, constraints) {
                                            final invoice =
                                                'Invoice ${bill.billNo}';
                                            final compact = constraints
                                                    .maxWidth <
                                                MediaQuery.textScalerOf(context)
                                                    .scale(155);
                                            return Tooltip(
                                                message: invoice,
                                                child: Text(
                                                    compact
                                                        ? '#${bill.billNo}'
                                                        : invoice,
                                                    style: DashboardPalette
                                                        .caption,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis));
                                          })),
                                          const SizedBox(width: 3),
                                          const Icon(Icons.north_east_rounded,
                                              size: 14,
                                              color: DashboardPalette.ink),
                                        ]),
                                      ])),
                                  const SizedBox(width: 4),
                                  ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 80),
                                      child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: _statusBadge())),
                                ]),
                                Row(children: [
                                  _amount('Total', bill.totalAmount),
                                  const SizedBox(width: 6),
                                  _amount('Paid', bill.paidAmount),
                                  if (bill.dueAmount >
                                      RupeePrecision.tolerance) ...[
                                    const SizedBox(width: 6),
                                    _amount('DUE', bill.dueAmount),
                                  ]
                                ]),
                              ])),
                    )))));
  }

  Widget _amount(String label, double value) {
    final amount = PaymentStatusLogic.formatAmountFull(value);
    return Expanded(
        child: Tooltip(
            message: '$label  $amount',
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: DashboardPalette.caption, maxLines: 1),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(amount, style: DashboardPalette.body)),
            ])));
  }

  Widget _statusBadge() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: PaymentStatusStyles.badgeDecoration(bill.status),
      child: Text(PaymentStatusColors.badgeLabelFor(bill.status),
          style: DashboardPalette.caption));
}
