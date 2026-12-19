import 'dart:io';
import 'package:sqlite3/sqlite3.dart';
import '../../../../config/db_config.dart';
import 'reconciliation_queries.dart';

class LedgerReview {
  final Map<String, int> records = {};
  final Map<String, List<String>> findings = {};
  int get count => findings.values.fold(0, (n, refs) => n + refs.length);
  void flag(String issue, String reference) =>
      (findings[issue] ??= []).add(reference);
}

/// Direct read-only SQLite connections avoid Drift startup and migrations.
abstract final class LedgerReconciliation {
  static LedgerReview review(String businessPath, String shopPath) {
    final report = LedgerReview();
    for (final entry in {'Business': businessPath, 'Shop': shopPath}.entries) {
      if (!File(entry.value).existsSync()) {
        throw StateError('${entry.key} database is unavailable.');
      }
      final db = sqlite3.open(entry.value, mode: OpenMode.readOnly);
      try {
        db.execute('PRAGMA query_only=ON');
        db.execute('PRAGMA busy_timeout=5000');
        db.execute('BEGIN');
        if (db.select('PRAGMA integrity_check').single.values.single != 'ok') {
          throw StateError('${entry.key} integrity check failed.');
        }
        for (final row in db.select('PRAGMA foreign_key_check')) {
          report.flag(
              '${entry.key} record link', '${row['table']} / ${row['rowid']}');
        }
        if (entry.key == 'Business') inspect(db, report);
      } finally {
        db.dispose();
      }
    }
    return report;
  }

  static void inspect(Database db, LedgerReview report) {
    final version =
        db.select('PRAGMA user_version').single.values.single as int;
    if (version != DbConfig.schemaVersion) {
      throw StateError('Review a migrated copy of this database.');
    }
    final tables = db
        .select("SELECT name FROM sqlite_master WHERE type='table'")
        .map((r) => r['name'])
        .toSet();
    for (final table in const [
      'bills',
      'order_advances',
      'cash_transactions',
      'bank_transactions',
      'stock_movements'
    ]) {
      report.records[table] =
          db.select('SELECT COUNT(*) FROM $table').single.values.single as int;
    }
    final hasTransfers = tables.contains('stock_transfers') &&
        tables.contains('stock_transfer_lines');
    if (!hasTransfers &&
        (tables.contains('stock_transfers') ||
            tables.contains('stock_transfer_lines') ||
            db
                .select(
                    "SELECT 1 FROM stock_movements WHERE source_type='STOCK_TRANSFER' LIMIT 1")
                .isNotEmpty)) {
      report.flag('Transfer tables missing', 'Check transfer history');
    }
    for (final query in [
      invoiceChecks,
      bookingChecks,
      ledgerChecks,
      if (hasTransfers) transferChecks
    ]) {
      for (final row in db.select(query)) {
        report.flag(row['issue'] as String,
            row['ref']?.toString() ?? 'Missing reference');
      }
    }
  }
}
