const stockFundingSchemaSql = <String>[
  '''
  CREATE TABLE IF NOT EXISTS "stock_funding_entries" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "cash_transaction_id" INTEGER NOT NULL UNIQUE,
    "bank_transaction_id" INTEGER UNIQUE,
    "metal_type" TEXT NOT NULL,
    "supplier_name" TEXT NOT NULL,
    "batch_code" TEXT,
    "created_at" INTEGER NOT NULL,
    FOREIGN KEY ("cash_transaction_id") REFERENCES "cash_transactions" ("id") ON DELETE RESTRICT,
    FOREIGN KEY ("bank_transaction_id") REFERENCES "bank_transactions" ("id") ON DELETE RESTRICT
  )
  ''',
  'CREATE INDEX IF NOT EXISTS "idx_stock_funding_batch" ON "stock_funding_entries" ("batch_code")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_funding_metal_supplier" ON "stock_funding_entries" ("metal_type", "supplier_name")',
];
