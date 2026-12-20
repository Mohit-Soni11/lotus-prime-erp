part of '../app_database.dart';

extension _StockInventory on AppDatabase {
  Future<void> _ensureStockInventorySchemaInternal() async {
    await _ensureStockBaseSchema();
    await _ensureStockItemUnitSchema();
    await _addColumnIfMissing(
      tableName: 'stock_items',
      columnName: 'company_name',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'stock_items',
      columnName: 'quantity_mode',
      declaration: "TEXT NOT NULL DEFAULT 'PIECES'",
    );
    await _addColumnIfMissing(
      tableName: 'stock_items',
      columnName: 'packet_count',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      tableName: 'stock_items',
      columnName: 'pieces_per_packet',
      declaration: 'INTEGER NOT NULL DEFAULT 1',
    );
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'item_type',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'company_name',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'segment',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'item_name',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'current_location',
      declaration: 'TEXT',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_location" ON "stock_item_units" ("current_location")',
    );
  }

  Future<void> _ensureStockLifecycleSchemaInternal() async {
    await _ensureStockInventorySchemaInternal();
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "stock_unit_status_events" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "stock_unit_id" INTEGER NOT NULL,
        "stock_item_id" INTEGER,
        "unit_code" TEXT NOT NULL,
        "huid" TEXT,
        "batch_code" TEXT,
        "previous_status" TEXT NOT NULL,
        "new_status" TEXT NOT NULL,
        "reason" TEXT NOT NULL,
        "source_type" TEXT NOT NULL,
        "source_number" TEXT,
        "created_at" INTEGER NOT NULL,
        FOREIGN KEY ("stock_unit_id") REFERENCES "stock_item_units" ("id") ON DELETE CASCADE
      )
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_unit_status_events_unit" ON "stock_unit_status_events" ("stock_unit_id")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_stock_unit_status_events_created" ON "stock_unit_status_events" ("created_at")',
    );
  }
}
