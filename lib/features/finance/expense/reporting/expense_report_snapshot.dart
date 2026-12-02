import 'package:intl/intl.dart';

import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import '../../../../models/finance/expense/expense_book_type.dart';

enum ExpenseReportKind { period, monthly, yearly, categories }

class ExpenseReportBucket {
  const ExpenseReportBucket(this.label, this.entries);
  final String label;
  final List<ExpenseModel> entries;

  int get count => entries.length;
  double get total => entries.fold(0, (sum, entry) => sum + entry.amount);
  double totalFor(PaymentMode mode) => entries
      .where((entry) => entry.paymentMode == mode)
      .fold(0, (sum, entry) => sum + entry.amount);
  double get otherPayments => entries
      .where((entry) =>
          entry.paymentMode != PaymentMode.cash &&
          entry.paymentMode != PaymentMode.upi &&
          entry.paymentMode != PaymentMode.bank)
      .fold(0, (sum, entry) => sum + entry.amount);
}

class ExpenseReportSnapshot {
  ExpenseReportSnapshot({
    required this.kind,
    required this.date,
    required Iterable<ExpenseModel> source,
    this.scope,
    this.periodCaption,
  }) : entries = source
            .where(
                (entry) => scope == null || expenseBookTypeOf(entry) == scope)
            .toList(growable: false)
          ..sort((a, b) => b.expenseDate.compareTo(a.expenseDate));

  final ExpenseReportKind kind;
  final DateTime date;
  final ExpenseBookType? scope;
  final String? periodCaption;
  final List<ExpenseModel> entries;

  String get title => switch (kind) {
        ExpenseReportKind.period => 'Expense Report',
        ExpenseReportKind.monthly => 'Monthly Report',
        ExpenseReportKind.yearly => 'Yearly Report',
        ExpenseReportKind.categories => 'Category Master',
      };

  String get periodLabel =>
      periodCaption ??
      switch (kind) {
        ExpenseReportKind.monthly => DateFormat('MMMM yyyy').format(date),
        ExpenseReportKind.yearly => DateFormat('yyyy').format(date),
        _ => DateFormat('d MMM yyyy').format(date),
      };

  String get scopeLabel => scope?.label ?? 'All Expenses';
  double get total => entries.fold(0, (sum, entry) => sum + entry.amount);
  double get highest => entries.isEmpty
      ? 0
      : entries.map((entry) => entry.amount).reduce((a, b) => a > b ? a : b);

  List<ExpenseReportBucket> get byCategory => _group(
        (entry) => '${expenseBookTypeOf(entry).name}|${entry.categoryLabel}',
        (key) => key.substring(key.indexOf('|') + 1),
      );
  List<ExpenseReportBucket> get byPayment => _group(
        (entry) => entry.paymentMode.displayLabel,
        (key) => key,
      );
  List<ExpenseReportBucket> get byType => _group(
        (entry) => expenseBookTypeOf(entry).label,
        (key) => key,
      );
  List<ExpenseReportBucket> get byDay => _group(
        (entry) => DateFormat('yyyy-MM-dd').format(entry.expenseDate),
        (key) => DateFormat('EEE, d MMM').format(DateTime.parse(key)),
        sortByTotal: false,
      );

  List<ExpenseReportBucket> get byMonth => [
        for (var month = 1; month <= 12; month++)
          ExpenseReportBucket(
            DateFormat.MMMM().format(DateTime(date.year, month)),
            entries
                .where((entry) => entry.expenseDate.month == month)
                .toList(growable: false),
          ),
      ];

  List<ExpenseReportBucket> _group(
    String Function(ExpenseModel) keyOf,
    String Function(String) labelOf, {
    bool sortByTotal = true,
  }) {
    final groups = <String, List<ExpenseModel>>{};
    for (final entry in entries) {
      groups.putIfAbsent(keyOf(entry), () => []).add(entry);
    }
    final buckets = [
      for (final group in groups.entries)
        ExpenseReportBucket(labelOf(group.key), group.value),
    ];
    if (sortByTotal) {
      buckets.sort((a, b) => b.total.compareTo(a.total));
    } else {
      buckets.sort((a, b) =>
          b.entries.first.expenseDate.compareTo(a.entries.first.expenseDate));
    }
    return buckets;
  }
}
