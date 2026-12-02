import 'package:flutter/material.dart';

import '../../../../features/finance/expense/reporting/expense_report_document.dart';
import '../../../../features/finance/expense/reporting/expense_report_snapshot.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_report_export_button.dart';

class ExpenseReportSurface extends StatelessWidget {
  const ExpenseReportSurface({
    super.key,
    required this.title,
    required this.subtitle,
    required this.scope,
    required this.onScopeChanged,
    required this.buildReport,
    required this.isLoading,
    required this.child,
  });

  final String title;
  final String subtitle;
  final ExpenseBookType? scope;
  final ValueChanged<ExpenseBookType?> onScopeChanged;
  final ExpenseReportDocument Function() buildReport;
  final bool isLoading;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: ExpenseDashboardTokens.card(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LayoutBuilder(builder: (context, constraints) {
              final heading = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ExpenseDashboardTokens.title(22)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: ExpenseDashboardTokens.body(13)),
                ],
              );
              final controls = Row(mainAxisSize: MainAxisSize.min, children: [
                DropdownButton<ExpenseBookType?>(
                  key: const ValueKey('expense-report-scope'),
                  value: scope,
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem<ExpenseBookType?>(
                        value: null, child: Text('All Expenses')),
                    for (final type in ExpenseBookType.values)
                      DropdownMenuItem<ExpenseBookType?>(
                          value: type, child: Text(type.label)),
                  ],
                  onChanged: onScopeChanged,
                ),
                const SizedBox(width: 12),
                ExpenseReportExportButton(
                    buildReport: buildReport, enabled: !isLoading),
              ]);
              return constraints.maxWidth >= 680
                  ? Row(children: [Expanded(child: heading), controls])
                  : Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [heading, controls],
                    );
            }),
            const Divider(height: 30, color: ExpenseDashboardTokens.line),
            if (isLoading) ...[
              const LinearProgressIndicator(
                  color: ExpenseDashboardTokens.gold, minHeight: 3),
              const SizedBox(height: 12),
            ],
            child,
          ]),
        ),
      );
}

class ExpenseReportMetrics extends StatelessWidget {
  const ExpenseReportMetrics({super.key, required this.snapshot});
  final ExpenseReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 10, runSpacing: 10, children: [
        _MetricCard('Total Outflow', ExpenseModel.formatAmount(snapshot.total),
            ExpenseDashboardTokens.goldSoft),
        _MetricCard('Entries', '${snapshot.entries.length}',
            ExpenseDashboardTokens.blueSoft),
        _MetricCard(
            'Highest Entry',
            ExpenseModel.formatAmount(snapshot.highest),
            ExpenseDashboardTokens.purpleSoft),
      ]);
}

class ExpenseReportBreakdown extends StatelessWidget {
  const ExpenseReportBreakdown({
    super.key,
    required this.title,
    required this.buckets,
    this.emptyMessage = 'No expenses in this period',
  });
  final String title;
  final List<ExpenseReportBucket> buckets;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final max = buckets.fold<double>(
        0, (value, bucket) => bucket.total > value ? bucket.total : value);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: ExpenseDashboardTokens.title(17)),
      const SizedBox(height: 10),
      if (buckets.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Text(emptyMessage,
              textAlign: TextAlign.center,
              style: ExpenseDashboardTokens.body(14)),
        )
      else
        for (final bucket in buckets)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              SizedBox(
                  width: 180,
                  child: Text(bucket.label,
                      overflow: TextOverflow.ellipsis,
                      style: ExpenseDashboardTokens.body(13))),
              Expanded(
                child: LinearProgressIndicator(
                  value: max == 0 ? 0 : bucket.total / max,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                  backgroundColor: ExpenseDashboardTokens.goldSoft,
                  color: ExpenseDashboardTokens.gold,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                  width: 76,
                  child: Text('${bucket.count} entries',
                      style: ExpenseDashboardTokens.body(12))),
              SizedBox(
                  width: 130,
                  child: Text(ExpenseModel.formatAmount(bucket.total),
                      textAlign: TextAlign.right,
                      style: ExpenseDashboardTokens.body(13))),
            ]),
          ),
    ]);
  }
}

class ExpenseReportEntryTable extends StatelessWidget {
  const ExpenseReportEntryTable({super.key, required this.snapshot});
  final ExpenseReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Expense Entries', style: ExpenseDashboardTokens.title(17)),
          const SizedBox(height: 8),
          if (snapshot.entries.isEmpty)
            Text('No expenses in this period',
                style: ExpenseDashboardTokens.body(13))
          else
            LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width:
                      constraints.maxWidth < 960 ? 960 : constraints.maxWidth,
                  child: PaginatedDataTable(
                    rowsPerPage: 10,
                    availableRowsPerPage: const [10, 25, 50],
                    showFirstLastButtons: true,
                    source: _ExpenseRowSource(snapshot.entries),
                    headingRowColor: WidgetStateProperty.all(
                        ExpenseDashboardTokens.goldSoft),
                    columns: const [
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Expense No.')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Paid To')),
                      DataColumn(label: Text('Mode')),
                      DataColumn(label: Text('Amount')),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

class _ExpenseRowSource extends DataTableSource {
  _ExpenseRowSource(this.entries);
  final List<ExpenseModel> entries;

  @override
  DataRow? getRow(int index) {
    if (index >= entries.length) return null;
    final entry = entries[index];
    return DataRow(cells: [
      DataCell(Text(entry.dateFormatted)),
      DataCell(Text(entry.expenseId)),
      DataCell(Text(entry.categoryLabel)),
      DataCell(Text(entry.partyName ?? '—')),
      DataCell(Text(entry.paymentMode.displayLabel)),
      DataCell(Text(entry.amountFormatted)),
    ]);
  }

  @override
  int get rowCount => entries.length;
  @override
  bool get isRowCountApproximate => false;
  @override
  int get selectedRowCount => 0;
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
          Text(label, style: ExpenseDashboardTokens.body(13)),
          const SizedBox(height: 5),
          Text(value, style: ExpenseDashboardTokens.title(17)),
        ]),
      );
}
