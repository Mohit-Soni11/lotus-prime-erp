part of '../app_database.dart';

extension _Versions62To83 on AppDatabase {
  Future<void> _upgrade62To83(Migrator m, int from) async {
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
      await customStatement('DROP TRIGGER IF EXISTS bank_day_closed_update');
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
  }
}
