part of 'customer_metal_purchase_ledger_drift_repository.dart';

extension _CustomerMetalPurchaseLedgerDriftProcessing
    on DriftCustomerMetalPurchaseLedgerRepository {
  Future<void> _ensurePurchaseVoucherReportColumns() async {
    await _ensureTableColumns('purchase_vouchers', const {
      'upi_paid': 'REAL NOT NULL DEFAULT 0.0',
      'bank_paid': 'REAL NOT NULL DEFAULT 0.0',
      'card_paid': 'REAL NOT NULL DEFAULT 0.0',
      'promise_date': 'INTEGER',
      'payment_meta': 'TEXT',
      'seller_photo_path': 'TEXT',
      'payment_status': "TEXT NOT NULL DEFAULT 'PAID'",
      'stock_entry_count': 'INTEGER NOT NULL DEFAULT 0',
    });
  }

  Future<void> _ensureTableColumns(
    String tableName,
    Map<String, String> columns,
  ) async {
    final rows =
        await _db.customSelect('PRAGMA table_info("$tableName")').get();
    if (rows.isEmpty) {
      return;
    }

    final existingColumns = rows.map((row) => row.read<String>('name')).toSet();
    for (final entry in columns.entries) {
      if (existingColumns.contains(entry.key)) {
        continue;
      }
      await _db.customStatement(
        'ALTER TABLE "$tableName" ADD COLUMN "${entry.key}" ${entry.value}',
      );
    }
  }

  DateTime _startOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  DateTime _endOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day, 23, 59, 59, 999);
  }

  Future<int?> _findCustomerIdByName(String customerName) async {
    final normalized = customerName.trim();
    if (normalized.isEmpty || normalized == 'Walk-in Customer') {
      return null;
    }

    final row = await _db.customSelect(
      '''
      SELECT id
      FROM customers
      WHERE UPPER(TRIM(name)) = UPPER(TRIM(?))
      LIMIT 1
      ''',
      variables: [Variable.withString(normalized)],
    ).getSingleOrNull();

    return row?.read<int>('id');
  }

  Future<List<CustomerMetalPurchaseEntry>> _applyReturnStatus(
    List<CustomerMetalPurchaseEntry> entries,
  ) async {
    final returnedRows = await _db.customSelect(
      '''
      SELECT source, source_entry_id, returned_at
      FROM customer_metal_purchase_returns
      ''',
    ).get();

    final returnedEntries = <String, DateTime>{};
    for (final row in returnedRows) {
      final source = row.read<String>('source');
      final entryId = row.read<int>('source_entry_id');
      final returnedAt = row.read<int>('returned_at');
      returnedEntries[_entryKey(source, entryId)] =
          DateTime.fromMillisecondsSinceEpoch(returnedAt);
    }

    return [
      for (final entry in entries)
        if (returnedEntries.containsKey(_entryKey(entry.source, entry.id)))
          entry.copyWith(
            isReturned: true,
            returnedAt: returnedEntries[_entryKey(entry.source, entry.id)],
          )
        else
          entry,
    ];
  }

  Future<void> _ensureReturnTable() async {
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS customer_metal_purchase_returns (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL,
        source_entry_id INTEGER NOT NULL,
        reference_no TEXT NOT NULL,
        metal_type TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        gross_weight REAL NOT NULL DEFAULT 0.0,
        fine_weight REAL NOT NULL DEFAULT 0.0,
        amount REAL NOT NULL DEFAULT 0.0,
        reason TEXT NOT NULL DEFAULT '',
        returned_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(source, source_entry_id)
      )
    ''');

    await _db.customStatement('''
      CREATE INDEX IF NOT EXISTS idx_customer_metal_purchase_returns_source
      ON customer_metal_purchase_returns (source, source_entry_id)
    ''');
  }

  Future<List<CustomerMetalPurchaseEntry>> _applyMeltingStatus(
    List<CustomerMetalPurchaseEntry> entries,
  ) async {
    final transferredRows = await _db.customSelect(
      '''
      SELECT l.source, l.source_entry_id, l.batch_no, l.transferred_at,b.status,l.reference_no,
        CASE WHEN l.source IN ('Exchange Adjustment','Purchase From Customer','Sales Trade-in')
          AND NOT EXISTS (SELECT 1 FROM bill_old_gold_items i JOIN bills s ON s.id=i.bill_id
            WHERE i.id=l.source_entry_id AND s.bill_no=l.reference_no)
          THEN 1 ELSE 0 END AS missing_original
      FROM customer_metal_melting_batch_lines l LEFT JOIN customer_metal_melting_batches b ON l.batch_id=b.id
      ''',
    ).get();

    // Older releases replaced trade-in IDs on an edit. Never guess which
    // replacement item originally went to the refiner.
    final unresolved = <String>{};
    final transferredEntries = <String, _MeltingTransferSnapshot>{};
    for (final row in transferredRows) {
      final source = row.read<String>('source');
      final entryId = row.read<int>('source_entry_id');
      if (row.read<int>('missing_original') == 1) {
        unresolved.add(row.read<String>('reference_no'));
        continue;
      }
      final batchNo = row.read<String>('batch_no');
      final transferredAt = row.read<int>('transferred_at');
      transferredEntries[_entryKey(source, entryId)] = _MeltingTransferSnapshot(
        batchNo: batchNo,
        status: row.readNullable<String>('status') ?? 'MELTED_CLOSED',
        transferredAt: DateTime.fromMillisecondsSinceEpoch(transferredAt),
      );
    }

    return [
      for (final entry in entries)
        if (transferredEntries.containsKey(_entryKey(entry.source, entry.id)))
          entry.copyWith(
            isTransferredToMelting: true,
            meltingStage:
                transferredEntries[_entryKey(entry.source, entry.id)]!.status,
            transferredToMeltingAt:
                transferredEntries[_entryKey(entry.source, entry.id)]!
                    .transferredAt,
            meltingBatchNo:
                transferredEntries[_entryKey(entry.source, entry.id)]!.batchNo,
          )
        else if (entry.isSaleMetal &&
            entry.isAvailable &&
            unresolved.contains(entry.referenceNo))
          entry.copyWith(meltingStage: 'REVIEW')
        else
          entry,
    ];
  }

  Future<void> _ensureMeltingTables() async {
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS customer_metal_melting_batches (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        batch_no TEXT NOT NULL UNIQUE,
        metal_type TEXT NOT NULL,
        item_count INTEGER NOT NULL DEFAULT 0,
        gross_weight REAL NOT NULL DEFAULT 0.0,
        fine_weight REAL NOT NULL DEFAULT 0.0,
        amount REAL NOT NULL DEFAULT 0.0,
        status TEXT NOT NULL DEFAULT 'CREATED',
        created_at INTEGER NOT NULL
      )
    ''');

    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS customer_metal_melting_batch_lines (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL,
        batch_no TEXT NOT NULL,
        source TEXT NOT NULL,
        source_entry_id INTEGER NOT NULL,
        reference_no TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        metal_type TEXT NOT NULL,
        item_description TEXT NOT NULL DEFAULT '',
        gross_weight REAL NOT NULL DEFAULT 0.0,
        fine_weight REAL NOT NULL DEFAULT 0.0,
        amount REAL NOT NULL DEFAULT 0.0,
        transferred_at INTEGER NOT NULL,
        UNIQUE(source, source_entry_id),
        FOREIGN KEY (batch_id) REFERENCES customer_metal_melting_batches (id)
      )
    ''');

    await _db.customStatement('''
      CREATE INDEX IF NOT EXISTS idx_customer_metal_melting_lines_source
      ON customer_metal_melting_batch_lines (source, source_entry_id)
    ''');
  }

  String _entryKey(String source, int entryId) {
    return '${source.trim().toUpperCase()}|$entryId';
  }

  Future<String> _buildMeltingBatchNo(DateTime now) async {
    final periodCode = _batchPeriodCode(now);
    final yearCode = (now.year % 100).toString().padLeft(2, '0');
    final startOfYear = DateTime(now.year);
    final endOfYear = DateTime(now.year, 12, 31, 23, 59, 59, 999);
    final rows = await _db.customSelect(
      '''
      SELECT batch_no
      FROM customer_metal_melting_batches
      WHERE created_at BETWEEN ? AND ?
        AND batch_no LIKE ?
      ''',
      variables: [
        Variable.withInt(startOfYear.millisecondsSinceEpoch),
        Variable.withInt(endOfYear.millisecondsSinceEpoch),
        Variable.withString('MT-%-$yearCode-%'),
      ],
    ).get();

    var lastSequence = 0;
    final pattern = RegExp('^MT-\\d{2}-$yearCode-(\\d+)\$');
    for (final row in rows) {
      final batchNo = row.read<String>('batch_no');
      final match = pattern.firstMatch(batchNo);
      if (match == null) {
        continue;
      }
      final sequence = int.tryParse(match.group(1) ?? '') ?? 0;
      if (sequence > lastSequence) {
        lastSequence = sequence;
      }
    }

    final nextSequence = (lastSequence + 1).toString().padLeft(3, '0');
    return 'MT-$periodCode-$nextSequence';
  }

  String _batchPeriodCode(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final year = (value.year % 100).toString().padLeft(2, '0');
    return '$month-$year';
  }
}
