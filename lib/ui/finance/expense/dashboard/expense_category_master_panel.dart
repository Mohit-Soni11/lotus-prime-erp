import 'package:flutter/material.dart';

import '../../../../features/finance/expense/reporting/expense_report_document.dart';
import '../../../../features/finance/expense/reporting/expense_report_snapshot.dart';
import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_report_widgets.dart';

class ExpenseCategoryMasterPanel extends StatelessWidget {
  const ExpenseCategoryMasterPanel({
    super.key,
    required this.controller,
    required this.scope,
    required this.onScopeChanged,
  });

  final ExpenseController controller;
  final ExpenseBookType? scope;
  final ValueChanged<ExpenseBookType?> onScopeChanged;

  @override
  Widget build(BuildContext context) {
    final snapshot = ExpenseReportSnapshot(
      kind: ExpenseReportKind.categories,
      date: controller.activeDate,
      periodCaption: controller.headerLabel,
      source: controller.periodItems,
      scope: scope,
    );
    final catalog = [
      for (final category in ExpenseCategory.values)
        if (category != ExpenseCategory.girviGiven)
          (category: category, label: category.displayLabel),
      ...controller.customCategories,
    ];
    return ExpenseReportSurface(
      title: 'Category Master',
      subtitle: 'Categories and activity for ${controller.headerLabel}',
      scope: scope,
      onScopeChanged: onScopeChanged,
      buildReport: () => ExpenseReportDocument(snapshot,
          categoryCatalog: catalog
              .where((item) =>
                  scope == null ||
                  expenseBookTypeForCategory(item.category) == scope)
              .toList(growable: false)),
      isLoading: controller.isLoading,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final type in ExpenseBookType.values)
          if (scope == null || scope == type) ...[
            Text(type.label, style: ExpenseDashboardTokens.title(17)),
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final item in catalog)
                if (expenseBookTypeForCategory(item.category) == type)
                  _CategoryCard(
                    label: item.label,
                    category: item.category,
                    custom: controller.customCategories.contains(item),
                    items: snapshot.entries,
                  ),
            ]),
            const SizedBox(height: 22),
          ],
      ]),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.label,
    required this.category,
    required this.custom,
    required this.items,
  });

  final String label;
  final ExpenseCategory category;
  final bool custom;
  final List<ExpenseModel> items;

  @override
  Widget build(BuildContext context) {
    final matching = items.where((item) =>
        item.category == category &&
        (!custom || item.categoryLabel.toLowerCase() == label.toLowerCase()));
    final count = matching.length;
    final total = matching.fold<double>(0, (sum, item) => sum + item.amount);
    return Container(
      width: 205,
      padding: const EdgeInsets.all(14),
      decoration: ExpenseDashboardTokens.card(
          color: custom
              ? ExpenseDashboardTokens.goldSoft
              : ExpenseDashboardTokens.surface),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ExpenseDashboardTokens.title(14)),
        const SizedBox(height: 6),
        Text('$count entries this period',
            style: ExpenseDashboardTokens.body(12)),
        const SizedBox(height: 5),
        Text(ExpenseModel.formatAmount(total),
            style: ExpenseDashboardTokens.title(15)),
      ]),
    );
  }
}
