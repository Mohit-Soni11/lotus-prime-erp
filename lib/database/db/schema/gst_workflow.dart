part of '../app_database.dart';

extension _GstWorkflow on AppDatabase {
  Future<void> _ensureGstFilingWorkflowSchemaInternal() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "gst_filing_workflow_statuses" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "period_month" TEXT NOT NULL,
        "financial_year" TEXT NOT NULL,
        "quarter_key" TEXT NOT NULL,
        "quarter_label" TEXT NOT NULL,
        "task_key" TEXT NOT NULL,
        "segment" TEXT NOT NULL DEFAULT '',
        "amount_snapshot" REAL NOT NULL DEFAULT 0.0,
        "invoice_count_snapshot" INTEGER NOT NULL DEFAULT 0,
        "portal_reference" TEXT,
        "cpin" TEXT,
        "cin" TEXT,
        "payment_mode" TEXT,
        "notes" TEXT,
        "completed" INTEGER NOT NULL DEFAULT 0,
        "completed_at" TEXT,
        "created_at" TEXT NOT NULL,
        "updated_at" TEXT NOT NULL,
        UNIQUE("period_month", "task_key", "segment")
      )
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_gst_filing_workflow_period" ON "gst_filing_workflow_statuses" ("period_month", "completed")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_gst_filing_workflow_quarter" ON "gst_filing_workflow_statuses" ("quarter_key", "task_key", "completed")',
    );
    await _addColumnIfMissing(
      tableName: 'gst_filing_workflow_statuses',
      columnName: 'portal_reference',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'gst_filing_workflow_statuses',
      columnName: 'cpin',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'gst_filing_workflow_statuses',
      columnName: 'cin',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'gst_filing_workflow_statuses',
      columnName: 'payment_mode',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'gst_filing_workflow_statuses',
      columnName: 'notes',
      declaration: 'TEXT',
    );
  }
}
