import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import '../../core/storage/app_storage_paths.dart';

import '../../config/db_config.dart';
import '../../config/env_config.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_day_closure_schema.dart';
import 'package:lotus_erp/features/finance/ledger/data/day_book_bill_issue_snapshot_schema.dart';
import 'package:lotus_erp/features/finance/ledger/data/day_book_balance_verification_schema.dart';
import 'package:lotus_erp/features/finance/ledger/data/day_book_metal_verification_schema.dart';
import 'package:lotus_erp/features/finance/stock_funding/data/stock_funding_schema.dart';
import 'package:lotus_erp/features/stock/gold/data/receipts/gold_stock_receipt_tables.dart';
import '../tables/bill_items.dart';
import '../tables/bill_trade_in_items.dart';
import '../tables/bills.dart';
import '../tables/customer_refund_payables.dart';
import '../tables/customers.dart';
import '../tables/daily_rates/daily_rates.dart';
import '../tables/finance/bank_accounts.dart';
import '../tables/finance/bank_transactions.dart';
import '../tables/finance/cash_transactions.dart';
import '../tables/girvi/girvi_loans.dart';
import '../tables/girvi/girvi_payments.dart';
import '../tables/girvi/girvi_loan_items.dart';
import '../tables/girvi/girvi_item_photos.dart';
import '../tables/girvi/girvi_disbursements.dart';
import '../tables/girvi/girvi_notice_actions.dart';
import '../tables/girvi/girvi_customer_responses.dart';
import '../tables/girvi/girvi_notice_documents.dart';
import '../tables/loans.dart';
import '../tables/notifications.dart';
import '../tables/sales_orders.dart';
import '../tables/shop_profile_table.dart';
import 'package:lotus_erp/features/stock/shared/data/tables/stock_items.dart';
import 'package:lotus_erp/features/stock/shared/data/tables/stock_movements.dart';
import 'package:lotus_erp/features/stock/shared/data/tables/suppliers.dart';
import '../tables/setting/billing/sales_billing_settings.dart';
import '../tables/setting/billing/purchase_billing_settings.dart';
import '../tables/setting/billing/girvi_billing_settings.dart';
import '../tables/setting/billing/shop_print_information_settings.dart';
import '../tables/setting/billing/booking_advance_billing_settings.dart';
import '../tables/setting/metal_rate/metal_rate_ledger_tables.dart';
import 'migrations/girvi_retired_notice_cleanup.dart';
import 'migrations/sales_metal_settlement_schema.dart';
import 'migrations/database_migration_backup.dart';
import 'migrations/ledger_guards.dart';
import 'migrations/directory_indexes.dart';
import 'migrations/day_book_closed_source_guards.dart';
import 'migrations/purchase_origin_migration.dart';

// ✅ v16: Tax & GST
import '../../database/tables/setting/tax_gst/tax_gst_config_dao.dart';
import '../../database/tables/setting/tax_gst/tax_gst_config_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Customers,
    Suppliers,
    ShopProfiles,
    Bills,
    BillItems,
    BillTradeInItems,
    CustomerRefundPayables,
    SalesOrders,
    OrderAdvances,
    Loans,
    Notifications,
    StockItems,
    StockMovements,
    DailyRates,
    CashTransactions,
    BankAccounts,
    BankTransactions,
    GirviLoans,
    GirviPayments,
    GirviLoanItems,
    GirviItemPhotos,
    GirviDisbursements,
    GirviNoticeActions,
    GirviCustomerResponses,
    GirviNoticeDocuments,
    SalesBillingSettings,
    PurchaseBillingSettings,
    GirviBillingSettings,
    ShopPrintInformationSettings,
    BookingAdvanceBillingSettings,
    MetalRateProfiles,
    MetalRateRevisions,
    GoldStockReceipts,
    GoldStockReceiptLines,
    GoldReceiptSettlements,
    GoldReceiptAttachments,
    GoldReceiptAuditEvents,
    TaxGstConfigs, // ✅ v16
  ],
)
class AppDatabase extends _$AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();

  factory AppDatabase() => _instance;

  AppDatabase._internal() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => DbConfig.schemaVersion;

  Future<void> _ensureStockFundingSchema() async {
    for (final statement in stockFundingSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureFinanceDayClosureSchema() async {
    await customStatement(financeDayClosureSchemaSql.first);
    for (final statement in financeDayCloseSnapshotSchemaSql) {
      await customStatement(statement);
    }
    if (await _tableExists('cash_transactions')) {
      for (final statement in financeDayClosureSchemaSql.skip(1).take(3)) {
        await customStatement(statement);
      }
    }
    if (await _tableExists('bank_transactions')) {
      for (final statement in financeDayClosureSchemaSql.skip(4)) {
        await customStatement(statement);
      }
    }
  }

  Future<void> _ensureDayBookBillIssueSnapshotSchema() async {
    for (final statement in dayBookBillIssueSnapshotSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookBalanceVerificationSchema() async {
    for (final statement in dayBookBalanceVerificationSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookMetalVerificationSchema() async {
    for (final statement in dayBookMetalVerificationSchemaSql) {
      await customStatement(statement);
    }
  }

  Future<void> _ensureDayBookPuritySnapshotSchema() async {
    if (!await _tableExists('stock_movements')) return;
    await _addColumnIfMissing(
      tableName: 'stock_movements',
      columnName: 'purity_snapshot',
      declaration: 'TEXT',
    );
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS stock_movement_purity_snapshot_insert
      AFTER INSERT ON stock_movements
      WHEN NEW.purity_snapshot IS NULL
      BEGIN
        UPDATE stock_movements
        SET purity_snapshot = CASE
          WHEN EXISTS (SELECT 1 FROM stock_item_units u
                       WHERE u.stock_item_id = NEW.stock_item_id)
          THEN (SELECT printf('%.3f%%', MIN(u.purity_percent))
                FROM stock_item_units u
                WHERE u.stock_item_id = NEW.stock_item_id
                HAVING COUNT(*) = COUNT(CASE WHEN u.purity_percent > 0 THEN 1 END)
                   AND COUNT(DISTINCT ROUND(u.purity_percent, 3)) = 1)
          ELSE (SELECT NULLIF(TRIM(s.purity), '')
                FROM stock_items s WHERE s.id = NEW.stock_item_id)
        END
        WHERE id = NEW.id;
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS stock_movement_identity_update
      BEFORE UPDATE ON stock_movements
      WHEN NEW.source_type != OLD.source_type
        OR NEW.source_id != OLD.source_id
        OR NEW.source_line_no IS NOT OLD.source_line_no
        OR NEW.occurred_at != OLD.occurred_at
        OR (OLD.purity_snapshot IS NOT NULL
            AND NEW.purity_snapshot IS NOT OLD.purity_snapshot)
      BEGIN SELECT RAISE(ABORT, 'Stock movement source is immutable'); END
    ''');
  }

  Future<void> _ensureDayBookClosedSourceGuards() async {
    for (final entry in dayBookClosedSourceGuards.entries) {
      if (!await _tableExists(entry.key)) continue;
      for (final statement in entry.value) {
        await customStatement(statement);
      }
    }
  }

  Future<void> _rebuildDayBookHistoricalGuards() async {
    final rows = await customSelect('''
      SELECT name FROM sqlite_master WHERE type = 'trigger'
        AND (name GLOB 'cash_day_closed_*'
          OR name GLOB 'bank_day_closed_*'
          OR name GLOB 'day_book_*_closed_*'
          OR name GLOB 'bill_issue_snapshot_closed_*')
    ''').get();
    for (final row in rows) {
      final name = row.read<String>('name').replaceAll('"', '""');
      await customStatement('DROP TRIGGER IF EXISTS "$name"');
    }
    await _ensureFinanceDayClosureSchema();
    await _ensureDayBookBillIssueSnapshotSchema();
    await _ensureDayBookClosedSourceGuards();
  }

  Future<void> ensureSalesMetalSettlementSchema() async {
    await customStatement(createBillMetalPaymentAllocationsTableSql);
  }

  // ✅ DAO getter — directly use karo: AppDatabase().taxGstDao.fetchConfig()
  TaxGstConfigDao get taxGstDao => TaxGstConfigDao(this);

  Future<void>? _stockInventorySchemaFuture;
  Future<void>? _stockLifecycleSchemaFuture;
  Future<void>? _lowStockAlertSchemaFuture;
  Future<void>? _marketRefillReportSchemaFuture;
  Future<void>? _stockTransferSchemaFuture;
  Future<void>? _gstFilingWorkflowSchemaFuture;
  Future<void>? _salesGstPricingSchemaFuture;
  Future<void>? _returnReversalSchemaFuture;
  Future<void>? _girviCustomerResponseSchemaFuture;
  Future<void>? _girviNoticeDocumentSchemaFuture;

  /// Handles migration errors safely.
  ///
  /// SQLite raises "duplicate column name" when re-adding an existing column.
  /// This is expected when users upgrade across multiple schema versions.
  /// Any other error (disk full, permission denied, corruption) is logged
  /// and re-thrown so it surfaces immediately instead of silently corrupting data.
  static void _handleMigrationError(Object error, StackTrace stackTrace) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('duplicate column') ||
        msg.contains('already exists') ||
        msg.contains('duplicate')) {
      AppLogger.debug('Migration step skipped (already applied): $error');
      return;
    }
    AppLogger.error(
      'Unexpected migration failure',
      error: error,
      stackTrace: stackTrace,
    );
    throw error;
  }

  Future<bool> _tableExists(String tableName) async {
    final row = await customSelect(
      '''
      SELECT 1
      FROM sqlite_master
      WHERE type = 'table' AND name = ?
      LIMIT 1
      ''',
      variables: [Variable.withString(tableName)],
    ).getSingleOrNull();
    return row != null;
  }

  Future<Set<String>> _tableColumns(String tableName) async {
    final rows = await customSelect('PRAGMA table_info("$tableName")').get();
    return rows
        .map((row) => row.data['name'])
        .whereType<String>()
        .map((name) => name.toLowerCase())
        .toSet();
  }

  Future<void> _ensureStockBaseSchema() async {
    final migrator = createMigrator();
    if (!await _tableExists('suppliers')) {
      await migrator.createTable(suppliers);
    }
    if (!await _tableExists('stock_items')) {
      await migrator.createTable(stockItems);
    }
  }

  Future<void> _addColumnIfMissing({
    required String tableName,
    required String columnName,
    required String declaration,
  }) async {
    final columns = await _tableColumns(tableName);
    if (columns.contains(columnName.toLowerCase())) return;
    try {
      await customStatement(
        'ALTER TABLE "$tableName" ADD COLUMN "$columnName" $declaration',
      );
    } catch (error, stackTrace) {
      _handleMigrationError(error, stackTrace);
    }
  }

  Future<void> _archiveLegacyTable(String name) async {
    if (await _tableExists(name)) {
      await customStatement('ALTER TABLE "$name" RENAME TO "legacy_v83_$name"');
    }
  }

  Future<void> _ensureDirectoryIndexes() async {
    final installed = (await customSelect(
                "SELECT name FROM sqlite_master WHERE type='index' AND name LIKE 'idx_%'")
            .get())
        .map((row) => row.read<String>('name'))
        .toSet();
    for (final entry in directoryIndexes.entries) {
      if (installed.contains(entry.key)) continue;
      final (table, columns) = entry.value;
      if ((await _tableColumns(table)).containsAll(columns.split(','))) {
        await customStatement(
            'CREATE INDEX IF NOT EXISTS ${entry.key} ON $table($columns)');
      }
    }
  }

  Future<void> _installLedgerGuards() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS booking_receipt_splits(
        receipt_id INTEGER PRIMARY KEY REFERENCES order_advances(id) ON DELETE CASCADE,
        booking_no TEXT NOT NULL,
        cash_paise INTEGER NOT NULL CHECK(cash_paise >= 0),
        upi_paise INTEGER NOT NULL CHECK(upi_paise >= 0),
        card_paise INTEGER NOT NULL CHECK(card_paise >= 0),
        metal_paise INTEGER NOT NULL CHECK(metal_paise >= 0)
      )
    ''');
    if (await _tableExists('bills') &&
        (await _tableColumns('bills')).contains('source_advance_order_id')) {
      for (final sql in bookingGuards) {
        await customStatement(sql);
      }
    }
    if (await _tableExists('stock_movements') &&
        (await _tableColumns('stock_movements')).containsAll([
          'source_type',
          'source_id',
          'source_number',
          'movement_type',
          'id'
        ])) {
      for (final sql in transferGuards) {
        await customStatement(sql);
      }
    }
  }

  Future<void> ensureGstFilingWorkflowSchema() async {
    final cached = _gstFilingWorkflowSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureGstFilingWorkflowSchemaInternal();
    _gstFilingWorkflowSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _gstFilingWorkflowSchemaFuture = null;
      rethrow;
    }
  }

  Future<void> ensureSalesGstPricingSchema() async {
    final cached = _salesGstPricingSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureSalesGstPricingSchemaInternal();
    _salesGstPricingSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _salesGstPricingSchemaFuture = null;
      rethrow;
    }
  }

  Future<void> ensureSalesInvoiceSeriesMigration() async {
    await _ensureSalesInvoiceSeriesMigrationInternal();
  }

  Future<void> _ensureSalesGstPricingSchemaInternal() async {
    if (await _tableExists('bills')) {
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'document_type',
        declaration: "TEXT NOT NULL DEFAULT 'TAX_INVOICE'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_pricing_mode',
        declaration: "TEXT NOT NULL DEFAULT 'GST_EXCLUSIVE'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'tax_treatment',
        declaration: "TEXT NOT NULL DEFAULT 'TAXABLE_SUPPLY'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_exclusive_sales_amount',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_inclusive_sales_amount',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'output_gst_liability_snapshot',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
    }
    if (await _tableExists('bill_items')) {
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'gst_pricing_mode_snapshot',
        declaration: "TEXT NOT NULL DEFAULT 'GST_EXCLUSIVE'",
      );
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'tax_treatment_snapshot',
        declaration: "TEXT NOT NULL DEFAULT 'TAXABLE_SUPPLY'",
      );
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'invoice_value_snapshot',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
    }
  }

  Future<void> _ensureSalesInvoiceSeriesMigrationInternal() async {
    if (!await _tableExists('bills')) return;
    await ensureSalesGstPricingSchema();
    // Issued invoices and their ledger references must stay immutable once a
    // Day Book closing exists. New invoices already use the typed SI/TI series.
    if (await _tableExists('finance_day_closures')) {
      final closures = await customSelect(
        'SELECT 1 FROM "finance_day_closures" LIMIT 1',
      ).get();
      if (closures.isNotEmpty) return;
    }

    final billRows = await (select(bills)
          ..orderBy([
            (tbl) => OrderingTerm(expression: tbl.billDate),
            (tbl) => OrderingTerm(expression: tbl.id),
          ]))
        .get();

    final reserved = <String, Set<int>>{};
    for (final bill in billRows) {
      final parsed = PosInvoiceSeriesFormatter.parse(bill.billNo);
      if (parsed == null || parsed.isLegacy || parsed.sequence < 1) continue;
      _reservedSeries(
        reserved,
        parsed.businessCode,
        parsed.documentCode!,
        parsed.financialYearToken,
      ).add(parsed.sequence);
    }

    final mappings = <_SalesInvoiceNumberMigration>[];
    for (final bill in billRows) {
      final parsed = PosInvoiceSeriesFormatter.parse(bill.billNo);
      if (parsed == null || !parsed.isLegacy) continue;

      final fyToken =
          PosInvoiceSeriesFormatter.financialYearToken(bill.billDate);
      final documentCode =
          PosInvoiceSeriesFormatter.documentCodeForBillTypeName(
        bill.billType,
      );
      final used = _reservedSeries(
        reserved,
        parsed.businessCode,
        documentCode,
        fyToken,
      );
      var sequence = parsed.sequence < 1 ? 1 : parsed.sequence;
      while (used.contains(sequence)) {
        sequence++;
      }
      used.add(sequence);

      final nextBillNo = PosInvoiceSeriesFormatter.build(
        businessCode: parsed.businessCode,
        documentCode: documentCode,
        financialYearToken: fyToken,
        sequence: sequence,
      );
      if (nextBillNo == bill.billNo) continue;
      mappings.add(
        _SalesInvoiceNumberMigration(
          billId: bill.id,
          oldBillNo: bill.billNo,
          newBillNo: nextBillNo,
          legacyWasNonGst: bill.billNo.toUpperCase().startsWith('INV-') ||
              bill.billNo.toUpperCase().startsWith('EST-') ||
              bill.billType.trim().toUpperCase() != 'GST',
        ),
      );
    }

    if (mappings.isEmpty) return;

    await transaction(() async {
      for (final mapping in mappings) {
        await customUpdate(
          'UPDATE "bills" SET "bill_no" = ? WHERE "id" = ?',
          variables: [
            Variable.withString('__LOTUS_INVOICE_MIGRATION_${mapping.billId}'),
            Variable.withInt(mapping.billId),
          ],
          updates: {bills},
        );
      }

      for (final mapping in mappings) {
        await _rewriteSalesInvoiceReference(
          tableName: 'cash_transactions',
          columnName: 'reference_id',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await _rewriteSalesInvoiceReference(
          tableName: 'bank_transactions',
          columnName: 'reference_id',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await _rewriteSalesInvoiceReference(
          tableName: 'customer_refund_payables',
          columnName: 'source_reference',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await customUpdate(
          '''
          UPDATE "stock_movements"
          SET "source_number" = ?
          WHERE "source_number" = ?
          ''',
          variables: [
            Variable.withString(mapping.newBillNo),
            Variable.withString(mapping.oldBillNo),
          ],
          updates: {stockMovements},
        );

        await customUpdate(
          '''
          UPDATE "bills"
          SET
            "bill_no" = ?,
            "bill_type" = CASE WHEN ? = 1 THEN 'NORMAL' ELSE 'GST' END,
            "document_type" = CASE
              WHEN ? = 1 THEN 'SALES_INVOICE'
              ELSE 'TAX_INVOICE'
            END,
            "gst_pricing_mode" = CASE
              WHEN ? = 1 THEN 'GST_EXCLUSIVE'
              ELSE COALESCE(NULLIF("gst_pricing_mode", ''), 'GST_EXCLUSIVE')
            END,
            "tax_treatment" = CASE
              WHEN ? = 1 THEN 'NON_GST_SALE'
              ELSE 'TAXABLE_SUPPLY'
            END,
            "updated_at" = ?
          WHERE "id" = ?
          ''',
          variables: [
            Variable.withString(mapping.newBillNo),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withDateTime(DateTime.now()),
            Variable.withInt(mapping.billId),
          ],
          updates: {bills},
        );
      }
    });

    AppLogger.info(
      'Migrated ${mappings.length} legacy sales invoice numbers to compact FY series.',
    );
  }

  Set<int> _reservedSeries(
    Map<String, Set<int>> reserved,
    String businessCode,
    String documentCode,
    String financialYearToken,
  ) {
    final key = '$businessCode|$documentCode|$financialYearToken';
    return reserved.putIfAbsent(key, () => <int>{});
  }

  Future<void> _rewriteSalesInvoiceReference({
    required String tableName,
    required String columnName,
    required String oldBillNo,
    required String newBillNo,
  }) async {
    if (!await _tableExists(tableName)) return;
    final columns = await _tableColumns(tableName);
    if (!columns.contains(columnName.toLowerCase())) return;
    await customUpdate(
      '''
      UPDATE "$tableName"
      SET "$columnName" = ? || substr("$columnName", length(?) + 1)
      WHERE "$columnName" = ? OR "$columnName" LIKE ?
      ''',
      variables: [
        Variable.withString(newBillNo),
        Variable.withString(oldBillNo),
        Variable.withString(oldBillNo),
        Variable.withString('$oldBillNo#%'),
      ],
    );
  }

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

  Future<void> ensureStockInventorySchema() async {
    final cached = _stockInventorySchemaFuture;
    if (cached != null) return cached;
    final future = _ensureStockInventorySchemaInternal();
    _stockInventorySchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _stockInventorySchemaFuture = null;
      rethrow;
    }
  }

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

  Future<void> ensureStockLifecycleSchema() async {
    final cached = _stockLifecycleSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureStockLifecycleSchemaInternal();
    _stockLifecycleSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _stockLifecycleSchemaFuture = null;
      rethrow;
    }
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

  Future<void> ensureReturnReversalSchema() async {
    final cached = _returnReversalSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureReturnReversalSchemaInternal();
    _returnReversalSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _returnReversalSchemaFuture = null;
      rethrow;
    }
  }

  Future<void> _ensureReturnReversalSchemaInternal() async {
    await _ensureStockLifecycleSchemaInternal();
    await customStatement(_createPurchaseVouchersTableSql);
    await customStatement(_createPurchaseVoucherItemsTableSql);
    for (final indexSql in _purchaseVoucherIndexSql) {
      await customStatement(indexSql);
    }
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'quantity_mode',
      declaration: "TEXT NOT NULL DEFAULT 'PIECES'",
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'packet_count',
      declaration: 'INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'pieces_per_packet',
      declaration: 'INTEGER NOT NULL DEFAULT 1',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'item_company',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'item_segment',
      declaration: 'TEXT',
    );
    await _addColumnIfMissing(
      tableName: 'purchase_voucher_items',
      columnName: 'valuation_fine_weight',
      declaration: 'REAL NOT NULL DEFAULT 0.0',
    );
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "return_vouchers" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "voucher_no" TEXT NOT NULL UNIQUE,
        "operation_type" TEXT NOT NULL,
        "source_type" TEXT NOT NULL,
        "source_id" INTEGER NOT NULL,
        "source_number" TEXT NOT NULL,
        "customer_id" INTEGER,
        "customer_name" TEXT,
        "mobile" TEXT,
        "settlement_mode" TEXT NOT NULL,
        "original_total_amount" REAL NOT NULL DEFAULT 0.0,
        "return_value" REAL NOT NULL DEFAULT 0.0,
        "due_adjusted_amount" REAL NOT NULL DEFAULT 0.0,
        "refund_payable_amount" REAL NOT NULL DEFAULT 0.0,
        "making_returned_amount" REAL NOT NULL DEFAULT 0.0,
        "status" TEXT NOT NULL DEFAULT 'POSTED',
        "operator_note" TEXT,
        "created_at" INTEGER NOT NULL,
        "updated_at" INTEGER
      )
    ''');
    await _ensureReturnVoucherColumns();
    await customStatement('''
      CREATE TABLE IF NOT EXISTS "return_voucher_lines" (
        "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        "return_voucher_id" INTEGER NOT NULL,
        "source_type" TEXT NOT NULL,
        "source_id" INTEGER NOT NULL,
        "source_number" TEXT NOT NULL,
        "source_line_no" INTEGER NOT NULL,
        "source_bill_item_id" INTEGER,
        "stock_item_id" INTEGER,
        "stock_unit_id" INTEGER,
        "stock_disposition" TEXT NOT NULL,
        "metal_type" TEXT NOT NULL,
        "item_description" TEXT NOT NULL,
        "huid" TEXT,
        "quantity" INTEGER NOT NULL DEFAULT 1,
        "quantity_unit_code" TEXT,
        "purity" TEXT,
        "sold_net_weight" REAL NOT NULL DEFAULT 0.0,
        "received_net_weight" REAL NOT NULL DEFAULT 0.0,
        "short_weight" REAL NOT NULL DEFAULT 0.0,
        "rate" REAL NOT NULL DEFAULT 0.0,
        "sold_item_value" REAL NOT NULL DEFAULT 0.0,
        "adjusted_item_value" REAL NOT NULL DEFAULT 0.0,
        "available_making_amount" REAL NOT NULL DEFAULT 0.0,
        "making_returned_amount" REAL NOT NULL DEFAULT 0.0,
        "metal_return_amount" REAL NOT NULL DEFAULT 0.0,
        "line_return_value" REAL NOT NULL DEFAULT 0.0,
        "huid_matched" INTEGER NOT NULL DEFAULT 1,
        "unit_matched" INTEGER NOT NULL DEFAULT 1,
        "status" TEXT NOT NULL DEFAULT 'POSTED',
        "created_at" INTEGER NOT NULL,
        FOREIGN KEY ("return_voucher_id") REFERENCES "return_vouchers" ("id") ON DELETE CASCADE
      )
    ''');
    await _ensureReturnVoucherLineColumns();
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_return_vouchers_source" ON "return_vouchers" ("source_type", "source_id")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_return_vouchers_status" ON "return_vouchers" ("status")',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS "idx_return_lines_source" ON "return_voucher_lines" ("source_type", "source_id", "source_line_no")',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS "uq_return_lines_posted_source" ON "return_voucher_lines" ("source_type", "source_id", "source_line_no") WHERE "status" <> \'VOIDED\'',
    );
  }

  Future<void> _ensureReturnVoucherColumns() async {
    final columns = <String, String>{
      'voucher_no': 'TEXT NOT NULL DEFAULT ""',
      'operation_type': 'TEXT NOT NULL DEFAULT "SALES_RETURN"',
      'source_type': 'TEXT NOT NULL DEFAULT ""',
      'source_id': 'INTEGER NOT NULL DEFAULT 0',
      'source_number': 'TEXT NOT NULL DEFAULT ""',
      'customer_id': 'INTEGER',
      'customer_name': 'TEXT',
      'mobile': 'TEXT',
      'settlement_mode': 'TEXT NOT NULL DEFAULT "REFUND_PAYABLE"',
      'original_total_amount': 'REAL NOT NULL DEFAULT 0.0',
      'return_value': 'REAL NOT NULL DEFAULT 0.0',
      'due_adjusted_amount': 'REAL NOT NULL DEFAULT 0.0',
      'refund_payable_amount': 'REAL NOT NULL DEFAULT 0.0',
      'making_returned_amount': 'REAL NOT NULL DEFAULT 0.0',
      'status': 'TEXT NOT NULL DEFAULT "POSTED"',
      'operator_note': 'TEXT',
      'created_at': 'INTEGER NOT NULL DEFAULT 0',
      'updated_at': 'INTEGER',
    };
    for (final entry in columns.entries) {
      await _addColumnIfMissing(
        tableName: 'return_vouchers',
        columnName: entry.key,
        declaration: entry.value,
      );
    }
  }

  Future<void> _ensureReturnVoucherLineColumns() async {
    final columns = <String, String>{
      'return_voucher_id': 'INTEGER NOT NULL DEFAULT 0',
      'source_type': 'TEXT NOT NULL DEFAULT ""',
      'source_id': 'INTEGER NOT NULL DEFAULT 0',
      'source_number': 'TEXT NOT NULL DEFAULT ""',
      'source_line_no': 'INTEGER NOT NULL DEFAULT 0',
      'source_bill_item_id': 'INTEGER',
      'stock_item_id': 'INTEGER',
      'stock_unit_id': 'INTEGER',
      'stock_disposition': 'TEXT NOT NULL DEFAULT "NOT_APPLICABLE"',
      'metal_type': 'TEXT NOT NULL DEFAULT ""',
      'item_description': 'TEXT NOT NULL DEFAULT ""',
      'huid': 'TEXT',
      'quantity': 'INTEGER NOT NULL DEFAULT 1',
      'quantity_unit_code': 'TEXT',
      'purity': 'TEXT',
      'sold_net_weight': 'REAL NOT NULL DEFAULT 0.0',
      'received_net_weight': 'REAL NOT NULL DEFAULT 0.0',
      'short_weight': 'REAL NOT NULL DEFAULT 0.0',
      'rate': 'REAL NOT NULL DEFAULT 0.0',
      'sold_item_value': 'REAL NOT NULL DEFAULT 0.0',
      'adjusted_item_value': 'REAL NOT NULL DEFAULT 0.0',
      'available_making_amount': 'REAL NOT NULL DEFAULT 0.0',
      'making_returned_amount': 'REAL NOT NULL DEFAULT 0.0',
      'metal_return_amount': 'REAL NOT NULL DEFAULT 0.0',
      'line_return_value': 'REAL NOT NULL DEFAULT 0.0',
      'huid_matched': 'INTEGER NOT NULL DEFAULT 1',
      'unit_matched': 'INTEGER NOT NULL DEFAULT 1',
      'status': 'TEXT NOT NULL DEFAULT "POSTED"',
      'created_at': 'INTEGER NOT NULL DEFAULT 0',
    };
    for (final entry in columns.entries) {
      await _addColumnIfMissing(
        tableName: 'return_voucher_lines',
        columnName: entry.key,
        declaration: entry.value,
      );
    }
  }

  Future<void> ensureLowStockAlertSchema() async {
    final cached = _lowStockAlertSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureLowStockAlertSchemaInternal();
    _lowStockAlertSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _lowStockAlertSchemaFuture = null;
      rethrow;
    }
  }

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

  Future<void> ensureMarketRefillReportSchema() async {
    final cached = _marketRefillReportSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureMarketRefillReportSchemaInternal();
    _marketRefillReportSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _marketRefillReportSchemaFuture = null;
      rethrow;
    }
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

  Future<void> ensureStockTransferSchema() async {
    final cached = _stockTransferSchemaFuture;
    if (cached != null) return cached;
    final future = _ensureStockTransferSchemaInternal();
    _stockTransferSchemaFuture = future;
    try {
      await future;
    } catch (_) {
      _stockTransferSchemaFuture = null;
      rethrow;
    }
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

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
            'CREATE UNIQUE INDEX IF NOT EXISTS "idx_customers_membership_id" ON "customers" ("membership_id") WHERE "membership_id" IS NOT NULL',
          );
          await _ensurePurchaseVoucherSchema();
          await _ensurePurchaseItemHuidSchema();
          await _ensureStockInventorySchemaInternal();
          await _ensureGirviPaymentReceiptIndex();
          await ensureGirviNoticeActionSchema();
          await ensureGirviInterestPeriodSnapshotSchema();
          await _ensureReturnReversalSchemaInternal();
          await ensureSalesMetalSettlementSchema();
          await _ensureFinanceDayClosureSchema();
          await _ensureDayBookBillIssueSnapshotSchema();
          await _ensureDayBookBalanceVerificationSchema();
          await _ensureDayBookMetalVerificationSchema();
          await _ensureDayBookPuritySnapshotSchema();
          await _ensureDayBookClosedSourceGuards();
          await _ensureStockFundingSchema();
          await _installLedgerGuards();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from > to) {
            throw StateError('Update Lotus ERP before opening this database.');
          }
          AppLogger.info('Migrating database from v$from to v$to');

          if (from < 2) {
            await m.createTable(dailyRates);
          }
          if (from < 3) {
            await m.addColumn(customers, customers.entityType);
            await m.addColumn(customers, customers.firstName);
            await m.addColumn(customers, customers.lastName);
            await m.addColumn(customers, customers.companyName);
            await m.addColumn(customers, customers.contactPersonName);
            await m.addColumn(customers, customers.dateOfBirth);
            await m.addColumn(customers, customers.gender);
            await m.addColumn(customers, customers.anniversaryDate);
            await m.addColumn(customers, customers.whatsapp);
            await m.addColumn(customers, customers.email);
            await m.addColumn(customers, customers.alternateContact);
            await m.addColumn(customers, customers.panNumber);
            await m.addColumn(customers, customers.idProofType);
            await m.addColumn(customers, customers.idProofNumber);
            await m.addColumn(customers, customers.idProofDocPath);
            await m.addColumn(customers, customers.gstNumber);
            await m.addColumn(customers, customers.addressLine1);
            await m.addColumn(customers, customers.addressLine2);
            await m.addColumn(customers, customers.country);
            await m.addColumn(customers, customers.state);
            await m.addColumn(customers, customers.pincode);
            await m.addColumn(customers, customers.customerTier);
            await m.addColumn(customers, customers.membershipId);
          }
          if (from < 4) {
            await m.addColumn(stockItems, stockItems.description);
            await m.addColumn(stockItems, stockItems.category);
            await m.addColumn(stockItems, stockItems.purity);
            await m.addColumn(stockItems, stockItems.grossWeight);
            await m.addColumn(stockItems, stockItems.netWeight);
            await m.addColumn(stockItems, stockItems.wastage);
            await m.addColumn(stockItems, stockItems.makingCharge);
            await m.addColumn(stockItems, stockItems.makingChargeType);
            await m.addColumn(stockItems, stockItems.quantity);
            await m.addColumn(stockItems, stockItems.imagePath);
            await m.addColumn(stockItems, stockItems.location);
            await m.addColumn(stockItems, stockItems.isActive);
          }
          if (from < 5) await m.createTable(cashTransactions);
          if (from < 6) await m.addColumn(bills, bills.paidAmount);
          if (from < 7) {
            await m.createTable(bankAccounts);
            await m.createTable(bankTransactions);
          }
          if (from < 9) {
            await m.createTable(girviLoans);
            await m.createTable(girviPayments);
          }
          if (from < 10) {
            await m.createTable(suppliers);
            try {
              await m.addColumn(stockItems, stockItems.stoneValue);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(stockItems, stockItems.purchaseRate);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(stockItems, stockItems.supplierId);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
          }
          if (from < 12) {
            await _ensurePurchaseVoucherSchema();
          }
          if (from < 14) {
            try {
              await customStatement('DROP TABLE IF EXISTS "billing_settings"');
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            await m.createTable(salesBillingSettings);
            await m.createTable(purchaseBillingSettings);
          }
          if (from < 15) {
            await m.createTable(girviBillingSettings);
          }

          // ✅ v16 — Tax & GST table
          if (from < 16) {
            await m.createTable(taxGstConfigs);
            AppLogger.info('v16 migration applied for TaxGstConfigs.');
          }

          if (from < 17) {
            await _ensurePurchaseVoucherSchema();
            final purchaseVoucherUpgradeSql = <String>[
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "supplier_invoice_no" TEXT',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "upi_paid" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "rate_per_kg" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_gross_weight" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_purity" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_fine" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_value" REAL NOT NULL DEFAULT 0.0',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "due_mode" TEXT',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "excess_mode" TEXT',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "promise_date" INTEGER',
              'ALTER TABLE "purchase_vouchers" ADD COLUMN "payment_meta" TEXT',
              'ALTER TABLE "purchase_voucher_items" ADD COLUMN "quantity" INTEGER NOT NULL DEFAULT 1',
            ];

            for (final statement in purchaseVoucherUpgradeSql) {
              try {
                await customStatement(statement);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
            }

            AppLogger.info('v17 purchase voucher migration applied.');
          }

          if (from < 18) {
            try {
              await m.addColumn(bills, bills.billingMode);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.billType);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.paymentStatus);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.taxableAmount);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.cgstAmount);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.sgstAmount);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.gstAmount);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.makingTotal);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.cashPaid);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.upiPaid);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.cardPaid);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.advancePaid);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.dueAmount);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.tradeInDeduction);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.tradeInMode);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(bills, bills.promiseDate);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }

            try {
              await m.addColumn(billItems, billItems.lineNo);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.metalType);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.quantity);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.lessWeight);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.lessWeightPerPiece);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.fineWeight);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.makingChargeType);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.makingChargeInput);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.linkedStockItemId);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            try {
              await m.addColumn(billItems, billItems.linkedStockSku);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }

            try {
              await m.createTable(billTradeInItems);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }

            AppLogger.info('v18 sales audit migration applied.');
          }

          if (from < 19) {
            await _repairBillingSetupTables(m);
            AppLogger.info('v19 billing setup settings migration applied.');
          }

          if (from < 20) {
            try {
              await m.addColumn(girviLoans, girviLoans.huidNumber);
            } catch (error) {
              AppLogger.warning('v20 Girvi HUID migration skipped: $error');
            }
            try {
              await m.addColumn(girviLoans, girviLoans.itemPhotoPath);
            } catch (error) {
              AppLogger.warning(
                'v20 Girvi item photo migration skipped: $error',
              );
            }
            try {
              await m.addColumn(girviLoans, girviLoans.invoiceGenerated);
            } catch (error) {
              AppLogger.warning(
                'v20 Girvi invoice flag migration skipped: $error',
              );
            }
            AppLogger.info(
                'v20 girvi invoice item metadata migration applied.');
          }

          if (from < 21) {
            await m.createTable(girviLoanItems);
            await m.createTable(girviItemPhotos);
            await m.createTable(girviDisbursements);
            await _backfillGirviStructuredDetails();
            AppLogger.info(
                'v21 structured girvi items, photos and disbursements applied.');
          }

          if (from < 22) {
            try {
              await m.addColumn(
                girviBillingSettings,
                girviBillingSettings.termsAndConditionsHindi,
              );
            } catch (error) {
              AppLogger.warning(
                'v22 Girvi Hindi terms migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviBillingSettings,
                girviBillingSettings.customerDeclaration,
              );
            } catch (error) {
              AppLogger.warning(
                'v22 Girvi customer declaration migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviBillingSettings,
                girviBillingSettings.customerDeclarationHindi,
              );
            } catch (error) {
              AppLogger.warning(
                'v22 Girvi Hindi declaration migration skipped: $error',
              );
            }
            AppLogger.info(
                'v22 bilingual Girvi terms and declaration applied.');
          }

          if (from < 23) {
            try {
              await m.addColumn(shopProfiles, shopProfiles.logoPath);
            } catch (error) {
              AppLogger.warning(
                'v23 shop logo path migration skipped: $error',
              );
            }
            try {
              await m.addColumn(shopProfiles, shopProfiles.logoShape);
            } catch (error) {
              AppLogger.warning(
                'v23 shop logo shape migration skipped: $error',
              );
            }
            try {
              await m.addColumn(shopProfiles, shopProfiles.signaturePath);
            } catch (error) {
              AppLogger.warning(
                'v23 shop signature path migration skipped: $error',
              );
            }
            try {
              await m.addColumn(shopProfiles, shopProfiles.signatureShape);
            } catch (error) {
              AppLogger.warning(
                'v23 shop signature shape migration skipped: $error',
              );
            }
            AppLogger.info(
                'v23 Shop Profile identity paths and shapes applied.');
          }

          if (from < 24) {
            final hasBillsTable = await _tableExists('bills');
            if (hasBillsTable) {
              try {
                await m.addColumn(bills, bills.sourceAdvanceOrderId);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
              try {
                await m.addColumn(bills, bills.sourceAdvanceOrderNo);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }

              if (await _tableExists('sales_orders')) {
                await _backfillAdvanceBillSources();
              } else {
                AppLogger.warning(
                  'v24 advance bill source backfill skipped: sales_orders table missing.',
                );
              }
              AppLogger.info(
                  'v24 advance order to sales bill source links applied.');
            } else {
              AppLogger.warning(
                'v24 advance bill source migration skipped: bills table missing.',
              );
            }
          }

          if (from < 25) {
            try {
              await m.addColumn(
                girviLoans,
                girviLoans.expectedDeliveryDate,
              );
            } catch (error) {
              AppLogger.warning(
                'v25 expected Girvi delivery date migration skipped: $error',
              );
            }
            try {
              await m.addColumn(girviLoans, girviLoans.deliveredAt);
            } catch (error) {
              AppLogger.warning(
                'v25 Girvi delivered-at migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviPayments,
                girviPayments.principalComponent,
              );
            } catch (error) {
              AppLogger.warning(
                'v25 Girvi principal component migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviPayments,
                girviPayments.interestComponent,
              );
            } catch (error) {
              AppLogger.warning(
                'v25 Girvi interest component migration skipped: $error',
              );
            }
            AppLogger.info(
              'v25 Girvi settlement and delivery workflow applied.',
            );
          }

          if (from < 26) {
            try {
              await m.addColumn(girviLoans, girviLoans.releaseDiscount);
            } catch (error) {
              AppLogger.warning(
                'v26 Girvi release discount migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviPayments,
                girviPayments.principalDiscountComponent,
              );
            } catch (error) {
              AppLogger.warning(
                'v26 Girvi principal discount migration skipped: $error',
              );
            }
            try {
              await m.addColumn(
                girviPayments,
                girviPayments.interestDiscountComponent,
              );
            } catch (error) {
              AppLogger.warning(
                'v26 Girvi interest discount migration skipped: $error',
              );
            }
            AppLogger.info(
              'v26 Girvi release discount audit fields applied.',
            );
          }

          if (from < 27) {
            await _ensureGirviPaymentReceiptIndex();
            AppLogger.info(
              'v27 Girvi payment receipt uniqueness safeguards applied.',
            );
          }

          if (from < 28) {
            await ensureGirviNoticeActionSchema();
            AppLogger.info(
              'v28 Girvi notice action audit schema applied.',
            );
          }

          if (from < 29) {
            await m.createTable(customerRefundPayables);
            AppLogger.info('v29 customer refund payable ledger applied.');
          }

          if (from < 32) {
            await m.createTable(shopPrintInformationSettings);
            AppLogger.info(
              'v32 shop print information settings applied.',
            );
          }

          if (from < 33) {
            await m.createTable(goldStockReceipts);
            await m.createTable(goldStockReceiptLines);
            await m.createTable(goldReceiptSettlements);
            await m.createTable(goldReceiptAttachments);
            await m.createTable(goldReceiptAuditEvents);
            AppLogger.info('v33 Gold stock receipt schema applied.');
          }

          if (from < 34) {
            try {
              await m.createTable(stockMovements);
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            AppLogger.info('v34 stock movement ledger applied.');
          }

          if (from < 35) {
            await _ensurePurchaseItemHuidSchema();
            AppLogger.info('v35 purchase item HUID serial schema applied.');
          }

          if (from < 36) {
            await _ensurePurchaseVoucherSchema();
            try {
              await customStatement(
                'ALTER TABLE "purchase_voucher_items" ADD COLUMN "item_segment" TEXT',
              );
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            AppLogger.info('v36 purchase item segment field applied.');
          }

          if (from < 37) {
            await _ensurePurchaseVoucherSchema();
            try {
              await customStatement(
                'ALTER TABLE "purchase_voucher_items" ADD COLUMN "wastage_fine_weight" REAL NOT NULL DEFAULT 0.0',
              );
              await customStatement(
                'ALTER TABLE "purchase_voucher_items" ADD COLUMN "valuation_fine_weight" REAL NOT NULL DEFAULT 0.0',
              );
            } catch (e, s) {
              _handleMigrationError(e, s);
            }
            AppLogger.info('v37 purchase item valuation fine fields applied.');
          }

          if (from < 38) {
            await ensureStockInventorySchema();
            AppLogger.info('v38 stock item unit tracking schema applied.');
          }

          if (from < 39) {
            if (await _tableExists('bill_items')) {
              try {
                await m.addColumn(billItems, billItems.linkedStockUnitId);
                await m.addColumn(billItems, billItems.stockUnitCost);
                await m.addColumn(billItems, billItems.stockProfitAmount);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
              AppLogger.info('v39 sales stock valuation fields applied.');
            } else {
              AppLogger.warning(
                'v39 sales stock valuation fields skipped because bill_items table is missing.',
              );
            }
          }

          if (from < 40) {
            if (await _tableExists('bill_old_gold_items')) {
              try {
                await m.addColumn(
                  billTradeInItems,
                  billTradeInItems.settlementType,
                );
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
              AppLogger.info(
                'v40 customer metal settlement type applied to sales metal rows.',
              );
            } else {
              AppLogger.warning(
                'v40 customer metal settlement type skipped because bill_old_gold_items table is missing.',
              );
            }
          }

          if (from < 41) {
            if (await _tableExists('bill_items')) {
              try {
                await m.addColumn(billItems, billItems.hsnCode);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
              AppLogger.info('v41 sales bill item HSN snapshot applied.');
            } else {
              AppLogger.warning(
                'v41 sales bill item HSN snapshot skipped because bill_items table is missing.',
              );
            }
          }

          if (from < 42) {
            if (await _tableExists('bills')) {
              try {
                await m.addColumn(bills, bills.roundOffAmount);
              } catch (e, s) {
                _handleMigrationError(e, s);
              }
              AppLogger.info('v42 sales bill round-off amount applied.');
            } else {
              AppLogger.warning(
                'v42 sales bill round-off skipped because bills table is missing.',
              );
            }
          }

          if (from < 43) {
            if (await _tableExists('bills')) {
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'customer_gstin_snapshot',
                declaration: 'TEXT',
              );
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'place_of_supply_snapshot',
                declaration: 'TEXT',
              );
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'customer_state_code_snapshot',
                declaration: 'TEXT',
              );
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'shop_gstin_snapshot',
                declaration: 'TEXT',
              );
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'shop_state_code_snapshot',
                declaration: 'TEXT',
              );
              await _addColumnIfMissing(
                tableName: 'bills',
                columnName: 'igst_amount',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
            }
            if (await _tableExists('bill_items')) {
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'taxable_amount_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'gst_rate_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'cgst_amount_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'sgst_amount_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'igst_amount_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'gst_amount_snapshot',
                declaration: 'REAL NOT NULL DEFAULT 0.0',
              );
            }
            AppLogger.info(
              'v43 GST filing invoice snapshot columns applied.',
            );
          }

          if (from < 45) {
            await ensureSalesGstPricingSchema();
            AppLogger.info(
              'v45 sales GST pricing mode and document snapshots applied.',
            );
          }

          if (from < 46) {
            await ensureSalesInvoiceSeriesMigration();
            AppLogger.info(
              'v46 compact financial-year sales invoice series applied.',
            );
          }

          if (from < 49) {
            if (await _tableExists('bill_items')) {
              await _addColumnIfMissing(
                tableName: 'bill_items',
                columnName: 'quantity_unit_code',
                declaration: "TEXT NOT NULL DEFAULT 'PCS'",
              );
              await customStatement('''
                UPDATE bill_items
                SET quantity_unit_code = CASE
                  WHEN LOWER(COALESCE(item_name, '')) LIKE '%payal%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%anklet%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%jhumka%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%jumka%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%jhumki%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%earring%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%ear ring%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%tops%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%bali%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%kundal%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%bichhiya%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%bichia%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%toe ring%'
                    THEN 'PAIR'
                  WHEN LOWER(COALESCE(item_name, '')) LIKE '%packet%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%pkt%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%pack%'
                    OR LOWER(COALESCE(item_name, '')) LIKE '%pouch%'
                    THEN 'PACK'
                  WHEN LOWER(COALESCE(item_name, '')) LIKE '%set%'
                    THEN 'SET'
                  ELSE quantity_unit_code
                END
                WHERE quantity_unit_code = 'PCS'
              ''');
              AppLogger.info(
                'v49 sales bill item quantity unit snapshot applied.',
              );
            } else {
              AppLogger.warning(
                'v49 sales bill item quantity unit skipped because bill_items table is missing.',
              );
            }
          }
          if (from < 51) {
            await m.createTable(bookingAdvanceBillingSettings);
            AppLogger.info(
              'v51 booking advance billing settings applied.',
            );
          }
          if (from < 52) {
            await ensureGirviInterestPeriodSnapshotSchema();
            AppLogger.info(
              'v52 Girvi interest period snapshot schema applied.',
            );
          }
          if (from < 53) {
            // Some lightweight legacy databases used by billing migrations do
            // not contain the Girvi module tables. Their upgrade must remain
            // independent from this optional field.
            if (await _tableExists('girvi_loans')) {
              await m.addColumn(
                girviLoans,
                girviLoans.interestCalculationType,
              );
            }
            AppLogger.info(
              'v53 Girvi interest method snapshot field applied.',
            );
          }
          if (from < 54) {
            await ensureGirviNoticeActionSchema();
            AppLogger.info('v54 Girvi notice audit metadata applied.');
          }
          if (from < 55) {
            await _ensureGirviCollateralRecoverySchema();
            AppLogger.info(
                'v55 Girvi collateral recovery disposition applied.');
          }
          if (from < 56) {
            if (await _tableExists('girvi_billing_settings')) {
              await customStatement(
                'UPDATE "girvi_billing_settings" SET "notice_days" = 7',
              );
            }
            AppLogger.info('v56 one-week Girvi notice workflow applied.');
          }
          if (from < 57) {
            await ensureGirviCustomerResponseSchema();
            AppLogger.info(
                'v57 Girvi customer response evidence schema applied.');
          }
          if (from < 58) {
            await ensureGirviNoticeDocumentSchema();
            AppLogger.info('v58 bilingual Girvi notice documents applied.');
          }
          if (from < 59) {
            await ensureGirviNoticeActionSchema();
            AppLogger.info('v59 single formal Girvi notice workflow applied.');
          }
          if (from < 60) {
            for (final entry in <String, List<String>>{
              'girvi_loans': ['rate_per_gram', 'total_value', 'ltv_percent'],
              'girvi_loan_items': [
                'valuation_method',
                'valuation_purity_percent',
                'fine_weight',
                'rate_per_gram',
                'valuation_amount',
              ],
            }.entries) {
              if (!await _tableExists(entry.key)) continue;
              final columns = await _tableColumns(entry.key);
              for (final column in entry.value) {
                if (columns.contains(column)) {
                  await customStatement(
                    'ALTER TABLE "${entry.key}" DROP COLUMN "$column"',
                  );
                }
              }
            }
            AppLogger.info('v60 Girvi pledge valuation removed.');
          }
          if (from < 61) {
            await ensureGirviNoticeActionSchema();
            AppLogger.info(
                'v61 approved Girvi notice branding snapshot applied.');
          }
          if (from < 62 && await _tableExists('girvi_notice_actions')) {
            for (final name
                in retiredGirviNoticeCleanupSql.map((e) => e.table).toSet()) {
              if (await _tableExists(name)) {
                await customStatement(
                    'CREATE TABLE IF NOT EXISTS "legacy_v62_$name" AS SELECT * FROM "$name"');
              }
            }
            for (final cleanup in retiredGirviNoticeCleanupSql) {
              if (await _tableExists(cleanup.table)) {
                await customStatement(cleanup.statement);
              }
            }
            AppLogger.info('v62 retired staged Girvi notices removed.');
          }
          // The v83 migration archives retired records before cleanup.
          if (from < 65) {
            await m.createTable(metalRateProfiles);
            await m.createTable(metalRateRevisions);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS "idx_metal_rate_revisions_metal_effective" '
              'ON "metal_rate_revisions" ("metal_key", "effective_at" DESC)',
            );
            AppLogger.info('v65 metal rate ledger enabled.');
          }
          if (from < 66 && await _tableExists('customer_account_ledger')) {
            await customStatement(
              'ALTER TABLE "customer_account_ledger" RENAME TO "customer_refund_payables"',
            );
            for (final oldIndex in [
              'idx_customer_account_customer',
              'idx_customer_account_reference',
              'idx_customer_account_date',
            ]) {
              await customStatement('DROP INDEX IF EXISTS "$oldIndex"');
            }
          }
          if (from < 66 && await _tableExists('customer_refund_payables')) {
            await customStatement('''
              UPDATE "customer_refund_payables"
              SET "source_type" = 'POS_REFUND_PAYABLE'
              WHERE "source_type" = 'POS_CHANGE_CREDIT'
            ''');
            await customStatement('''
              UPDATE "customer_refund_payables"
              SET "payment_mode" = 'REFUND_PAYABLE'
              WHERE "payment_mode" = 'CUSTOMER_CREDIT'
            ''');
            await customStatement('''
              UPDATE "customer_refund_payables"
              SET "source_reference" = REPLACE(
                "source_reference", '#ACCOUNT_CREDIT', '#REFUND_PAYABLE')
              WHERE "source_reference" LIKE '%#ACCOUNT_CREDIT%'
            ''');
          }
          for (final table in ['cash_transactions', 'bank_transactions']) {
            if (from >= 66 || !await _tableExists(table)) continue;
            await customStatement('''
              UPDATE "$table"
              SET "reference_type" = 'CUSTOMER_REFUND_PAYABLE',
                  "reference_id" = REPLACE(
                    "reference_id", '#ACCOUNT_CREDIT', '#REFUND_PAYABLE')
              WHERE "reference_type" = 'CUSTOMER_ACCOUNT'
            ''');
          }
          if (from < 66 && await _tableExists('return_vouchers')) {
            final columns = await _tableColumns('return_vouchers');
            if (columns.contains('customer_credit_amount')) {
              await customStatement(
                'ALTER TABLE "return_vouchers" RENAME COLUMN "customer_credit_amount" TO "refund_payable_amount"',
              );
            }
            await customStatement('''
              UPDATE "return_vouchers"
              SET "settlement_mode" = 'REFUND_PAYABLE'
              WHERE "settlement_mode" = 'CUSTOMER_CREDIT'
            ''');
          }
          if (from < 66 && await _tableExists('customers')) {
            final columns = await _tableColumns('customers');
            if (columns.contains('credit_limit')) {
              await customStatement(
                'ALTER TABLE "customers" DROP COLUMN "credit_limit"',
              );
            }
            AppLogger.info('v66 retired customer credit limit removed.');
          }
          if (from < 67 && await _tableExists('customers')) {
            final columns = await _tableColumns('customers');
            if (columns.contains('opening_balance')) {
              await customStatement(
                'ALTER TABLE "customers" DROP COLUMN "opening_balance"',
              );
            }
            await customStatement('''
              UPDATE "customers"
              SET "membership_id" = 'LTMP-MIGRATED-' || "id"
              WHERE "membership_id" IS NULL
                OR TRIM("membership_id") = ''
                OR "id" NOT IN (
                  SELECT MIN("id") FROM "customers"
                  WHERE "membership_id" IS NOT NULL
                  GROUP BY "membership_id"
                )
            ''');
            await customStatement(
              'CREATE UNIQUE INDEX IF NOT EXISTS "idx_customers_membership_id" ON "customers" ("membership_id") WHERE "membership_id" IS NOT NULL',
            );
          }
          if (from < 68) await ensureSalesMetalSettlementSchema();
          if (from < 69) {
            await _archiveLegacyTable('delivery_items');
            await _archiveLegacyTable('delivery_orders');
          }
          if (from < 70) await _ensureFinanceDayClosureSchema();
          if (from < 71) await _ensureDayBookPuritySnapshotSchema();
          if (from < 72) await _ensurePurchaseVoucherSchema();
          if (from < 73) {
            await _ensurePurchaseVoucherSchema();
            await _ensureStockItemUnitSchema();
            await migratePurchaseOriginsAndCustomerIntake(this);
          }
          if (from < 74) await _ensureDayBookBalanceVerificationSchema();
          if (from < 75) {
            await _ensureFinanceDayClosureSchema();
            await _ensureDayBookBillIssueSnapshotSchema();
            await _ensureDayBookClosedSourceGuards();
          }
          if (from < 76) await _rebuildDayBookHistoricalGuards();
          if (from < 77) await _ensureDayBookMetalVerificationSchema();
          if (from < 78 && await _tableExists('bank_transactions')) {
            // ignore: experimental_member_use
            await m.alterTable(TableMigration(bankTransactions));
            await customStatement(
                'DROP TRIGGER IF EXISTS bank_day_closed_update');
            await customStatement(financeDayClosureSchemaSql[5]);
          }
          if (from < 79 &&
              await _tableExists('bill_items') &&
              !((await _tableColumns('bill_items'))
                  .contains('quantity_unit_display_name'))) {
            await m.addColumn(
              billItems,
              billItems.quantityUnitDisplayName,
            );
          }
          if (from < 80) await _ensureStockFundingSchema();
          if (from < 81) await _dropLegacyBookingTemplateColumn();
          if (from < 82) {
            if (!await _tableExists('tax_gst_configs')) {
              await m.createTable(taxGstConfigs);
            }
            await _addColumnIfMissing(
              tableName: 'tax_gst_configs',
              columnName: 'registration_state_name',
              declaration: 'TEXT',
            );
            await _addColumnIfMissing(
              tableName: 'tax_gst_configs',
              columnName: 'registration_address',
              declaration: 'TEXT',
            );
          }
          await _ensureReturnReversalSchemaInternal();
          if (from < 71) await _ensureDayBookClosedSourceGuards();
          if (from < 83) {
            await transaction(() async {
              for (final name in [
                'karigar_receipts',
                'karigar_issues',
                'karigar_masters'
              ]) {
                await _archiveLegacyTable(name);
              }
              await _upgradeGirviCustomerResponseWorkflow();
              await _installLedgerGuards();
            });
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement(
            'PRAGMA busy_timeout = ${DbConfig.busyTimeout.inMilliseconds}',
          );
          if (EnvConfig.enableVerboseLogs) {
            AppLogger.debug('Database opened at schema v${details.versionNow}');
          }

          await _ensureGirviPaymentReceiptIndex();
          await ensureGirviNoticeActionSchema();
          await ensureGirviCustomerResponseSchema();
          await ensureGirviNoticeDocumentSchema();
          await _ensureGirviCollateralRecoverySchema();
          await ensureGirviInterestPeriodSnapshotSchema();
          await _ensureCustomerRefundPayablesSchema();
          await ensureSalesCustomerMetalSettlementSchema();
          await ensureSalesMetalSettlementSchema();
          await _ensurePurchaseItemHuidSchema();
          await _ensureStockInventorySchemaInternal();
          await _ensureReturnReversalSchemaInternal();
          await _ensureStockFundingSchema();
          await ensureSalesGstPricingSchema();

          await customStatement('''
            CREATE TABLE IF NOT EXISTS "bank_accounts" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "account_name" TEXT NOT NULL,
              "bank_name" TEXT NOT NULL,
              "account_number" TEXT NOT NULL,
              "ifsc_code" TEXT NOT NULL,
              "branch" TEXT,
              "account_type" TEXT NOT NULL DEFAULT 'SAVINGS',
              "opening_balance" REAL NOT NULL DEFAULT 0.0,
              "is_primary" INTEGER NOT NULL DEFAULT 0,
              "is_active" INTEGER NOT NULL DEFAULT 1,
              "created_at" INTEGER NOT NULL,
              "updated_at" INTEGER NOT NULL
            )
          ''');
          await customStatement('''
            CREATE TABLE IF NOT EXISTS "bank_transactions" (
              "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              "account_id" INTEGER,
              "type" TEXT NOT NULL,
              "amount" REAL NOT NULL,
              "description" TEXT,
              "reference_no" TEXT,
              "txn_date" INTEGER NOT NULL,
              "is_voided" INTEGER NOT NULL DEFAULT 0,
              "created_at" INTEGER NOT NULL,
              FOREIGN KEY ("account_id") REFERENCES "bank_accounts" ("id")
            )
          ''');
          await _ensurePurchaseVoucherSchema();
          await _ensurePurchaseItemHuidSchema();
          await _ensureBillingSetupSchemaOnce();
          await _migrateLegacySalesBillingPrintPreferences();
          await _ensureDirectoryIndexes();

          if (EnvConfig.enableVerboseLogs) {
            AppLogger.debug('Database bootstrap safety net complete.');
          }
        },
      );

  Future<void> ensureGirviNoticeActionSchema() async {
    await customStatement(_createGirviNoticeActionsTableSql);
    for (final statement in _girviNoticeActionColumnSafetySql) {
      try {
        await customStatement(statement);
      } catch (error, stackTrace) {
        _handleMigrationError(error, stackTrace);
      }
    }
    for (final statement in _girviNoticeActionIndexSql) {
      await customStatement(statement);
    }
    await customStatement(
      'DROP TRIGGER IF EXISTS "trg_girvi_notice_one_approved_stage"',
    );
    await customStatement('DROP INDEX IF EXISTS "idx_girvi_one_formal_notice"');
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS "idx_girvi_one_formal_notice"
      ON "girvi_notice_actions" ("girvi_id")
      WHERE "action_type" = 'NOTICE_PREPARED' AND "notice_action_id" IS NULL
    ''');
  }

  /// Creates the append-only customer-response evidence store on both new and
  /// legacy databases. It stays independent from the notice action table so
  /// a customer promise can never overwrite the approved notice itself.
  Future<void> ensureGirviCustomerResponseSchema() {
    return _girviCustomerResponseSchemaFuture ??=
        _ensureGirviCustomerResponseSchemaInternal();
  }

  /// Adds language-specific, immutable notice snapshots without changing the
  /// existing notice-stage audit rows used by legacy accounts.
  Future<void> ensureGirviNoticeDocumentSchema() {
    return _girviNoticeDocumentSchemaFuture ??=
        _ensureGirviNoticeDocumentSchemaInternal();
  }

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

  /// Stores finalized financial-period values for document and recovery
  /// workflows. These values are intentionally separate from current loan
  /// settings so later rate changes cannot rewrite historical notices.
  Future<void> ensureGirviInterestPeriodSnapshotSchema() async {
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

  Future<void> _ensureCustomerRefundPayablesSchema() async {
    await customStatement(_createCustomerRefundPayablesTableSql);
    for (final statement in _customerRefundPayablesIndexSql) {
      await customStatement(statement);
    }
  }

  Future<void> ensureSalesCustomerMetalSettlementSchema() async {
    if (!await _tableExists('bill_old_gold_items')) return;
    await _addColumnIfMissing(
      tableName: 'bill_old_gold_items',
      columnName: 'settlement_type',
      declaration: "TEXT NOT NULL DEFAULT 'EXCHANGE_ADJUSTMENT'",
    );
  }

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

  Future<void> _ensureGirviPaymentReceiptIndex() async {
    try {
      await customStatement('''
        UPDATE "girvi_payments"
        SET "receipt_no" = "receipt_no" || '-DUP-' || "id"
        WHERE "receipt_no" IS NOT NULL
          AND "id" NOT IN (
            SELECT MIN("id")
            FROM "girvi_payments"
            WHERE "receipt_no" IS NOT NULL
            GROUP BY "receipt_no"
          )
      ''');
      await customStatement('''
        CREATE UNIQUE INDEX IF NOT EXISTS "idx_girvi_pay_receipt_no_unique"
        ON "girvi_payments" ("receipt_no")
        WHERE "receipt_no" IS NOT NULL
      ''');
    } catch (error) {
      AppLogger.warning(
        'Girvi payment receipt uniqueness safeguard skipped: $error',
      );
    }
  }

  Future<void> _backfillGirviStructuredDetails() async {
    await customStatement('''
      INSERT INTO "girvi_loan_items" (
        "girvi_id",
        "serial_no",
        "item_name",
        "metal_type",
        "purity",
        "purity_factor",
        "pieces",
        "huid_number",
        "gross_weight",
        "less_weight",
        "net_weight",
        "is_legacy"
      )
      SELECT
        loan."id",
        1,
        loan."item_description",
        loan."metal_type",
        loan."metal_purity",
        CASE loan."metal_purity"
          WHEN '24K' THEN 0.999
          WHEN '22K' THEN 0.916
          WHEN '18K' THEN 0.750
          WHEN '14K' THEN 0.585
          WHEN '999' THEN 0.999
          WHEN '925' THEN 0.925
          WHEN '800' THEN 0.800
          ELSE 0.0
        END,
        loan."item_count",
        loan."huid_number",
        loan."gross_weight",
        loan."stone_weight",
        loan."net_weight",
        1
      FROM "girvi_loans" AS loan
      WHERE NOT EXISTS (
        SELECT 1
        FROM "girvi_loan_items" AS item
        WHERE item."girvi_id" = loan."id"
      )
    ''');

    await customStatement('''
      INSERT INTO "girvi_item_photos" (
        "item_id",
        "file_path",
        "sort_order",
        "is_legacy"
      )
      SELECT
        item."id",
        loan."item_photo_path",
        1,
        1
      FROM "girvi_loans" AS loan
      INNER JOIN "girvi_loan_items" AS item
        ON item."girvi_id" = loan."id" AND item."serial_no" = 1
      WHERE loan."item_photo_path" IS NOT NULL
        AND TRIM(loan."item_photo_path") <> ''
        AND NOT EXISTS (
          SELECT 1
          FROM "girvi_item_photos" AS photo
          WHERE photo."item_id" = item."id"
        )
    ''');

    await customStatement('''
      INSERT INTO "girvi_disbursements" (
        "girvi_id",
        "sequence_no",
        "mode",
        "display_label",
        "amount",
        "details",
        "is_legacy"
      )
      SELECT
        loan."id",
        1,
        'LEGACY',
        loan."disbursement_mode",
        loan."loan_amount",
        loan."disbursement_mode",
        1
      FROM "girvi_loans" AS loan
      WHERE NOT EXISTS (
        SELECT 1
        FROM "girvi_disbursements" AS entry
        WHERE entry."girvi_id" = loan."id"
      )
    ''');
  }

  Future<void>? _billingSetupSchemaFuture;
  bool _billingSetupSchemaReady = false;

  Future<void> _dropLegacyBookingTemplateColumn() async {
    final columns = await customSelect(
      'PRAGMA table_info("booking_advance_billing_settings")',
    ).get();
    if (columns
        .any((column) => column.read<String>('name') == 'selected_template')) {
      await customStatement(
        'ALTER TABLE "booking_advance_billing_settings" '
        'DROP COLUMN "selected_template"',
      );
    }
  }

  Future<void> ensureBillingSetupSchema() async {
    await (_billingSetupSchemaFuture ??=
        _ensureBillingSetupSchemaAfterOpen().catchError(
      (Object error, StackTrace stackTrace) {
        _billingSetupSchemaFuture = null;
        Error.throwWithStackTrace(error, stackTrace);
      },
    ));
    await _migrateLegacySalesBillingPrintPreferences();
  }

  Future<void> _ensureBillingSetupSchemaAfterOpen() async {
    await customSelect('SELECT 1').getSingle();
    if (!_billingSetupSchemaReady) {
      await _ensureBillingSetupSchemaOnce();
    }
  }

  Future<void> _ensureBillingSetupSchemaOnce() async {
    Future<void> runIfNeeded(String statement) async {
      try {
        await customStatement(statement);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
    }

    for (final statement in _billingSetupSchemaSafetySql) {
      await runIfNeeded(statement);
    }
    _billingSetupSchemaReady = true;
  }

  Future<void> _migrateLegacySalesBillingPrintPreferences() async {
    const marker = '|print:';
    try {
      final rows = await customSelect(
        '''
        SELECT "id", "selected_template"
        FROM "sales_billing_settings"
        WHERE "selected_template" LIKE ?
        ''',
        variables: [Variable.withString('%$marker%')],
      ).get();

      for (final row in rows) {
        final id = row.read<int>('id');
        final storedTemplate = row.read<String>('selected_template');
        final markerIndex = storedTemplate.indexOf(marker);
        if (markerIndex == -1) continue;

        final baseTemplate = storedTemplate.substring(0, markerIndex).trim();
        final payload = storedTemplate.substring(markerIndex + marker.length);
        final flags = _parseLegacySalesPrintFlags(payload);

        await customStatement(
          '''
          UPDATE "sales_billing_settings"
          SET
            "selected_template" = ?,
            "print_terms_and_conditions" = ?,
            "print_return_policy" = ?,
            "print_buyback_policy" = ?,
            "print_footer_message" = ?
          WHERE "id" = ?
          ''',
          [
            baseTemplate.isEmpty ? 'default' : baseTemplate,
            flags['terms'] == true ? 1 : 0,
            flags['return'] == true ? 1 : 0,
            flags['buyback'] == true ? 1 : 0,
            flags['footer'] == false ? 0 : 1,
            id,
          ],
        );
      }
    } catch (error, stackTrace) {
      AppLogger.warning(
        'Legacy sales billing print preference migration skipped: $error',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Map<String, bool> _parseLegacySalesPrintFlags(String payload) {
    final values = <String, bool>{
      'terms': true,
      'return': true,
      'buyback': true,
      'footer': true,
    };

    for (final part in payload.split(',')) {
      final pieces = part.split('=');
      if (pieces.length != 2) continue;
      final key = pieces.first.trim();
      if (!values.containsKey(key)) continue;
      values[key] = pieces.last.trim() == '1';
    }

    return values;
  }

  Future<void> _repairBillingSetupTables(Migrator m) async {
    Future<void> runIfNeeded(Future<void> Function() action) async {
      try {
        await action();
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
    }

    await runIfNeeded(() => m.createTable(salesBillingSettings));
    await runIfNeeded(() => m.createTable(purchaseBillingSettings));
    await runIfNeeded(() => m.createTable(girviBillingSettings));
    await runIfNeeded(() => m.createTable(shopPrintInformationSettings));
    await runIfNeeded(() => m.createTable(bookingAdvanceBillingSettings));

    await runIfNeeded(
        () => customStatement('DROP TABLE IF EXISTS "billing_settings"'));

    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showPieces));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showGrossWeight));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showLessWeight));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showNetWeight));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showPurity));
    await runIfNeeded(
        () => m.addColumn(salesBillingSettings, salesBillingSettings.showRate));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showMakingCharges));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showMakingChargeType));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showStoneDetails));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showStoneValue));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showTotalValue));
    await runIfNeeded(
        () => m.addColumn(salesBillingSettings, salesBillingSettings.showHuid));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showWastage));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showOldGoldLine));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showDiamondClarity));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showCertificationNo));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showDiamondCarats));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showDiamondPieces));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.showMetalWeight));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showFineWeight));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showGstBreakup));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.showHsnCode));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.returnWindowDays));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.returnMode));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.handlingChargePercent));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.buybackRatePercent));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.buybackPurityDeductPercent));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.termsAndConditions));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.returnPolicyText));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.buybackPolicyText));
    await runIfNeeded(() =>
        m.addColumn(salesBillingSettings, salesBillingSettings.footerMessage));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.selectedTemplate));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.printTermsAndConditions));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.printReturnPolicy));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.printBuybackPolicy));
    await runIfNeeded(() => m.addColumn(
        salesBillingSettings, salesBillingSettings.printFooterMessage));

    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showGrossWeight));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showLessWeight));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showNetWeight));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showPurity));
    await runIfNeeded(() =>
        m.addColumn(purchaseBillingSettings, purchaseBillingSettings.showRate));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showFineWeight));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showTotalValue));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showStoneDetails));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showStoneValue));
    await runIfNeeded(() =>
        m.addColumn(purchaseBillingSettings, purchaseBillingSettings.showHuid));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showSupplierDetails));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showPanNumber));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showDiamondCarats));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showDiamondClarity));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showCertificationNo));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showGstBreakup));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.showHsnCode));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.returnWindowDays));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.returnMode));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.purityDeductPercent));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.lateReclaimPenaltyAmount));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.highValueReclaimThreshold));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.highValueReclaimPenaltyPercent));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.termsAndConditions));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.sellerDeclarationText));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.returnPolicyText));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.buybackPolicyText));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.footerMessage));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.selectedTemplate));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.printTermsAndConditions));
    await runIfNeeded(() => m.addColumn(purchaseBillingSettings,
        purchaseBillingSettings.printSellerDeclaration));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.printReturnPolicy));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.printBuybackPolicy));
    await runIfNeeded(() => m.addColumn(
        purchaseBillingSettings, purchaseBillingSettings.printFooterMessage));

    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.girviPrefix));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.startingNumber));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.defaultInterestRate));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.interestType));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.gracePeriodDays));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.defaultDuration));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.reminderDays));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.noticeDays));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.termsAndConditions));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.termsAndConditionsHindi));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.customerDeclaration));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.customerDeclarationHindi));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.footerMessage));
    await runIfNeeded(() =>
        m.addColumn(girviBillingSettings, girviBillingSettings.autoPrint));
    await runIfNeeded(() => m.addColumn(
        girviBillingSettings, girviBillingSettings.selectedTemplate));

    await runIfNeeded(() => customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS "idx_sales_billing_metal" ON "sales_billing_settings" ("metal")'));
    await runIfNeeded(() => customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS "idx_purchase_billing_metal" ON "purchase_billing_settings" ("metal")'));
  }

  Future<void> _backfillAdvanceBillSources() async {
    try {
      await customStatement('''
        UPDATE bills
        SET
          source_advance_order_id = (
            SELECT sales_orders.id
            FROM sales_orders
            WHERE sales_orders.customer_id = bills.customer_id
              AND sales_orders.notes = 'Converted to sales invoice ' || bills.bill_no
            LIMIT 1
          ),
          source_advance_order_no = (
            SELECT sales_orders.order_no
            FROM sales_orders
            WHERE sales_orders.customer_id = bills.customer_id
              AND sales_orders.notes = 'Converted to sales invoice ' || bills.bill_no
            LIMIT 1
          )
        WHERE source_advance_order_id IS NULL
          AND EXISTS (
            SELECT 1
            FROM sales_orders
            WHERE sales_orders.customer_id = bills.customer_id
              AND sales_orders.notes = 'Converted to sales invoice ' || bills.bill_no
          )
      ''');
    } catch (error) {
      AppLogger.warning('Advance bill source backfill skipped: $error');
    }
  }
}

const List<String> _billingSetupSchemaSafetySql = [
  '''
  CREATE TABLE IF NOT EXISTS "shop_print_information_settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "created_at" INTEGER NOT NULL DEFAULT 0,
    "updated_at" INTEGER,
    "tenant_id" TEXT NOT NULL,
    "enabled_field_ids_json" TEXT NOT NULL DEFAULT '[]'
  )
  ''',
  '''
  CREATE UNIQUE INDEX IF NOT EXISTS "idx_shop_print_information_tenant"
  ON "shop_print_information_settings" ("tenant_id")
  ''',
  '''
  CREATE TABLE IF NOT EXISTS "sales_billing_settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "created_at" INTEGER NOT NULL DEFAULT 0,
    "updated_at" INTEGER,
    "metal" TEXT NOT NULL,
    "show_pieces" INTEGER NOT NULL DEFAULT 1,
    "show_gross_weight" INTEGER NOT NULL DEFAULT 1,
    "show_less_weight" INTEGER NOT NULL DEFAULT 1,
    "show_net_weight" INTEGER NOT NULL DEFAULT 1,
    "show_purity" INTEGER NOT NULL DEFAULT 1,
    "show_rate" INTEGER NOT NULL DEFAULT 1,
    "show_making_charges" INTEGER NOT NULL DEFAULT 1,
    "show_making_charge_type" INTEGER NOT NULL DEFAULT 1,
    "show_stone_details" INTEGER NOT NULL DEFAULT 0,
    "show_stone_value" INTEGER NOT NULL DEFAULT 0,
    "show_total_value" INTEGER NOT NULL DEFAULT 1,
    "show_huid" INTEGER NOT NULL DEFAULT 0,
    "show_wastage" INTEGER NOT NULL DEFAULT 0,
    "show_old_gold_line" INTEGER NOT NULL DEFAULT 1,
    "show_diamond_clarity" INTEGER NOT NULL DEFAULT 1,
    "show_certification_no" INTEGER NOT NULL DEFAULT 0,
    "show_diamond_carats" INTEGER NOT NULL DEFAULT 1,
    "show_diamond_pieces" INTEGER NOT NULL DEFAULT 1,
    "show_metal_weight" INTEGER NOT NULL DEFAULT 1,
    "show_fine_weight" INTEGER NOT NULL DEFAULT 0,
    "show_gst_breakup" INTEGER NOT NULL DEFAULT 0,
    "show_hsn_code" INTEGER NOT NULL DEFAULT 0,
    "return_window_days" INTEGER NOT NULL DEFAULT 7,
    "return_mode" TEXT NOT NULL DEFAULT 'Exchange Only',
    "handling_charge_percent" REAL NOT NULL DEFAULT 0.0,
    "buyback_rate_percent" REAL NOT NULL DEFAULT 90.0,
    "buyback_purity_deduct_percent" REAL NOT NULL DEFAULT 2.0,
    "terms_and_conditions" TEXT NOT NULL DEFAULT '',
    "return_policy_text" TEXT NOT NULL DEFAULT '',
    "buyback_policy_text" TEXT NOT NULL DEFAULT '',
    "footer_message" TEXT NOT NULL DEFAULT '',
    "selected_template" TEXT NOT NULL DEFAULT 'default',
    "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1,
    "print_return_policy" INTEGER NOT NULL DEFAULT 1,
    "print_buyback_policy" INTEGER NOT NULL DEFAULT 1,
    "print_footer_message" INTEGER NOT NULL DEFAULT 1
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS "purchase_billing_settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "created_at" INTEGER NOT NULL DEFAULT 0,
    "updated_at" INTEGER,
    "metal" TEXT NOT NULL,
    "show_gross_weight" INTEGER NOT NULL DEFAULT 1,
    "show_less_weight" INTEGER NOT NULL DEFAULT 1,
    "show_net_weight" INTEGER NOT NULL DEFAULT 1,
    "show_purity" INTEGER NOT NULL DEFAULT 1,
    "show_rate" INTEGER NOT NULL DEFAULT 1,
    "show_fine_weight" INTEGER NOT NULL DEFAULT 1,
    "show_total_value" INTEGER NOT NULL DEFAULT 1,
    "show_stone_details" INTEGER NOT NULL DEFAULT 0,
    "show_stone_value" INTEGER NOT NULL DEFAULT 0,
    "show_huid" INTEGER NOT NULL DEFAULT 0,
    "show_supplier_details" INTEGER NOT NULL DEFAULT 1,
    "show_pan_number" INTEGER NOT NULL DEFAULT 1,
    "show_diamond_carats" INTEGER NOT NULL DEFAULT 1,
    "show_diamond_clarity" INTEGER NOT NULL DEFAULT 1,
    "show_certification_no" INTEGER NOT NULL DEFAULT 0,
    "show_gst_breakup" INTEGER NOT NULL DEFAULT 0,
    "show_hsn_code" INTEGER NOT NULL DEFAULT 0,
    "return_window_days" INTEGER NOT NULL DEFAULT 1,
    "return_mode" TEXT NOT NULL DEFAULT 'Cash Refund',
    "purity_deduct_percent" REAL NOT NULL DEFAULT 2.0,
    "late_reclaim_penalty_amount" REAL NOT NULL DEFAULT 2000.0,
    "high_value_reclaim_threshold" REAL NOT NULL DEFAULT 50000.0,
    "high_value_reclaim_penalty_percent" REAL NOT NULL DEFAULT 12.0,
    "terms_and_conditions" TEXT NOT NULL DEFAULT '',
    "seller_declaration_text" TEXT NOT NULL DEFAULT '',
    "return_policy_text" TEXT NOT NULL DEFAULT '',
    "buyback_policy_text" TEXT NOT NULL DEFAULT '',
    "footer_message" TEXT NOT NULL DEFAULT '',
    "selected_template" TEXT NOT NULL DEFAULT 'default',
    "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1,
    "print_seller_declaration" INTEGER NOT NULL DEFAULT 1,
    "print_return_policy" INTEGER NOT NULL DEFAULT 1,
    "print_buyback_policy" INTEGER NOT NULL DEFAULT 1,
    "print_footer_message" INTEGER NOT NULL DEFAULT 1
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS "girvi_billing_settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "created_at" INTEGER NOT NULL DEFAULT 0,
    "updated_at" INTEGER,
    "girvi_prefix" TEXT NOT NULL DEFAULT 'GRV-',
    "starting_number" INTEGER NOT NULL DEFAULT 1,
    "default_interest_rate" REAL NOT NULL DEFAULT 1.5,
    "interest_type" TEXT NOT NULL DEFAULT 'Simple',
    "grace_period_days" INTEGER NOT NULL DEFAULT 3,
    "default_duration" TEXT NOT NULL DEFAULT '6 Months',
    "reminder_days" INTEGER NOT NULL DEFAULT 15,
    "notice_days" INTEGER NOT NULL DEFAULT 7,
    "terms_and_conditions" TEXT NOT NULL DEFAULT '',
    "terms_and_conditions_hindi" TEXT NOT NULL DEFAULT 'ऋण राशि पर ब्याज प्रति माह लिया जाएगा।
नोटिस अवधि के बाद न छुड़ाए गए आभूषणों की नीलामी लागू कानून के अनुसार की जा सकती है।
ग्राहक समय पर भुगतान और ऋण छुड़ाने के लिए जिम्मेदार है।',
    "customer_declaration" TEXT NOT NULL DEFAULT 'I declare that the pledged articles belong to me, are free from dispute, and the information provided by me is true. I have verified the item details, loan amount and interest terms, and have received the stated disbursement.',
    "customer_declaration_hindi" TEXT NOT NULL DEFAULT 'मैं घोषणा करता/करती हूं कि गिरवी रखी गई वस्तुएं मेरी हैं, किसी विवाद से मुक्त हैं और मेरे द्वारा दी गई जानकारी सत्य है। मैंने वस्तुओं का विवरण, ऋण राशि और ब्याज की शर्तें जांच ली हैं तथा बताई गई भुगतान राशि प्राप्त कर ली है।',
    "footer_message" TEXT NOT NULL DEFAULT 'Please keep this Girvi receipt safely.',
    "auto_print" INTEGER NOT NULL DEFAULT 1,
    "selected_template" TEXT NOT NULL DEFAULT 'default'
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS "booking_advance_billing_settings" (
    "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    "created_at" INTEGER NOT NULL DEFAULT 0,
    "updated_at" INTEGER,
    "document_prefix" TEXT NOT NULL DEFAULT 'BK',
    "default_booking_type" TEXT NOT NULL DEFAULT 'OPEN',
    "default_delivery_days" INTEGER NOT NULL DEFAULT 15,
    "minimum_advance_percent" REAL NOT NULL DEFAULT 0.0,
    "minimum_advance_amount" REAL NOT NULL DEFAULT 0.0,
    "allow_zero_advance" INTEGER NOT NULL DEFAULT 1,
    "default_print_format" TEXT NOT NULL DEFAULT 'a4',
    "print_copies" INTEGER NOT NULL DEFAULT 1,
    "include_customer_address" INTEGER NOT NULL DEFAULT 1,
    "include_rate_column" INTEGER NOT NULL DEFAULT 1,
    "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1,
    "print_footer_message" INTEGER NOT NULL DEFAULT 1,
    "terms_and_conditions" TEXT NOT NULL DEFAULT '',
    "footer_message" TEXT NOT NULL DEFAULT ''
  )
  ''',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "created_at" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "updated_at" INTEGER',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "metal" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_pieces" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_gross_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_less_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_net_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_purity" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_rate" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_making_charges" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_making_charge_type" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_stone_details" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_stone_value" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_total_value" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_huid" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_wastage" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_old_gold_line" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_diamond_clarity" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_certification_no" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_diamond_carats" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_diamond_pieces" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_metal_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_fine_weight" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_gst_breakup" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "show_hsn_code" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "return_window_days" INTEGER NOT NULL DEFAULT 7',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "return_mode" TEXT NOT NULL DEFAULT "Exchange Only"',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "handling_charge_percent" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "buyback_rate_percent" REAL NOT NULL DEFAULT 90.0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "buyback_purity_deduct_percent" REAL NOT NULL DEFAULT 2.0',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "terms_and_conditions" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "return_policy_text" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "buyback_policy_text" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "footer_message" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "selected_template" TEXT NOT NULL DEFAULT "default"',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "print_return_policy" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "print_buyback_policy" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "sales_billing_settings" ADD COLUMN "print_footer_message" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "created_at" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "updated_at" INTEGER',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "metal" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_gross_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_less_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_net_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_purity" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_rate" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_fine_weight" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_total_value" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_stone_details" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_stone_value" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_huid" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_supplier_details" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_pan_number" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_diamond_carats" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_diamond_clarity" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_certification_no" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_gst_breakup" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "show_hsn_code" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "return_window_days" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "return_mode" TEXT NOT NULL DEFAULT "Cash Refund"',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "purity_deduct_percent" REAL NOT NULL DEFAULT 2.0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "late_reclaim_penalty_amount" REAL NOT NULL DEFAULT 2000.0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "high_value_reclaim_threshold" REAL NOT NULL DEFAULT 50000.0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "high_value_reclaim_penalty_percent" REAL NOT NULL DEFAULT 12.0',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "terms_and_conditions" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "seller_declaration_text" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "return_policy_text" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "buyback_policy_text" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "footer_message" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "selected_template" TEXT NOT NULL DEFAULT "default"',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "print_seller_declaration" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "print_return_policy" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "print_buyback_policy" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "purchase_billing_settings" ADD COLUMN "print_footer_message" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "created_at" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "updated_at" INTEGER',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "girvi_prefix" TEXT NOT NULL DEFAULT "GRV-"',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "starting_number" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "default_interest_rate" REAL NOT NULL DEFAULT 1.5',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "interest_type" TEXT NOT NULL DEFAULT "Simple"',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "grace_period_days" INTEGER NOT NULL DEFAULT 3',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "default_duration" TEXT NOT NULL DEFAULT "6 Months"',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "reminder_days" INTEGER NOT NULL DEFAULT 15',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "notice_days" INTEGER NOT NULL DEFAULT 7',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "terms_and_conditions" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "terms_and_conditions_hindi" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "customer_declaration" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "customer_declaration_hindi" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "footer_message" TEXT NOT NULL DEFAULT "Please keep this Girvi receipt safely."',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "auto_print" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "girvi_billing_settings" ADD COLUMN "selected_template" TEXT NOT NULL DEFAULT "default"',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "created_at" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "updated_at" INTEGER',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "document_prefix" TEXT NOT NULL DEFAULT "BK"',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "default_booking_type" TEXT NOT NULL DEFAULT "OPEN"',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "default_delivery_days" INTEGER NOT NULL DEFAULT 15',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "minimum_advance_percent" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "minimum_advance_amount" REAL NOT NULL DEFAULT 0.0',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "allow_zero_advance" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "default_print_format" TEXT NOT NULL DEFAULT "a4"',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "print_copies" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "include_customer_address" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "include_rate_column" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "print_terms_and_conditions" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "print_footer_message" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "terms_and_conditions" TEXT NOT NULL DEFAULT ""',
  'ALTER TABLE "booking_advance_billing_settings" ADD COLUMN "footer_message" TEXT NOT NULL DEFAULT ""',
  'CREATE UNIQUE INDEX IF NOT EXISTS "idx_sales_billing_metal" ON "sales_billing_settings" ("metal")',
  'CREATE UNIQUE INDEX IF NOT EXISTS "idx_purchase_billing_metal" ON "purchase_billing_settings" ("metal")',
];

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await AppStoragePaths.documentsDirectory();
    final file = File(p.join(dbFolder.path, DbConfig.dbName));
    final backup = await DatabaseMigrationBackup.createIfNeeded(
        file, DbConfig.schemaVersion);
    if (backup != null) {
      AppLogger.info('Pre-upgrade database backup: ${backup.path}');
    }
    return NativeDatabase(
      file,
      logStatements: EnvConfig.enableSqlLogging,
      setup: (db) {
        if (DbConfig.enableWal) {
          db.execute('PRAGMA journal_mode=WAL;');
        }
        db.execute(
            'PRAGMA busy_timeout = ${DbConfig.busyTimeout.inMilliseconds};');
      },
    );
  });
}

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
