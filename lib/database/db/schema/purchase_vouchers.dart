part of '../app_database.dart';

extension _PurchaseVouchers on AppDatabase {
  Future<void> _ensurePurchaseVoucherSchema() async {
    await customStatement(_createPurchaseVouchersTableSql);
    await customStatement(_createPurchaseVoucherItemsTableSql);
    await _addColumnIfMissing(
      tableName: 'purchase_vouchers',
      columnName: 'entry_origin',
      declaration: "TEXT NOT NULL DEFAULT 'LEGACY'",
    );
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS purchase_voucher_origin_immutable
      BEFORE UPDATE OF entry_origin ON purchase_vouchers
      WHEN OLD.entry_origin <> 'LEGACY'
        AND NEW.entry_origin <> OLD.entry_origin
      BEGIN
        SELECT RAISE(ABORT, 'Purchase voucher origin cannot be changed');
      END
    ''');
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'wastage_percent',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'wastage_fine_weight',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'valuation_fine_weight',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'making_total',
      declaration: 'REAL',
    );
    for (final statement in _purchaseVoucherIndexSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensurePurchaseItemHuidSchema() async {
    await customStatement(_createPurchaseItemHuidTableSql);
    for (final statement in _purchaseItemHuidIndexSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureStockItemUnitSchema() async {
    await customStatement(_createStockItemUnitsTableSql);
    await _addColumnIfMissing(
      tableName: 'stock_item_units',
      columnName: 'wastage_percent',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    for (final statement in _stockItemUnitsIndexSql) {
      await customStatement(statement);
    }
  }
}
