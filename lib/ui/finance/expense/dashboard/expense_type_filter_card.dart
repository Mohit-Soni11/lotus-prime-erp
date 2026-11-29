import 'package:flutter/material.dart';

import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';

class ExpenseTypeFilterCard extends StatelessWidget {
  const ExpenseTypeFilterCard({
    super.key,
    required this.type,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final ExpenseBookType type;
  final double amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, accent, icon) = switch (type) {
      ExpenseBookType.business => (
          ExpenseDashboardTokens.goldSoft,
          ExpenseDashboardTokens.gold,
          Icons.storefront_rounded,
        ),
      ExpenseBookType.personal => (
          ExpenseDashboardTokens.blueSoft,
          ExpenseDashboardTokens.blue,
          Icons.person_outline_rounded,
        ),
      ExpenseBookType.stock => (
          ExpenseDashboardTokens.purpleSoft,
          ExpenseDashboardTokens.purple,
          Icons.inventory_2_outlined,
        ),
    };

    return Semantics(
      button: true,
      selected: selected,
      label: 'Show ${type.label} expenses',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: ValueKey('expense-overview-${type.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 85,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? accent : Colors.transparent,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(children: [
              Icon(icon, size: 26, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(type.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ExpenseDashboardTokens.title(13)),
                    Text(ExpenseModel.formatAmount(amount),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ExpenseDashboardTokens.title(16)),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 18, color: accent),
            ]),
          ),
        ),
      ),
    );
  }
}
