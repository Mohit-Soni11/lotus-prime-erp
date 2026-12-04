import 'package:flutter/material.dart';

import '../../../../logic/finance/expense/expense_available_balance_controller.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_dashboard_tokens.dart';

class ExpenseAvailableBalanceCard extends StatelessWidget {
  const ExpenseAvailableBalanceCard({
    super.key,
    required this.controller,
  });

  final ExpenseAvailableBalanceController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Container(
          padding: const EdgeInsets.all(18),
          decoration: ExpenseDashboardTokens.card(
            color: ExpenseDashboardTokens.goldSoft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(children: [
                Icon(Icons.account_balance_wallet_rounded,
                    color: ExpenseDashboardTokens.gold, size: 23),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Current Available Balance',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: ExpenseDashboardTokens.ink,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              if (controller.error != null) ...[
                Text(controller.error!, style: ExpenseDashboardTokens.body(13)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: controller.retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                  ),
                ),
              ] else ...[
                Text(
                  _amount(controller.totalBalance),
                  key: const ValueKey('expense-total-available-balance'),
                  style: ExpenseDashboardTokens.title(25),
                ),
                const Divider(height: 24, color: ExpenseDashboardTokens.line),
                _balanceRow('Cash', controller.cashBalance),
                const SizedBox(height: 8),
                _balanceRow('Bank', controller.bankBalance),
                if (controller.unassignedDigitalBalance != null &&
                    controller.unassignedDigitalBalance != 0) ...[
                  const SizedBox(height: 8),
                  _balanceRow(
                    'Unassigned digital',
                    controller.unassignedDigitalBalance,
                  ),
                ],
              ],
            ],
          ),
        ),
      );

  Widget _balanceRow(String label, double? amount) => Row(children: [
        Expanded(child: Text(label, style: ExpenseDashboardTokens.body(13))),
        Text(_amount(amount), style: ExpenseDashboardTokens.title(14)),
      ]);

  String _amount(double? value) =>
      value == null ? '—' : ExpenseModel.formatAmount(value);
}
