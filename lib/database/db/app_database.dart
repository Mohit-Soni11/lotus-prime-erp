import 'dart:io';
import 'schema/invoice_series_sql.dart';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import '../../core/storage/app_storage_paths.dart';
import '../../features/company_sync/application/sync_runtime.dart';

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
part 'migrations/versions_2_to18.dart';
part 'migrations/versions_19_to37.dart';
part 'migrations/versions_38_to61.dart';
part 'migrations/versions_62_to83.dart';
part 'schema/day_book.dart';
part 'schema/schema_checks.dart';
part 'schema/sales_invoices.dart';
part 'schema/gst_workflow.dart';
part 'schema/stock_inventory.dart';
part 'schema/return_reversal.dart';
part 'schema/stock_reports_and_transfers.dart';
part 'schema/girvi_notices.dart';
part 'schema/purchase_vouchers.dart';
part 'schema/girvi_backfill.dart';
part 'schema/billing_setup.dart';
part 'schema/billing_statements.dart';
part 'schema/purchase_stock_statements.dart';
part 'schema/finance_statements.dart';
part 'schema/girvi_interest_periods.dart';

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

  Future<void> _ensureStockBaseSchema() async {
    final migrator = createMigrator();
    if (!await _tableExists('suppliers')) {
      await migrator.createTable(suppliers);
    }
    if (!await _tableExists('stock_items')) {
      await migrator.createTable(stockItems);
    }
  }

  @override
  int get schemaVersion => DbConfig.schemaVersion;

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

          await _upgrade2To18(m, from);
          await _upgrade19To37(m, from);
          await _upgrade38To61(m, from);
          await _upgrade62To83(m, from);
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

  /// Stores finalized financial-period values for document and recovery
  /// workflows. These values are intentionally separate from current loan
  /// settings so later rate changes cannot rewrite historical notices.
  Future<void> ensureGirviInterestPeriodSnapshotSchema() =>
      _prepareInterestPeriodSnapshots();
  Future<void> ensureSalesCustomerMetalSettlementSchema() async {
    if (!await _tableExists('bill_old_gold_items')) return;
    await _addColumnIfMissing(
      tableName: 'bill_old_gold_items',
      columnName: 'settlement_type',
      declaration: "TEXT NOT NULL DEFAULT 'EXCHANGE_ADJUSTMENT'",
    );
  }

  Future<void>? _billingSetupSchemaFuture;
  bool _billingSetupSchemaReady = false;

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
}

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
        if (Platform.isWindows) {
          SyncRuntime.instance.grant.attach(db);
        }
        if (DbConfig.enableWal) {
          db.execute('PRAGMA journal_mode=WAL;');
        }
        db.execute(
            'PRAGMA busy_timeout = ${DbConfig.busyTimeout.inMilliseconds};');
      },
    );
  });
}
