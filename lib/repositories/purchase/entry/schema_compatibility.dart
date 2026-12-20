part of '../purchase_entry_repository.dart';

extension _SchemaCompatibility on PurchaseEntryRepository {
  Future<void> _ensurePurchaseSchemaCompatibility() async {
    await _ensureTableColumns(
      'stock_items',
      const {
        'description': 'TEXT',
        'category': "TEXT NOT NULL DEFAULT ''",
        'sub_category': "TEXT NOT NULL DEFAULT 'Purchase Inward'",
        'metal_type': "TEXT NOT NULL DEFAULT 'Gold'",
        'purity': 'TEXT',
        'gross_weight': 'REAL NOT NULL DEFAULT 0.0',
        'stone_weight': 'REAL NOT NULL DEFAULT 0.0',
        'net_weight': 'REAL NOT NULL DEFAULT 0.0',
        'wastage': 'REAL NOT NULL DEFAULT 0.0',
        'stone_type': "TEXT NOT NULL DEFAULT 'None'",
        'stone_carats': 'REAL NOT NULL DEFAULT 0.0',
        'stone_pieces': 'INTEGER NOT NULL DEFAULT 0',
        'stone_value': 'REAL NOT NULL DEFAULT 0.0',
        'making_charge': 'REAL NOT NULL DEFAULT 0.0',
        'making_charge_type': "TEXT NOT NULL DEFAULT 'Per Gram (Rs/g)'",
        'purchase_rate': 'REAL NOT NULL DEFAULT 0.0',
        'purchase_price': 'REAL NOT NULL DEFAULT 0.0',
        'mrp': 'REAL NOT NULL DEFAULT 0.0',
        'hsn_code': 'TEXT',
        'huid': 'TEXT',
        'gst_rate': 'REAL NOT NULL DEFAULT 3.0',
        'quantity': 'INTEGER NOT NULL DEFAULT 1',
        'quantity_mode': "TEXT NOT NULL DEFAULT 'PIECES'",
        'packet_count': 'INTEGER NOT NULL DEFAULT 0',
        'pieces_per_packet': 'INTEGER NOT NULL DEFAULT 1',
        'company_name': 'TEXT',
        'location': 'TEXT',
        'supplier_id': 'INTEGER',
        'supplier_name': 'TEXT',
        'status': "TEXT NOT NULL DEFAULT 'Available'",
        'is_active': 'INTEGER NOT NULL DEFAULT 1',
        'image_path': 'TEXT',
      },
    );
    await _ensureTableColumns(
      'purchase_vouchers',
      const {
        'supplier_invoice_no': 'TEXT',
        'discount_type': "TEXT NOT NULL DEFAULT 'FLAT'",
        'discount_value': 'REAL NOT NULL DEFAULT 0.0',
        'discount_amount': 'REAL NOT NULL DEFAULT 0.0',
        'gross_amount': 'REAL NOT NULL DEFAULT 0.0',
        'taxable_amount': 'REAL NOT NULL DEFAULT 0.0',
        'gst_amount': 'REAL NOT NULL DEFAULT 0.0',
        'cgst_amount': 'REAL NOT NULL DEFAULT 0.0',
        'sgst_amount': 'REAL NOT NULL DEFAULT 0.0',
        'grand_total': 'REAL NOT NULL DEFAULT 0.0',
        'cash_paid': 'REAL NOT NULL DEFAULT 0.0',
        'upi_paid': 'REAL NOT NULL DEFAULT 0.0',
        'bank_paid': 'REAL NOT NULL DEFAULT 0.0',
        'card_paid': 'REAL NOT NULL DEFAULT 0.0',
        'total_paid': 'REAL NOT NULL DEFAULT 0.0',
        'balance_due': 'REAL NOT NULL DEFAULT 0.0',
        'rate_per_kg': 'REAL NOT NULL DEFAULT 0.0',
        'metal_paid_gross_weight': 'REAL NOT NULL DEFAULT 0.0',
        'metal_paid_purity': 'REAL NOT NULL DEFAULT 0.0',
        'metal_paid_fine': 'REAL NOT NULL DEFAULT 0.0',
        'metal_paid_value': 'REAL NOT NULL DEFAULT 0.0',
        'due_mode': 'TEXT',
        'excess_mode': 'TEXT',
        'promise_date': 'INTEGER',
        'payment_meta': 'TEXT',
        'seller_photo_path': 'TEXT',
        'payment_status': "TEXT NOT NULL DEFAULT 'UNPAID'",
        'stock_entry_count': 'INTEGER NOT NULL DEFAULT 0',
        'status': "TEXT NOT NULL DEFAULT 'SAVED'",
      },
    );
    await _ensureTableColumns(
      'purchase_voucher_items',
      const {
        'quantity': 'INTEGER NOT NULL DEFAULT 1',
        'quantity_mode': "TEXT NOT NULL DEFAULT 'PIECES'",
        'packet_count': 'INTEGER NOT NULL DEFAULT 0',
        'pieces_per_packet': 'INTEGER NOT NULL DEFAULT 1',
        'item_company': 'TEXT',
        'item_segment': 'TEXT',
        'wastage_percent': 'REAL NOT NULL DEFAULT 0.0',
        'wastage_fine_weight': 'REAL NOT NULL DEFAULT 0.0',
        'valuation_fine_weight': 'REAL NOT NULL DEFAULT 0.0',
      },
    );
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS "purchase_item_huids" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "purchase_voucher_id" INTEGER NOT NULL,
        "purchase_voucher_item_id" INTEGER,
        "stock_item_id" INTEGER,
        "line_no" INTEGER NOT NULL,
        "piece_no" INTEGER NOT NULL,
        "huid" TEXT NOT NULL,
        "created_at" INTEGER NOT NULL,
        FOREIGN KEY ("purchase_voucher_id") REFERENCES "purchase_vouchers" ("id") ON DELETE CASCADE
      )
    ''');
    await _db.customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_purchase_item_huids_huid" ON "purchase_item_huids" ("huid")',
    );
    await _db.customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_purchase_item_huids_voucher" ON "purchase_item_huids" ("purchase_voucher_id")',
    );
    await _db.customStatement(_createStockItemUnitsTableSql);
    await _ensureTableColumns(
      'stock_item_units',
      const {
        'company_name': 'TEXT',
        'wastage_percent': 'REAL NOT NULL DEFAULT 0.0',
      },
    );
    for (final statement in _stockItemUnitsIndexSql) {
      await _db.customStatement(statement);
    }
    await _createUniqueHuidIndexWhenClean(
      tableName: 'purchase_item_huids',
      indexName: 'uq_purchase_item_huids_huid',
    );
    await _createUniqueHuidIndexWhenClean(
      tableName: 'stock_item_units',
      indexName: 'uq_stock_item_units_huid',
    );
  }
}
