part of '../app_database.dart';

extension _Versions38To61 on AppDatabase {
  Future<void> _upgrade38To61(Migrator m, int from) async {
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
      AppLogger.info('v55 Girvi collateral recovery disposition applied.');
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
      AppLogger.info('v57 Girvi customer response evidence schema applied.');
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
      AppLogger.info('v61 approved Girvi notice branding snapshot applied.');
    }
  }
}
