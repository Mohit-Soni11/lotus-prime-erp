import 'package:intl/intl.dart';

import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_book_type.dart';
import 'expense_report_snapshot.dart';

class ExpenseReportTable {
  const ExpenseReportTable(this.title, this.columns, this.rows);
  final String title;
  final List<String> columns;
  final List<List<Object>> rows;
}

class ExpenseReportDocument {
  ExpenseReportDocument(
    this.snapshot, {
    this.categoryCatalog = const [],
  });

  final ExpenseReportSnapshot snapshot;
  final List<({ExpenseCategory category, String label})> categoryCatalog;

  List<ExpenseReportTable> get tables {
    final entries = snapshot.entries;
    return [
      ExpenseReportTable('Summary', const [
        'Measure',
        'Value'
      ], [
        ['Total Outflow', snapshot.total],
        ['Entries', entries.length],
        ['Highest Entry', snapshot.highest],
      ]),
      if (snapshot.kind == ExpenseReportKind.yearly)
        ExpenseReportTable(
          'Month by Month',
          const [
            'Month',
            'Cash',
            'UPI',
            'Bank Transfer',
            'Other',
            'Total',
            'Entries'
          ],
          [
            for (final bucket in snapshot.byMonth)
              [
                bucket.label,
                bucket.totalFor(PaymentMode.cash),
                bucket.totalFor(PaymentMode.upi),
                bucket.totalFor(PaymentMode.bank),
                bucket.otherPayments,
                bucket.total,
                bucket.count,
              ],
          ],
        ),
      if (snapshot.kind == ExpenseReportKind.monthly)
        ExpenseReportTable('Day by Day', const [
          'Day',
          'Entries',
          'Total'
        ], [
          for (final bucket in snapshot.byDay)
            [bucket.label, bucket.count, bucket.total],
        ]),
      _breakdown('Expense Type', snapshot.byType),
      _breakdown('Category Breakdown', snapshot.byCategory),
      _breakdown('Payment Modes', snapshot.byPayment),
      if (snapshot.kind == ExpenseReportKind.categories)
        ExpenseReportTable('Category Catalog', const [
          'Expense Type',
          'Category',
          'Entries',
          'Total'
        ], [
          for (final category in categoryCatalog)
            [
              expenseBookTypeForCategory(category.category).label,
              category.label,
              entries
                  .where((entry) =>
                      entry.category == category.category &&
                      (category.label == category.category.displayLabel ||
                          entry.categoryLabel.toLowerCase() ==
                              category.label.toLowerCase()))
                  .length,
              entries
                  .where((entry) =>
                      entry.category == category.category &&
                      (category.label == category.category.displayLabel ||
                          entry.categoryLabel.toLowerCase() ==
                              category.label.toLowerCase()))
                  .fold<double>(0, (sum, entry) => sum + entry.amount),
            ],
        ]),
      ExpenseReportTable('Expense Entries', const [
        'Date',
        'Expense No.',
        'Expense Type',
        'Category',
        'Paid To',
        'Payment Mode',
        'Amount',
        'Notes',
      ], [
        for (final entry in entries)
          [
            DateFormat('d MMM yyyy').format(entry.expenseDate),
            entry.expenseId,
            expenseBookTypeOf(entry).label,
            entry.categoryLabel,
            entry.partyName ?? '',
            entry.paymentMode.displayLabel,
            entry.amount,
            entry.description ?? '',
          ],
      ]),
    ];
  }

  ExpenseReportTable _breakdown(
          String title, List<ExpenseReportBucket> buckets) =>
      ExpenseReportTable(title, const [
        'Name',
        'Entries',
        'Total'
      ], [
        for (final bucket in buckets)
          [bucket.label, bucket.count, bucket.total],
      ]);
}
