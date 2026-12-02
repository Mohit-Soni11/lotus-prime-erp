import 'package:flutter/material.dart';

import '../../../../features/finance/expense/reporting/expense_report_document.dart';
import '../../../../features/finance/expense/reporting/expense_report_snapshot.dart';
import '../../../../logic/finance/expense/expense_controller.dart';
import 'expense_book_type.dart';
import 'expense_report_widgets.dart';

class ExpenseReportPanel extends StatelessWidget {
  const ExpenseReportPanel({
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
      kind: ExpenseReportKind.period,
      date: controller.activeDate,
      periodCaption: controller.headerLabel,
      source: controller.periodItems,
      scope: scope,
    );
    return ExpenseReportSurface(
      title: snapshot.title,
      subtitle: snapshot.periodLabel,
      scope: scope,
      onScopeChanged: onScopeChanged,
      buildReport: () => ExpenseReportDocument(snapshot),
      isLoading: controller.isLoading,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExpenseReportMetrics(snapshot: snapshot),
        const SizedBox(height: 22),
        ExpenseReportBreakdown(title: 'Expense Type', buckets: snapshot.byType),
        const SizedBox(height: 18),
        ExpenseReportBreakdown(
            title: 'Category Breakdown', buckets: snapshot.byCategory),
        const SizedBox(height: 18),
        ExpenseReportBreakdown(
            title: 'Payment Modes', buckets: snapshot.byPayment),
        const SizedBox(height: 22),
        ExpenseReportEntryTable(snapshot: snapshot),
      ]),
    );
  }
}

class ExpenseMonthlyReportPanel extends StatelessWidget {
  const ExpenseMonthlyReportPanel({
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
      kind: ExpenseReportKind.monthly,
      date: controller.activeDate,
      source: controller.periodItems,
      scope: scope,
    );
    return ExpenseReportSurface(
      title: snapshot.title,
      subtitle: snapshot.periodLabel,
      scope: scope,
      onScopeChanged: onScopeChanged,
      buildReport: () => ExpenseReportDocument(snapshot),
      isLoading: controller.isLoading,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExpenseReportMetrics(snapshot: snapshot),
        const SizedBox(height: 22),
        ExpenseReportBreakdown(
            title: 'Daily Spending', buckets: snapshot.byDay),
        const SizedBox(height: 18),
        ExpenseReportBreakdown(title: 'Expense Type', buckets: snapshot.byType),
        const SizedBox(height: 18),
        ExpenseReportBreakdown(
            title: 'Category Breakdown', buckets: snapshot.byCategory),
        const SizedBox(height: 18),
        ExpenseReportBreakdown(
            title: 'Payment Modes', buckets: snapshot.byPayment),
        const SizedBox(height: 22),
        ExpenseReportEntryTable(snapshot: snapshot),
      ]),
    );
  }
}
