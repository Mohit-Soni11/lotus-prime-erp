part of '../app_database.dart';

/// Handles migration errors safely.
///
/// SQLite raises "duplicate column name" when re-adding an existing column.
/// This is expected when users upgrade across multiple schema versions.
/// Any other error (disk full, permission denied, corruption) is logged
/// and re-thrown so it surfaces immediately instead of silently corrupting data.
void _handleMigrationError(Object error, StackTrace stackTrace) {
  final msg = error.toString().toLowerCase();
  if (msg.contains('duplicate column') ||
      msg.contains('already exists') ||
      msg.contains('duplicate')) {
    AppLogger.debug('Migration step skipped (already applied): $error');
    return;
  }
  AppLogger.error(
    'Unexpected migration failure',
    error: error,
    stackTrace: stackTrace,
  );
  throw error;
}

extension _SchemaChecks on AppDatabase {
  Future<bool> _tableExists(String tableName) async {
    final row = await customSelect(
      '''
      SELECT 1
      FROM sqlite_master
      WHERE type = 'table' AND name = ?
      LIMIT 1
      ''',
      variables: [Variable.withString(tableName)],
    ).getSingleOrNull();
    return row != null;
  }

  Future<Set<String>> _tableColumns(String tableName) async {
    final rows = await customSelect('PRAGMA table_info("$tableName")').get();
    return rows
        .map((row) => row.data['name'])
        .whereType<String>()
        .map((name) => name.toLowerCase())
        .toSet();
  }

  Future<void> _addColumnIfMissing({
    required String tableName,
    required String columnName,
    required String declaration,
  }) async {
    final columns = await _tableColumns(tableName);
    if (columns.contains(columnName.toLowerCase())) return;
    try {
      await customStatement(
        'ALTER TABLE "$tableName" ADD COLUMN "$columnName" $declaration',
      );
    } catch (error, stackTrace) {
      _handleMigrationError(error, stackTrace);
    }
  }

  Future<void> _archiveLegacyTable(String name) async {
    if (await _tableExists(name)) {
      await customStatement('ALTER TABLE "$name" RENAME TO "legacy_v83_$name"');
    }
  }

  Future<void> _ensureDirectoryIndexes() async {
    final installed = (await customSelect(
                "SELECT name FROM sqlite_master WHERE type='index' AND name LIKE 'idx_%'")
            .get())
        .map((row) => row.read<String>('name'))
        .toSet();
    if (!installed.contains('idx_bills_series_sequence') &&
        (await _tableColumns('bills')).containsAll(['bill_no', 'bill_type'])) {
      await customStatement(InvoiceSeriesSql.createIndex);
    }
    for (final entry in directoryIndexes.entries) {
      if (installed.contains(entry.key)) continue;
      final (table, columns) = entry.value;
      if ((await _tableColumns(table)).containsAll(columns.split(','))) {
        await customStatement(
            'CREATE INDEX IF NOT EXISTS ${entry.key} ON $table($columns)');
      }
    }
  }

  Future<void> _installLedgerGuards() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS booking_receipt_splits(
        receipt_id INTEGER PRIMARY KEY REFERENCES order_advances(id) ON DELETE CASCADE,
        booking_no TEXT NOT NULL,
        cash_paise INTEGER NOT NULL CHECK(cash_paise >= 0),
        upi_paise INTEGER NOT NULL CHECK(upi_paise >= 0),
        card_paise INTEGER NOT NULL CHECK(card_paise >= 0),
        metal_paise INTEGER NOT NULL CHECK(metal_paise >= 0)
      )
    ''');
    if (await _tableExists('bills') &&
        (await _tableColumns('bills')).contains('source_advance_order_id')) {
      for (final sql in bookingGuards) {
        await customStatement(sql);
      }
    }
    if (await _tableExists('stock_movements') &&
        (await _tableColumns('stock_movements')).containsAll([
          'source_type',
          'source_id',
          'source_number',
          'movement_type',
          'id'
        ])) {
      for (final sql in transferGuards) {
        await customStatement(sql);
      }
    }
  }
}
