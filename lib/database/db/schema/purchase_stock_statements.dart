part of '../app_database.dart';

const String _createPurchaseVouchersTableSql = '''
  CREATE TABLE IF NOT EXISTS "purchase_vouchers" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "voucher_no" TEXT NOT NULL UNIQUE,
    "sequence_no" INTEGER NOT NULL,
    "supplier_invoice_no" TEXT,
    "source_type" TEXT NOT NULL,
    "entry_origin" TEXT NOT NULL DEFAULT 'LEGACY',
    "customer_id" INTEGER,
    "supplier_id" INTEGER,
    "party_name" TEXT NOT NULL,
    "contact_name" TEXT,
    "mobile" TEXT,
    "city" TEXT,
    "pan_number" TEXT,
    "gst_number" TEXT,
    "tax_type" TEXT NOT NULL DEFAULT 'NORMAL',
    "discount_type" TEXT NOT NULL DEFAULT 'FLAT',
    "discount_value" REAL NOT NULL DEFAULT 0.0,
    "discount_amount" REAL NOT NULL DEFAULT 0.0,
    "gross_amount" REAL NOT NULL DEFAULT 0.0,
    "taxable_amount" REAL NOT NULL DEFAULT 0.0,
    "gst_amount" REAL NOT NULL DEFAULT 0.0,
    "cgst_amount" REAL NOT NULL DEFAULT 0.0,
    "sgst_amount" REAL NOT NULL DEFAULT 0.0,
    "grand_total" REAL NOT NULL DEFAULT 0.0,
    "cash_paid" REAL NOT NULL DEFAULT 0.0,
    "upi_paid" REAL NOT NULL DEFAULT 0.0,
    "bank_paid" REAL NOT NULL DEFAULT 0.0,
    "card_paid" REAL NOT NULL DEFAULT 0.0,
    "total_paid" REAL NOT NULL DEFAULT 0.0,
    "balance_due" REAL NOT NULL DEFAULT 0.0,
    "rate_per_kg" REAL NOT NULL DEFAULT 0.0,
    "metal_paid_gross_weight" REAL NOT NULL DEFAULT 0.0,
    "metal_paid_purity" REAL NOT NULL DEFAULT 0.0,
    "metal_paid_fine" REAL NOT NULL DEFAULT 0.0,
    "metal_paid_value" REAL NOT NULL DEFAULT 0.0,
    "due_mode" TEXT,
    "excess_mode" TEXT,
    "promise_date" INTEGER,
    "payment_meta" TEXT,
    "seller_photo_path" TEXT,
    "payment_status" TEXT NOT NULL DEFAULT 'UNPAID',
    "stock_entry_count" INTEGER NOT NULL DEFAULT 0,
    "status" TEXT NOT NULL DEFAULT 'SAVED',
    "created_at" INTEGER NOT NULL,
    "updated_at" INTEGER,
    FOREIGN KEY ("customer_id") REFERENCES "customers" ("id") ON DELETE SET NULL,
    FOREIGN KEY ("supplier_id") REFERENCES "suppliers" ("id") ON DELETE SET NULL
  )
''';

const String _createPurchaseVoucherItemsTableSql = '''
  CREATE TABLE IF NOT EXISTS "purchase_voucher_items" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "purchase_voucher_id" INTEGER NOT NULL,
    "line_no" INTEGER NOT NULL,
    "sku" TEXT,
    "metal_type" TEXT NOT NULL,
    "item_description" TEXT,
    "item_segment" TEXT,
    "gross_weight" REAL NOT NULL DEFAULT 0.0,
    "less_weight" REAL NOT NULL DEFAULT 0.0,
    "net_weight" REAL NOT NULL DEFAULT 0.0,
    "purity" REAL NOT NULL DEFAULT 0.0,
    "fine_weight" REAL NOT NULL DEFAULT 0.0,
    "wastage_percent" REAL NOT NULL DEFAULT 0.0,
    "wastage_fine_weight" REAL NOT NULL DEFAULT 0.0,
    "valuation_fine_weight" REAL NOT NULL DEFAULT 0.0,
    "rate" REAL NOT NULL DEFAULT 0.0,
    "making_total" REAL,
    "quantity" INTEGER NOT NULL DEFAULT 1,
    "line_amount" REAL NOT NULL DEFAULT 0.0,
    "created_at" INTEGER NOT NULL,
    FOREIGN KEY ("purchase_voucher_id") REFERENCES "purchase_vouchers" ("id") ON DELETE CASCADE
  )
''';

const List<String> _purchaseVoucherIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_purchase_vouchers_voucher_no" ON "purchase_vouchers" ("voucher_no")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_vouchers_sequence_no" ON "purchase_vouchers" ("sequence_no")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_vouchers_customer_id" ON "purchase_vouchers" ("customer_id")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_vouchers_supplier_id" ON "purchase_vouchers" ("supplier_id")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_voucher_items_voucher_id" ON "purchase_voucher_items" ("purchase_voucher_id")',
];

const String _createStockItemUnitsTableSql = '''
CREATE TABLE IF NOT EXISTS "stock_item_units" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "stock_item_id" INTEGER NOT NULL,
  "purchase_voucher_id" INTEGER,
  "purchase_voucher_item_id" INTEGER,
  "batch_code" TEXT,
  "unit_code" TEXT NOT NULL UNIQUE,
  "piece_no" INTEGER NOT NULL,
  "metal_type" TEXT NOT NULL,
  "item_type" TEXT,
  "segment" TEXT,
  "item_name" TEXT NOT NULL,
  "company_name" TEXT,
  "huid" TEXT,
  "gross_weight" REAL NOT NULL DEFAULT 0.0,
  "less_weight" REAL NOT NULL DEFAULT 0.0,
  "net_weight" REAL NOT NULL DEFAULT 0.0,
  "purity_percent" REAL NOT NULL DEFAULT 0.0,
  "actual_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "wastage_percent" REAL NOT NULL DEFAULT 0.0,
  "wastage_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "valuation_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "rate_per_gram" REAL NOT NULL DEFAULT 0.0,
  "making_amount" REAL NOT NULL DEFAULT 0.0,
  "unit_cost" REAL NOT NULL DEFAULT 0.0,
  "supplier_id" INTEGER,
  "supplier_name" TEXT,
  "current_location" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Available',
  "created_at" INTEGER NOT NULL,
  "updated_at" INTEGER,
  "sold_at" INTEGER,
  FOREIGN KEY ("stock_item_id") REFERENCES "stock_items" ("id") ON DELETE CASCADE,
  FOREIGN KEY ("purchase_voucher_id") REFERENCES "purchase_vouchers" ("id") ON DELETE SET NULL,
  FOREIGN KEY ("purchase_voucher_item_id") REFERENCES "purchase_voucher_items" ("id") ON DELETE SET NULL
)
''';

const List<String> _stockItemUnitsIndexSql = [
  'CREATE INDEX IF NOT EXISTS idx_pos_unit_huid ON stock_item_units(TRIM(huid) COLLATE NOCASE)',
  'CREATE INDEX IF NOT EXISTS idx_pos_unit_code ON stock_item_units(TRIM(unit_code) COLLATE NOCASE)',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_stock_item" ON "stock_item_units" ("stock_item_id")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_purchase_line" ON "stock_item_units" ("purchase_voucher_item_id")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_huid" ON "stock_item_units" ("huid")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_status" ON "stock_item_units" ("status")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_item_name" ON "stock_item_units" ("item_name")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_net_weight" ON "stock_item_units" ("net_weight")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_batch" ON "stock_item_units" ("batch_code")',
];

const String _createPurchaseItemHuidTableSql = '''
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
''';

const List<String> _purchaseItemHuidIndexSql = [
  'CREATE INDEX IF NOT EXISTS idx_pos_purchase_huid ON purchase_item_huids(TRIM(huid) COLLATE NOCASE)',
  'CREATE INDEX IF NOT EXISTS idx_pos_links_by_stock ON purchase_item_huids(stock_item_id,purchase_voucher_item_id,huid)',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_item_huids_huid" ON "purchase_item_huids" ("huid")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_item_huids_voucher" ON "purchase_item_huids" ("purchase_voucher_id")',
  'CREATE INDEX IF NOT EXISTS "idx_purchase_item_huids_stock_item" ON "purchase_item_huids" ("stock_item_id")',
];
