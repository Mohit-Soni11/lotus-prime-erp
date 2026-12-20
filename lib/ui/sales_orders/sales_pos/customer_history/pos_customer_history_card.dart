import 'package:flutter/material.dart';

import '../../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../finance/due_collection_entry/due_collection_entry_screen.dart';
import 'pos_advance_invoice_section.dart';
import 'pos_customer_history_formatters.dart';
part 'pos_customer_history_card_metrics.dart';

class PosCustomerHistoryCard extends StatelessWidget {
  final PosBillingController ctrl;

  const PosCustomerHistoryCard({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.isLoadingHistory) {
      return const _HistoryShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HistoryHeader(customerType: 'Loading'),
            SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: SalesPosColors.brandGold,
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Loading customer account...',
                  style: TextStyle(
                    color: SalesPosColors.textDark,
                    fontSize: SalesPosStyles.fontBody,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final history = ctrl.customerHistory;
    if (history == null) {
      return const _HistoryShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HistoryHeader(customerType: 'New'),
            SizedBox(height: 12),
            _EmptyHistoryNotice(),
          ],
        ),
      );
    }

    final totalBills = history.bills.length;
    final dueBills = history.dues;
    final outstanding = history.outstanding;
    final hasDue = outstanding > 0.005;
    final activeAdvanceOrders = history.advanceOrders
        .where((order) => order.isPending || order.isReady)
        .toList(growable: false);
    final hasAdvance = activeAdvanceOrders.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SalesPosColors.customerCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasDue
              ? SalesPosColors.danger.withValues(alpha: 0.38)
              : SalesPosColors.brandGold.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HistoryHeader(customerType: history.type),
          const SizedBox(height: 12),
          _MetricGrid(
            tiles: [
              _MetricTile(
                icon: Icons.receipt_long_rounded,
                label: 'Total Bills',
                value: '$totalBills',
              ),
              _MetricTile(
                icon: Icons.access_time_rounded,
                label: 'Last Visit',
                value: PosCustomerHistoryFormatters.lastVisit(history.bills),
              ),
              _MetricTile(
                icon: hasDue
                    ? Icons.error_outline_rounded
                    : Icons.verified_rounded,
                label: 'Account',
                value: hasDue
                    ? PosCustomerHistoryFormatters.amount(outstanding)
                    : 'Settled',
                valueColor:
                    hasDue ? SalesPosColors.danger : SalesPosColors.success,
              ),
              _MetricTile(
                icon: hasDue
                    ? Icons.pending_actions_rounded
                    : Icons.check_circle_outline_rounded,
                label: 'Due',
                value: _invoiceCountLabel(dueBills.length),
                valueColor:
                    hasDue ? SalesPosColors.danger : SalesPosColors.success,
              ),
              _MetricTile(
                icon: Icons.event_note_rounded,
                label: 'Advance',
                value: hasAdvance
                    ? _invoiceCountLabel(activeAdvanceOrders.length)
                    : '0 invoices',
                valueColor: hasAdvance
                    ? SalesPosColors.brandGold
                    : SalesPosColors.textDark,
              ),
            ],
          ),
          if (hasAdvance) ...[
            const SizedBox(height: 10),
            PosAdvanceInvoiceSection(
              controller: ctrl,
              orders: activeAdvanceOrders,
            ),
          ],
          if (hasDue) ...[
            const SizedBox(height: 10),
            _DueSummary(
              customerName: history.name,
              customerId: history.id,
              mobile: history.mobile,
              dueBills: dueBills,
              totalOutstanding: outstanding,
              onReturned: ctrl.refreshSelectedCustomerHistory,
            ),
          ],
        ],
      ),
    );
  }

  static String _invoiceCountLabel(int count) {
    return count == 1 ? '1 invoice' : '$count invoices';
  }
}

class _HistoryShell extends StatelessWidget {
  final Widget child;

  const _HistoryShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SalesPosColors.customerCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: SalesPosColors.brandGold.withValues(alpha: 0.24),
          width: 1.2,
        ),
      ),
      child: child,
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  final String customerType;

  const _HistoryHeader({required this.customerType});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: SalesPosColors.brandGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: SalesPosColors.brandGold.withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.manage_history_rounded,
            size: 21,
            color: SalesPosColors.brandGold,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CUSTOMER ACCOUNT',
                style: SalesPosStyles.highVisHeader,
              ),
              SizedBox(height: 2),
              Text(
                'Invoices, advance bookings, visits and due status',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SalesPosColors.textDark,
                  fontSize: SalesPosStyles.fontBody,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: SalesPosColors.brandGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: SalesPosColors.brandGold.withValues(alpha: 0.28),
            ),
          ),
          child: Text(
            customerType.toUpperCase(),
            style: const TextStyle(
              color: SalesPosColors.goldHoverDark,
              fontSize: SalesPosStyles.fontLabel,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyHistoryNotice extends StatelessWidget {
  const _EmptyHistoryNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: SalesPosColors.formInputBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SalesPosColors.bodyBorder),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.person_add_alt_1_rounded,
            size: 17,
            color: SalesPosColors.textDark,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'First invoice for this customer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: SalesPosColors.textDark,
                fontSize: SalesPosStyles.fontBody,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
