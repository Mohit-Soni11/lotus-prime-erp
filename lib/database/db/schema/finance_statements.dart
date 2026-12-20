part of '../app_database.dart';

const String _createCustomerRefundPayablesTableSql = '''
CREATE TABLE IF NOT EXISTS "customer_refund_payables" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "updated_at" INTEGER,
  "customer_id" INTEGER NOT NULL,
  "entry_type" TEXT NOT NULL,
  "source_type" TEXT NOT NULL,
  "source_reference" TEXT,
  "amount" REAL NOT NULL DEFAULT 0.0,
  "payment_mode" TEXT,
  "notes" TEXT,
  "entry_date" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "is_voided" INTEGER NOT NULL DEFAULT 0,
  "void_reason" TEXT,
  FOREIGN KEY ("customer_id") REFERENCES "customers" ("id") ON DELETE RESTRICT
)
''';

const List<String> _customerRefundPayablesIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_customer_refund_customer" ON "customer_refund_payables" ("customer_id")',
  'CREATE INDEX IF NOT EXISTS "idx_customer_refund_reference" ON "customer_refund_payables" ("source_reference")',
  'CREATE INDEX IF NOT EXISTS "idx_customer_refund_date" ON "customer_refund_payables" ("entry_date")',
];

const String _createGirviNoticeActionsTableSql = '''
CREATE TABLE IF NOT EXISTS "girvi_notice_actions" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "updated_at" INTEGER,
  "girvi_id" INTEGER NOT NULL,
  "action_type" TEXT NOT NULL,
  "notice_action_id" INTEGER REFERENCES "girvi_notice_actions" ("id") ON DELETE RESTRICT,
  "notice_stage" INTEGER,
  "notice_text" TEXT,
  "document_hash" TEXT,
  "branding_snapshot" TEXT,
  "action_note" TEXT,
  "performed_by" TEXT,
  "approved_by" TEXT,
  "approved_at" INTEGER,
  "notice_deadline_at" INTEGER,
  "pledged_valuation" REAL NOT NULL DEFAULT 0.0,
  "recovered_amount" REAL NOT NULL DEFAULT 0.0,
  "penalty_amount" REAL NOT NULL DEFAULT 0.0,
  "settlement_total" REAL NOT NULL DEFAULT 0.0,
  "customer_balance_due" REAL NOT NULL DEFAULT 0.0,
  "customer_surplus" REAL NOT NULL DEFAULT 0.0,
  "action_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "delivery_channel" TEXT,
  "delivery_status" TEXT,
  "delivery_reference" TEXT,
  "delivered_at" INTEGER,
  FOREIGN KEY ("girvi_id") REFERENCES "girvi_loans" ("id") ON DELETE CASCADE
)
''';

const List<String> _girviNoticeActionColumnSafetySql = [
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "notice_action_id" INTEGER REFERENCES "girvi_notice_actions" ("id") ON DELETE RESTRICT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "notice_stage" INTEGER',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "document_hash" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "branding_snapshot" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "performed_by" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "approved_by" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "approved_at" INTEGER',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "notice_deadline_at" INTEGER',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "pledged_valuation" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "recovered_amount" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "penalty_amount" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "settlement_total" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "customer_balance_due" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "customer_surplus" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "delivery_channel" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "delivery_status" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "delivery_reference" TEXT',
  'ALTER TABLE "girvi_notice_actions" ADD COLUMN "delivered_at" INTEGER',
];

const List<String> _girviNoticeActionIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_action_loan" ON "girvi_notice_actions" ("girvi_id", "action_at" DESC)',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_action_stage" ON "girvi_notice_actions" ("girvi_id", "notice_stage")',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_action_type" ON "girvi_notice_actions" ("action_type")',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_action_delivery" ON "girvi_notice_actions" ("girvi_id", "delivery_status", "delivered_at" DESC)',
];

const String _createGirviNoticeDocumentsTableSql = '''
CREATE TABLE IF NOT EXISTS "girvi_notice_documents" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
  "updated_at" INTEGER,
  "girvi_id" INTEGER NOT NULL,
  "notice_action_id" INTEGER NOT NULL,
  "notice_stage" INTEGER NOT NULL,
  "language" TEXT NOT NULL,
  "notice_text" TEXT NOT NULL,
  "document_hash" TEXT NOT NULL,
  "generated_text" TEXT,
  "was_manually_edited" INTEGER NOT NULL DEFAULT 0,
  "approved_by" TEXT,
  "approved_at" INTEGER,
  UNIQUE("notice_action_id", "language"),
  FOREIGN KEY ("girvi_id") REFERENCES "girvi_loans" ("id") ON DELETE CASCADE,
  FOREIGN KEY ("notice_action_id") REFERENCES "girvi_notice_actions" ("id") ON DELETE CASCADE
)
''';

const List<String> _girviNoticeDocumentIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_document_loan_stage" ON "girvi_notice_documents" ("girvi_id", "notice_stage")',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_notice_document_action_language" ON "girvi_notice_documents" ("notice_action_id", "language")',
];

const String _createGirviCustomerResponsesTableSql = '''
CREATE TABLE IF NOT EXISTS "girvi_customer_responses" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "updated_at" INTEGER,
  "girvi_id" INTEGER NOT NULL,
  "notice_action_id" INTEGER,
  "notice_stage" INTEGER,
  "response_kind" TEXT NOT NULL,
  "contact_channel" TEXT NOT NULL,
  "response_text" TEXT NOT NULL,
  "promise_due_at" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'OPEN',
  "resolved_at" INTEGER,
  "resolution_note" TEXT,
  "received_at" INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
  "performed_by" TEXT,
  FOREIGN KEY ("girvi_id") REFERENCES "girvi_loans" ("id") ON DELETE CASCADE,
  FOREIGN KEY ("notice_action_id") REFERENCES "girvi_notice_actions" ("id") ON DELETE SET NULL
)
''';

const List<String> _girviCustomerResponseIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_girvi_response_loan_received" ON "girvi_customer_responses" ("girvi_id", "received_at" DESC)',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_response_open_follow_up" ON "girvi_customer_responses" ("girvi_id", "status", "promise_due_at")',
  'CREATE INDEX IF NOT EXISTS "idx_girvi_response_notice_action" ON "girvi_customer_responses" ("notice_action_id")',
];

class _SalesInvoiceNumberMigration {
  const _SalesInvoiceNumberMigration({
    required this.billId,
    required this.oldBillNo,
    required this.newBillNo,
    required this.legacyWasNonGst,
  });

  final int billId;
  final String oldBillNo;
  final String newBillNo;
  final bool legacyWasNonGst;
}
