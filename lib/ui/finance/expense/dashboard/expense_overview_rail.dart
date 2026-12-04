import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../logic/finance/expense/expense_available_balance_controller.dart';
import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/expense/expense_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_available_balance_card.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_period_picker.dart';

class ExpenseOverviewRail extends StatelessWidget {
  const ExpenseOverviewRail({
    super.key,
    required this.controller,
    this.balanceController,
  });

  final ExpenseController controller;
  final ExpenseAvailableBalanceController? balanceController;

  Future<void> _choosePeriod(BuildContext context) async {
    final selected = await ExpensePeriodPicker.show(
      context,
      mode: controller.viewMode,
      selectedDate: controller.activeDate,
    );
    if (selected != null && context.mounted) controller.selectPeriod(selected);
  }

  @override
  Widget build(BuildContext context) {
    final items = controller.periodItems;
    final total = items.fold<double>(0, (sum, item) => sum + item.amount);
    final values = [
      for (final type in ExpenseBookType.values) expenseBookTotal(items, type),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: Ink(
              height: 48,
              decoration: ExpenseDashboardTokens.card(),
              child: Tooltip(
                message: switch (controller.viewMode) {
                  ExpenseViewMode.daily => 'Choose date',
                  ExpenseViewMode.monthly => 'Choose month',
                  ExpenseViewMode.yearly => 'Choose year',
                },
                child: InkWell(
                  key: const ValueKey('expense-period-picker'),
                  onTap: () => _choosePeriod(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'Previous period',
                      onPressed: controller.goToPrevious,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              controller.periodNavigationLabel,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: ExpenseDashboardTokens.title(14),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.calendar_month_outlined, size: 16),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next period',
                      onPressed:
                          controller.isAtToday ? null : controller.goToNext,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (balanceController != null) ...[
            ExpenseAvailableBalanceCard(controller: balanceController!),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(18),
            decoration: ExpenseDashboardTokens.card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.savings_rounded,
                      color: ExpenseDashboardTokens.gold, size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Total Outflow',
                        maxLines: 2,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ExpenseDashboardTokens.ink,
                        )),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(ExpenseModel.formatAmount(total),
                    style: ExpenseDashboardTokens.title(25)),
                const Divider(height: 24, color: ExpenseDashboardTokens.line),
                Row(children: [
                  Expanded(child: _metric('Entries', '${items.length}')),
                  Expanded(
                    child: _metric(
                        'Avg / Day', controller.summary.dailyAverageFormatted),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: ExpenseDashboardTokens.card(),
            child: Column(children: [
              for (var i = 0; i < ExpenseBookType.values.length; i++) ...[
                _TypeAmount(
                  type: ExpenseBookType.values[i],
                  amount: values[i],
                  fraction: total == 0 ? 0 : values[i] / total,
                ),
                if (i < 2)
                  const Divider(height: 1, color: ExpenseDashboardTokens.line),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: ExpenseDashboardTokens.card(),
            child: Column(children: [
              SizedBox(
                height: 164,
                width: 164,
                child: Stack(alignment: Alignment.center, children: [
                  CustomPaint(
                    size: const Size.square(164),
                    painter: _ExpenseRingPainter(values),
                  ),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(ExpenseModel.formatAmount(total),
                        style: ExpenseDashboardTokens.title(15)),
                    const Text('Total',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ExpenseDashboardTokens.ink)),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < ExpenseBookType.values.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    CircleAvatar(radius: 5, backgroundColor: _colors[i]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(ExpenseBookType.values[i].label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ExpenseDashboardTokens.ink)),
                    ),
                    Text(
                      total == 0
                          ? '0%'
                          : '${(values[i] / total * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: ExpenseDashboardTokens.ink),
                    ),
                  ]),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ExpenseDashboardTokens.ink)),
          Text(value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ExpenseDashboardTokens.ink)),
        ],
      );
}

const _colors = [
  ExpenseDashboardTokens.gold,
  ExpenseDashboardTokens.blue,
  ExpenseDashboardTokens.purple,
];

class _TypeAmount extends StatelessWidget {
  const _TypeAmount(
      {required this.type, required this.amount, required this.fraction});

  final ExpenseBookType type;
  final double amount;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final index = type.index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Icon(
          switch (type) {
            ExpenseBookType.business => Icons.storefront_rounded,
            ExpenseBookType.personal => Icons.person_outline_rounded,
            ExpenseBookType.stock => Icons.inventory_2_outlined,
          },
          color: _colors[index],
          size: 24,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(type.label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ExpenseDashboardTokens.ink)),
              Text(ExpenseModel.formatAmount(amount),
                  style: ExpenseDashboardTokens.title(14)),
            ],
          ),
        ),
        Text('${(fraction * 100).toStringAsFixed(1)}%',
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ExpenseDashboardTokens.ink)),
      ]),
    );
  }
}

class _ExpenseRingPainter extends CustomPainter {
  const _ExpenseRingPainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromLTWH(12, 12, size.width - 24, size.height - 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19;
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) {
      canvas.drawArc(bounds, 0, math.pi * 2, false,
          paint..color = ExpenseDashboardTokens.line);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(bounds, start, sweep, false, paint..color = _colors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _ExpenseRingPainter oldDelegate) =>
      !listEquals(oldDelegate.values, values);
}
