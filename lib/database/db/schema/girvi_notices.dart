part of '../app_database.dart';

extension _GirviNotices on AppDatabase {
  Future<void> _ensureGirviNoticeDocumentSchemaInternal() async {
    if (!await _tableExists('girvi_loans') ||
        !await _tableExists('girvi_notice_actions')) {
      return;
    }
    await customStatement(_createGirviNoticeDocumentsTableSql);
    for (final statement in _girviNoticeDocumentIndexSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureGirviCustomerResponseSchemaInternal() async {
    // Standalone/legacy billing databases can be opened without the Girvi
    // module tables. Do not create child foreign keys in those databases.
    if (!await _tableExists('girvi_loans') ||
        !await _tableExists('girvi_notice_actions')) {
      return;
    }
    await customStatement(_createGirviCustomerResponsesTableSql);
    for (final statement in _girviCustomerResponseIndexSql) {
      await customStatement(statement);
    }
  }

  /// Removes retired reply types and fields from the earlier promise workflow.
  /// Only responses used by the current formal notice workflow are retained.
  Future<void> _upgradeGirviCustomerResponseWorkflow() async {
    if (!await _tableExists('girvi_customer_responses')) return;
    final oldFields = await _tableColumns('girvi_customer_responses');
    final preserveAll = oldFields.contains('promised_amount') ||
        oldFields.contains('proof_reference');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS legacy_v83_girvi_responses AS
      SELECT * FROM girvi_customer_responses
      WHERE ${preserveAll ? '1' : "response_kind NOT IN ('WILL_VISIT','EXTENSION_REQUEST','RECOVERY_REQUEST')"}
    ''');
    await customStatement('''
      UPDATE "girvi_customer_responses"
      SET "response_kind" = 'EXTENSION_REQUEST'
      WHERE "response_kind" = 'HOLD_REQUEST'
        AND "promise_due_at" IS NOT NULL
    ''');
    await customStatement('''
      DELETE FROM "girvi_customer_responses"
      WHERE "response_kind" NOT IN (
        'WILL_VISIT', 'EXTENSION_REQUEST', 'RECOVERY_REQUEST'
      )
    ''');
    final columns = await _tableColumns('girvi_customer_responses');
    if (columns.contains('promised_amount')) {
      await customStatement(
        'ALTER TABLE "girvi_customer_responses" DROP COLUMN "promised_amount"',
      );
    }
    if (columns.contains('proof_reference')) {
      await customStatement(
        'ALTER TABLE "girvi_customer_responses" DROP COLUMN "proof_reference"',
      );
    }
    await customStatement(
      'DROP INDEX IF EXISTS "idx_girvi_response_open_promise"',
    );
    await customStatement('''
      CREATE INDEX IF NOT EXISTS "idx_girvi_response_open_follow_up"
      ON "girvi_customer_responses" ("girvi_id", "status", "promise_due_at")
    ''');
  }

  Future<void> _ensureGirviCollateralRecoverySchema() async {
    if (!await _tableExists('girvi_loan_items')) return;
    await _addColumnIfMissing(
      tableName: 'girvi_loan_items',
      columnName: 'recovery_disposition_status',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'girvi_loan_items',
      columnName: 'recovery_disposition_reference',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'girvi_loan_items',
      columnName: 'recovery_disposed_at',
      declaration: 'INTEGER',
    );
    await customStatement('''
      CREATE INDEX IF NOT EXISTS "idx_girvi_item_recovery_disposition"
      ON "girvi_loan_items" ("recovery_disposition_status", "recovery_disposed_at")
    ''');
  }

  Future<void> _ensureCustomerRefundPayablesSchema() async {
    await customStatement(_createCustomerRefundPayablesTableSql);
    for (final statement in _customerRefundPayablesIndexSql) {
      await customStatement(statement);
    }
  }
}
