part of '../app_database.dart';

extension _Versions19To37 on AppDatabase {
  Future<void> _upgrade19To37(Migrator m, int from) async {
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
      AppLogger.info('v20 girvi invoice item metadata migration applied.');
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
      AppLogger.info('v22 bilingual Girvi terms and declaration applied.');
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
      AppLogger.info('v23 Shop Profile identity paths and shapes applied.');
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
        AppLogger.info('v24 advance order to sales bill source links applied.');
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
  }
}
