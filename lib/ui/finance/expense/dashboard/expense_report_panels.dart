import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';

class ExpenseReportPanel extends StatelessWidget {
  const ExpenseReportPanel({super.key, required this.controller});

  final ExpenseController controller;

  @override
  Widget build(BuildContext context) {
    final items = controller.periodItems;
    final total = items.fold<double>(0, (sum, item) => sum + item.amount);
    final byCategory = <String, List<ExpenseModel>>{};
    for (final item in items) {
      byCategory.putIfAbsent(item.categoryLabel, () => []).add(item);
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => _sum(b.value).compareTo(_sum(a.value)));
    return _ReportSurface(
      title: 'Expense Report',
      subtitle: controller.headerLabel,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _ReportMetrics(items: items),
        const SizedBox(height: 22),
        Text('Category Breakdown', style: ExpenseDashboardTokens.title(17)),
        const SizedBox(height: 10),
        if (categories.isEmpty)
          const _EmptyReport()
        else
          for (final category in categories)
            _BreakdownRow(
              name: category.key,
              count: category.value.length,
              amount: _sum(category.value),
              share: total == 0 ? 0 : _sum(category.value) / total,
            ),
        const SizedBox(height: 20),
        Text('Payment Modes', style: ExpenseDashboardTokens.title(17)),
        const SizedBox(height: 10),
        for (final entry in controller.summary.paymentBreakdown)
          _BreakdownRow(
            name: entry.paymentModeLabel,
            count: entry.count,
            amount: entry.amount,
            share: total == 0 ? 0 : entry.amount / total,
          ),
      ]),
    );
  }
}

class ExpenseMonthlyReportPanel extends StatelessWidget {
  const ExpenseMonthlyReportPanel({super.key, required this.controller});

  final ExpenseController controller;

  @override
  Widget build(BuildContext context) {
    final items = controller.periodItems;
    final byDay = <DateTime, List<ExpenseModel>>{};
    for (final item in items) {
      final date = DateTime(
          item.expenseDate.year, item.expenseDate.month, item.expenseDate.day);
      byDay.putIfAbsent(date, () => []).add(item);
    }
    final days = byDay.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    final maxDay = days.fold<double>(
        0, (max, entry) => _sum(entry.value) > max ? _sum(entry.value) : max);
    return _ReportSurface(
      title: 'Monthly Report',
      subtitle: controller.headerLabel,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _ReportMetrics(items: items),
        const SizedBox(height: 22),
        Text('Daily Spending', style: ExpenseDashboardTokens.title(17)),
        const SizedBox(height: 10),
        if (days.isEmpty)
          const _EmptyReport()
        else
          for (final day in days)
            _BreakdownRow(
              name: DateFormat('EEE, d MMM').format(day.key),
              count: day.value.length,
              amount: _sum(day.value),
              share: maxDay == 0 ? 0 : _sum(day.value) / maxDay,
            ),
      ]),
    );
  }
}

class ExpenseCategoryMasterPanel extends StatelessWidget {
  const ExpenseCategoryMasterPanel({super.key, required this.controller});

  final ExpenseController controller;

  @override
  Widget build(BuildContext context) {
    final items = controller.periodItems;
    final groups = <ExpenseBookType, List<ExpenseCategory>>{
      ExpenseBookType.business: ExpenseCategory.values
          .where((category) =>
              !category.isPersonal &&
              category != ExpenseCategory.purchasePayment &&
              category != ExpenseCategory.girviGiven)
          .toList(),
      ExpenseBookType.personal: ExpenseCategory.values
          .where((category) => category.isPersonal)
          .toList(),
      ExpenseBookType.stock: [ExpenseCategory.purchasePayment],
    };
    return _ReportSurface(
      title: 'Category Master',
      subtitle: 'Available expense categories and period activity',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final group in groups.entries) ...[
          Text(group.key.label, style: ExpenseDashboardTokens.title(17)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final category in group.value)
              _CategoryCard(
                category: category,
                items:
                    items.where((item) => item.category == category).toList(),
              ),
          ]),
          const SizedBox(height: 22),
        ],
        const Text(
          'Select Other when adding an expense to enter a custom category name.',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ExpenseDashboardTokens.ink),
        ),
      ]),
    );
  }
}

double _sum(Iterable<ExpenseModel> items) =>
    items.fold(0, (sum, item) => sum + item.amount);

class _ReportSurface extends StatelessWidget {
  const _ReportSurface({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: ExpenseDashboardTokens.card(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: ExpenseDashboardTokens.title(22)),
              const SizedBox(height: 3),
              Text(subtitle, style: ExpenseDashboardTokens.body(13)),
              const Divider(height: 30, color: ExpenseDashboardTokens.line),
              child,
            ],
          ),
        ),
      );
}

class _ReportMetrics extends StatelessWidget {
  const _ReportMetrics({required this.items});

  final List<ExpenseModel> items;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 10, runSpacing: 10, children: [
        _MetricCard('Total Outflow', ExpenseModel.formatAmount(_sum(items)),
            ExpenseDashboardTokens.goldSoft),
        _MetricCard(
            'Entries', '${items.length}', ExpenseDashboardTokens.blueSoft),
        _MetricCard(
            'Highest Entry',
            ExpenseModel.formatAmount(items.isEmpty
                ? 0
                : items.map((e) => e.amount).reduce(
                      (a, b) => a > b ? a : b,
                    )),
            ExpenseDashboardTokens.purpleSoft),
      ]);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 180,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ExpenseDashboardTokens.ink)),
          const SizedBox(height: 5),
          Text(value, style: ExpenseDashboardTokens.title(17)),
        ]),
      );
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.name,
    required this.count,
    required this.amount,
    required this.share,
  });

  final String name;
  final int count;
  final double amount;
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          SizedBox(
            width: 150,
            child: Text(name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: share.clamp(0, 1),
                minHeight: 11,
                backgroundColor: ExpenseDashboardTokens.goldSoft,
                color: ExpenseDashboardTokens.gold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            child:
                Text('$count entries', style: ExpenseDashboardTokens.body(12)),
          ),
          SizedBox(
            width: 115,
            child: Text(ExpenseModel.formatAmount(amount),
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.items});

  final ExpenseCategory category;
  final List<ExpenseModel> items;

  @override
  Widget build(BuildContext context) => Container(
        width: 195,
        padding: const EdgeInsets.all(14),
        decoration: ExpenseDashboardTokens.card(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(category.displayLabel,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${items.length} entries this period',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ExpenseDashboardTokens.ink)),
          const SizedBox(height: 5),
          Text(ExpenseModel.formatAmount(_sum(items)),
              style: ExpenseDashboardTokens.title(15)),
        ]),
      );
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
            child: Text('No expenses in this period',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ExpenseDashboardTokens.ink))),
      );
}
