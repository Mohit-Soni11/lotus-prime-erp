part of '../app_database.dart';

extension _GirviInterestPeriods on AppDatabase {
  Future<void> _prepareInterestPeriodSnapshots() async {
    // Lightweight module migrations may open a database before the Girvi
    // tables exist. Do not create a child table until its parent is present.
    if (!await _tableExists('girvi_loans')) return;

    await customStatement('''
      CREATE TABLE IF NOT EXISTS "girvi_interest_period_snapshots" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "girvi_id" INTEGER NOT NULL,
        "period_sequence" INTEGER NOT NULL,
        "period_from" INTEGER NOT NULL,
        "period_to" INTEGER NOT NULL,
        "interest_type" TEXT NOT NULL,
        "opening_amount" REAL NOT NULL DEFAULT 0.0,
        "monthly_rate_percent" REAL NOT NULL DEFAULT 0.0,
        "interest_per_month" REAL NOT NULL DEFAULT 0.0,
        "chargeable_months" INTEGER NOT NULL DEFAULT 0,
        "period_interest" REAL NOT NULL DEFAULT 0.0,
        "closing_amount" REAL NOT NULL DEFAULT 0.0,
        "is_finalized" INTEGER NOT NULL DEFAULT 0,
        "source" TEXT NOT NULL DEFAULT 'FINANCIAL_DOMAIN_SNAPSHOT',
        "created_at" INTEGER NOT NULL,
        "updated_at" INTEGER NOT NULL,
        FOREIGN KEY ("girvi_id") REFERENCES "girvi_loans" ("id") ON DELETE CASCADE,
        UNIQUE ("girvi_id", "period_sequence")
      )
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS "idx_girvi_interest_snapshots_loan"
      ON "girvi_interest_period_snapshots" ("girvi_id", "period_sequence")
    ''');
    final loanColumns = await _tableColumns('girvi_loans');
    if (!loanColumns.contains('release_date') ||
        !loanColumns.contains('status')) {
      return;
    }
    // v52 wrote the single simple-interest period as finalized immediately.
    // Re-open only active legacy loans so their interest can continue to grow;
    // released and recovery-closed accounts remain historically immutable.
    await customStatement('''
      UPDATE girvi_interest_period_snapshots
      SET is_finalized = 0, updated_at = (strftime('%s', 'now') * 1000)
      WHERE is_finalized = 1
        AND lower(interest_type) = 'simple'
        AND EXISTS (
          SELECT 1 FROM girvi_loans
          WHERE girvi_loans.id = girvi_interest_period_snapshots.girvi_id
            AND girvi_loans.release_date IS NULL
            AND girvi_loans.status <> 'AUCTIONED'
        )
    ''');
  }
}
