part of '../app_database.dart';

extension _StockReportsAndTransfers on AppDatabase {
  Future<void> _ensureLowStockAlertSchemaInternal() async {
    await ensureStockInventorySchema();
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "low_stock_alert_rules" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "rule_mode" TEXT NOT NULL DEFAULT 'manual',
        "scope_level" TEXT NOT NULL DEFAULT 'item',
        "metal_type" TEXT NOT NULL,
        "grade_label" TEXT NOT NULL DEFAULT '',
        "item_type" TEXT NOT NULL DEFAULT 'any',
        "critical_units" INTEGER NOT NULL DEFAULT 0,
        "threshold_units" INTEGER NOT NULL DEFAULT 1,
        "target_units" INTEGER NOT NULL DEFAULT 1,
        "critical_net_weight" REAL NOT NULL DEFAULT 0.0,
        "threshold_net_weight" REAL NOT NULL DEFAULT 0.0,
        "target_net_weight" REAL NOT NULL DEFAULT 0.0,
        "target_sets" INTEGER NOT NULL DEFAULT 0,
        "target_packets" INTEGER NOT NULL DEFAULT 0,
        "reorder_target_units" INTEGER NOT NULL DEFAULT 1,
        "preferred_supplier_name" TEXT,
        "is_active" INTEGER NOT NULL DEFAULT 1,
        "created_at" INTEGER NOT NULL,
        "updated_at" INTEGER
      )
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_low_stock_rules_scope" ON "low_stock_alert_rules" ("metal_type", "item_type")',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'rule_mode',
      declaration: "TEXT NOT NULL DEFAULT 'manual'",
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'scope_level',
      declaration: "TEXT NOT NULL DEFAULT 'item'",
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'grade_label',
      declaration: "TEXT NOT NULL DEFAULT ''",
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'critical_units',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'target_units',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'critical_net_weight',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'target_net_weight',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'target_sets',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      tableName: 'low_stock_alert_rules',
      columnName: 'target_packets',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await customStatement('''
      UPDATE low_stock_alert_rules
      SET target_units = reorder_target_units
      WHERE COALESCE(target_units, 0) <= 0
    ''');
    await customStatement('''
      DELETE FROM low_stock_alert_rules
      WHERE COALESCE(rule_mode, 'manual') = 'manual'
        AND COALESCE(NULLIF(TRIM(preferred_supplier_name), ''), '') = ''
        AND LOWER(COALESCE(item_type, 'any')) = 'any'
        AND COALESCE(NULLIF(TRIM(grade_label), ''), '') = ''
        AND (
          (LOWER(metal_type) = 'gold' AND threshold_units = 3 AND reorder_target_units = 10)
          OR (LOWER(metal_type) = 'silver' AND threshold_units = 12 AND reorder_target_units = 40)
          OR (LOWER(metal_type) = 'platinum' AND threshold_units = 2 AND reorder_target_units = 6)
          OR (LOWER(metal_type) = 'diamond' AND threshold_units = 2 AND reorder_target_units = 8)
        )
    ''');
  }

  Future<void> _ensureMarketRefillReportSchemaInternal() async {
    await ensureStockInventorySchema();
    await customStatement('''
      CREATE TABLE IF NOT EXISTS market_refill_report_state (
        id INTEGER NOT NULL PRIMARY KEY,
        cleared_until INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS market_refill_line_progress (
        progress_scope INTEGER NOT NULL DEFAULT 0,
        row_key TEXT NOT NULL,
        bought_quantity INTEGER NOT NULL DEFAULT 0,
        is_checked INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (progress_scope, row_key)
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS market_refill_checkout_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        checkout_no TEXT NOT NULL UNIQUE,
        checked_out_at INTEGER NOT NULL,
        cleared_until INTEGER NOT NULL,
        sold_quantity INTEGER NOT NULL DEFAULT 0,
        item_groups INTEGER NOT NULL DEFAULT 0,
        metal_groups INTEGER NOT NULL DEFAULT 0,
        sold_net_weight REAL NOT NULL DEFAULT 0
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS market_refill_checkout_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        checkout_id INTEGER NOT NULL,
        row_key TEXT NOT NULL,
        metal TEXT NOT NULL,
        grade_label TEXT,
        company_name TEXT,
        item_type TEXT NOT NULL,
        unit_label TEXT NOT NULL,
        sold_quantity INTEGER NOT NULL DEFAULT 0,
        bought_quantity INTEGER NOT NULL DEFAULT 0,
        is_checked INTEGER NOT NULL DEFAULT 0,
        sold_net_weight REAL NOT NULL DEFAULT 0,
        last_sold_at INTEGER,
        FOREIGN KEY (checkout_id) REFERENCES market_refill_checkout_history(id)
      )
    ''');
  }

  Future<void> _ensureStockTransferSchemaInternal() async {
    await ensureStockLifecycleSchema();
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "stock_transfers" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "transfer_no" TEXT NOT NULL UNIQUE,
        "from_location" TEXT NOT NULL,
        "to_location" TEXT NOT NULL,
        "transfer_type" TEXT NOT NULL,
        "status" TEXT NOT NULL,
        "carrier_name" TEXT,
        "authorized_by" TEXT,
        "expected_date" INTEGER,
        "notes" TEXT,
        "total_units" INTEGER NOT NULL DEFAULT 0,
        "total_gross_weight" REAL NOT NULL DEFAULT 0.0,
        "total_net_weight" REAL NOT NULL DEFAULT 0.0,
        "total_fine_weight" REAL NOT NULL DEFAULT 0.0,
        "created_at" INTEGER NOT NULL,
        "updated_at" INTEGER,
        "received_at" INTEGER,
        "cancelled_at" INTEGER
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "stock_transfer_lines" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "transfer_id" INTEGER NOT NULL,
        "stock_unit_id" INTEGER NOT NULL,
        "stock_item_id" INTEGER NOT NULL,
        "unit_code" TEXT NOT NULL,
        "huid" TEXT,
        "item_name" TEXT NOT NULL,
        "metal_type" TEXT NOT NULL,
        "gross_weight" REAL NOT NULL DEFAULT 0.0,
        "net_weight" REAL NOT NULL DEFAULT 0.0,
        "fine_weight" REAL NOT NULL DEFAULT 0.0,
        "unit_cost" REAL NOT NULL DEFAULT 0.0,
        "from_status" TEXT NOT NULL,
        "to_status" TEXT NOT NULL,
        "created_at" INTEGER NOT NULL,
        FOREIGN KEY ("transfer_id") REFERENCES "stock_transfers" ("id") ON DELETE CASCADE,
        FOREIGN KEY ("stock_unit_id") REFERENCES "stock_item_units" ("id") ON DELETE RESTRICT
      )
    ''');
    await _addColumnIfMissing(
      tableName: 'stock_transfer_lines',
      columnName: 'piece_count',
      declaration: 'INTEGER',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_transfers_status" ON "stock_transfers" ("status")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_transfers_created" ON "stock_transfers" ("created_at")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_transfer_lines_transfer" ON "stock_transfer_lines" ("transfer_id")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_transfer_lines_unit" ON "stock_transfer_lines" ("stock_unit_id")',
    );
  }
}
