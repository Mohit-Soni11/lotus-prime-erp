import 'package:flutter/material.dart';
import '../data/restore_review.dart';
import 'backup_workspace_theme.dart';

class RestoreComparison extends StatelessWidget {
  const RestoreComparison({super.key, required this.review});
  final RestoreReview review;
  @override
  Widget build(BuildContext context) {
    final current = {'Invoices': review.currentBills, ...review.current.totals};
    final saved = {'Invoices': review.savedBills, ...review.saved.totals};
    TableRow row(String name, String before, String after,
            {bool highlight = false}) =>
        TableRow(children: [
          for (final label in [name, before, after])
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: highlight ? BackupWorkspaceTheme.amber : null)))
        ]);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Table(columnWidths: const {
            0: FlexColumnWidth(2)
          }, children: [
            row('Records', 'On this PC', 'Backup'),
            for (final key in {...current.keys, ...saved.keys})
              row(key, current[key]?.toString() ?? 'Unknown',
                  saved[key]?.toString() ?? 'Unknown',
                  highlight: current[key] != saved[key]),
          ]),
          if (review.differs)
            const Text(
                'Business records differ. Restoring replaces the current records, including stock changes and payments. Check the date and totals before continuing.',
                style: TextStyle(color: BackupWorkspaceTheme.amber)),
        ]));
  }
}
