part of '../app_database.dart';

extension _DayBook on AppDatabase {
  Future<void> _ensureStockFundingSchema() async {
    for (final statement in stockFundingSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureFinanceDayClosureSchema() async {
    await customStatement(financeDayClosureSchemaSql.first);
    for (final statement in financeDayCloseSnapshotSchemaSql) {
      await customStatement(statement);
    }
    if (await _tableExists('cash_transactions')) {
      for (final statement in financeDayClosureSchemaSql.skip(1).take(3)) {
        await customStatement(statement);
      }
    }
    if (await _tableExists('bank_transactions')) {
      for (final statement in financeDayClosureSchemaSql.skip(4)) {
        await customStatement(statement);
      }
    }
  }

  Future<void> _ensureDayBookBillIssueSnapshotSchema() async {
    for (final statement in dayBookBillIssueSnapshotSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookBalanceVerificationSchema() async {
    for (final statement in dayBookBalanceVerificationSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookMetalVerificationSchema() async {
    for (final statement in dayBookMetalVerificationSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookPuritySnapshotSchema() async {
    if (!await _tableExists('stock_movements')) return;
    await _addColumnIfMissing(
      tableName: 'stock_movements',
      columnName: 'purity_snapshot',
      declaration: 'TEXT',
    );
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS stock_movement_purity_snapshot_insert
      AFTER INSERT ON stock_movements
      WHEN NEW.purity_snapshot IS NULL
      BEGIN
        UPDATE stock_movements
        SET purity_snapshot = CASE
          WHEN EXISTS (SELECT 1 FROM stock_item_units u
                       WHERE u.stock_item_id = NEW.stock_item_id)
          THEN (SELECT printf('%.3f%%', MIN(u.purity_percent))
                FROM stock_item_units u
                WHERE u.stock_item_id = NEW.stock_item_id
                HAVING COUNT(*) = COUNT(CASE WHEN u.purity_percent > 0 THEN 1 END)
                   AND COUNT(DISTINCT ROUND(u.purity_percent, 3)) = 1)
          ELSE (SELECT NULLIF(TRIM(s.purity), '')
                FROM stock_items s WHERE s.id = NEW.stock_item_id)
        END
        WHERE id = NEW.id;
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS stock_movement_identity_update
      BEFORE UPDATE ON stock_movements
      WHEN NEW.source_type != OLD.source_type
        OR NEW.source_id != OLD.source_id
        OR NEW.source_line_no IS NOT OLD.source_line_no
        OR NEW.occurred_at != OLD.occurred_at
        OR (OLD.purity_snapshot IS NOT NULL
            AND NEW.purity_snapshot IS NOT OLD.purity_snapshot)
      BEGIN SELECT RAISE(ABORT, 'Stock movement source is immutable'); END
    ''');
  }

  Future<void> _ensureDayBookClosedSourceGuards() async {
    for (final entry in dayBookClosedSourceGuards.entries) {
      if (!await _tableExists(entry.key)) continue;
      for (final statement in entry.value) {
        await customStatement(statement);
      }
    }
  }

  Future<void> _rebuildDayBookHistoricalGuards() async {
    final rows = await customSelect('''
      SELECT name FROM sqlite_master WHERE type = 'trigger'
        AND (name GLOB 'cash_day_closed_*'
          OR name GLOB 'bank_day_closed_*'
          OR name GLOB 'day_book_*_closed_*'
          OR name GLOB 'bill_issue_snapshot_closed_*')
    ''').get();
    for (final row in rows) {
      final name = row.read<String>('name').replaceAll('"', '""');
      await customStatement('DROP TRIGGER IF EXISTS "$name"');
    }
    await _ensureFinanceDayClosureSchema();
    await _ensureDayBookBillIssueSnapshotSchema();
    await _ensureDayBookClosedSourceGuards();
  }
}
