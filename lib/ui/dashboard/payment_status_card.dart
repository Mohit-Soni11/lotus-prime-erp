import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import '../../theme/lotus_tokens.dart';
import 'payment_status/payment_pages.dart';

import 'package:flutter/material.dart';

import '../../logic/dashboard/payment_status/payment_status_logic.dart';
import '../../models/dashboard/payment_status_model.dart';
import '../../repositories/dashboard/payment_status_repository.dart';
import '../../theme/dashboard/payment_status/payment_status_theme.dart';
import 'payment_status/collected_flip_card.dart';

class PaymentStatusCard extends StatefulWidget {
  const PaymentStatusCard({
    super.key,
    required this.onOpenCustomer,
    required this.onOpenInvoice,
    this.repository,
  });

  final ValueChanged<int> onOpenCustomer;
  final void Function(int billId, int? customerId) onOpenInvoice;
  final PaymentStatusRepository? repository;

  @override
  State<PaymentStatusCard> createState() => _PaymentStatusCardState();
}

class _PaymentStatusCardState extends State<PaymentStatusCard> {
  late final PaymentStatusLogic _logic;

  @override
  void initState() {
    super.initState();
    _logic = PaymentStatusLogic(repository: widget.repository);
  }

  @override
  void dispose() {
    _logic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DashboardPalette.panel,
      padding: const EdgeInsets.all(16),
      child: ListenableBuilder(
        listenable: _logic,
        builder: (context, _) {
          final data = _logic.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(data.summary.totalBills),
              const SizedBox(height: 16),
              if (_logic.hasError)
                _buildError()
              else if (_logic.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: SingleChildScrollView(
                        primary: false,
                        child: CollectedFlipCard(summary: data.summary))),
                const SizedBox(height: 16),
                _buildTabs(data.activeTab),
                const SizedBox(height: 12),
                Flexible(
                    child: PaymentPages(
                        key: ValueKey(data.activeTab),
                        data: data,
                        onOpenCustomer: widget.onOpenCustomer,
                        onOpenInvoice: widget.onOpenInvoice)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(int billCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.payments_outlined,
                color: DashboardPalette.gold, size: 20),
            SizedBox(width: 9),
            Flexible(
              child: Text('PAYMENT STATUS',
                  style: DashboardPalette.section,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          billCount == 1
              ? '1 invoice issued today'
              : '$billCount invoices issued today',
          style: PaymentStatusStyles.dateStyle,
        ),
      ],
    );
  }

  Widget _buildTabs(PaymentFilterTab activeTab) {
    return Row(
      children: [
        for (final tab in PaymentFilterTab.values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('payment-tab-${tab.name}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _logic.setTab(tab),
                  child: AnimatedContainer(
                    height: PaymentStatusStyles.tabHeight,
                    duration: LotusLayout.transition(context),
                    decoration: BoxDecoration(
                      color: tab == activeTab
                          ? _tabColor(tab).withValues(alpha: 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: tab == activeTab
                            ? _tabColor(tab).withValues(alpha: 0.5)
                            : PaymentStatusColors.tabBorder,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      tab.name.toUpperCase(),
                      style: PaymentStatusStyles.tabStyle.copyWith(
                        color: tab == activeTab
                            ? _tabColor(tab)
                            : PaymentStatusColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Color _tabColor(PaymentFilterTab tab) => switch (tab) {
        PaymentFilterTab.all => PaymentStatusColors.accentGold,
        PaymentFilterTab.due => PaymentStatusColors.amountDue,
        PaymentFilterTab.paid => PaymentStatusColors.amountPaid,
      };

  Widget _buildError() => Center(
        child: Column(
          children: [
            const Text('Payment status could not be loaded.',
                style: PaymentStatusStyles.emptyStyle),
            TextButton(
                style:
                    TextButton.styleFrom(foregroundColor: DashboardPalette.ink),
                onPressed: _logic.retry,
                child: const Text('Retry')),
          ],
        ),
      );
}
