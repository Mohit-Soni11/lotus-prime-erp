import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../features/finance/expense/reporting/expense_report_document.dart';
import '../../../../features/finance/expense/reporting/expense_report_snapshot.dart';
import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_report_widgets.dart';

class ExpenseYearlyReportPanel extends StatelessWidget {
  const ExpenseYearlyReportPanel({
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
      kind: ExpenseReportKind.yearly,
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
        Text('Monthly Spending & Payment Modes',
            style: ExpenseDashboardTokens.title(17)),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor:
                WidgetStateProperty.all(ExpenseDashboardTokens.goldSoft),
            columns: const [
              DataColumn(label: Text('Month')),
              DataColumn(label: Text('Cash (₹)'), numeric: true),
              DataColumn(label: Text('UPI (₹)'), numeric: true),
              DataColumn(label: Text('Bank (₹)'), numeric: true),
              DataColumn(label: Text('Other (₹)'), numeric: true),
              DataColumn(label: Text('Total (₹)'), numeric: true),
              DataColumn(label: Text('Entries'), numeric: true),
            ],
            rows: [
              for (final month in snapshot.byMonth)
                DataRow(cells: [
                  DataCell(Text(month.label)),
                  DataCell(Text(ExpenseModel.formatAmount(
                      month.totalFor(PaymentMode.cash)))),
                  DataCell(Text(ExpenseModel.formatAmount(
                      month.totalFor(PaymentMode.upi)))),
                  DataCell(Text(ExpenseModel.formatAmount(
                      month.totalFor(PaymentMode.bank)))),
                  DataCell(
                      Text(ExpenseModel.formatAmount(month.otherPayments))),
                  DataCell(Text(ExpenseModel.formatAmount(month.total))),
                  DataCell(Text('${month.count}')),
                ]),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text('Expense Type Share', style: ExpenseDashboardTokens.title(17)),
        const SizedBox(height: 12),
        _TypeShareChart(snapshot: snapshot),
        const SizedBox(height: 22),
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

class _TypeShareChart extends StatelessWidget {
  const _TypeShareChart({required this.snapshot});
  final ExpenseReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final palette = {
      ExpenseBookType.business: ExpenseDashboardTokens.gold,
      ExpenseBookType.personal: ExpenseDashboardTokens.blue,
      ExpenseBookType.stock: ExpenseDashboardTokens.purple,
    };
    if (snapshot.total == 0) {
      return Text('No expenses in this year',
          style: ExpenseDashboardTokens.body(13));
    }
    return Wrap(
        spacing: 28,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 170,
            height: 170,
            child: PieChart(PieChartData(
              centerSpaceRadius: 55,
              sectionsSpace: 2,
              sections: [
                for (final type in ExpenseBookType.values)
                  if (expenseBookTotal(snapshot.entries, type) > 0)
                    PieChartSectionData(
                      color: palette[type]!,
                      value: expenseBookTotal(snapshot.entries, type),
                      radius: 25,
                      showTitle: false,
                    ),
              ],
            )),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final type in ExpenseBookType.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: palette[type], shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(type.label, style: ExpenseDashboardTokens.body(13)),
                  const SizedBox(width: 16),
                  Text(
                      ExpenseModel.formatAmount(
                          expenseBookTotal(snapshot.entries, type)),
                      style: ExpenseDashboardTokens.title(13)),
                ]),
              ),
          ]),
        ]);
  }
}
