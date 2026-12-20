part of '../app_database.dart';

extension _BillingSetup on AppDatabase {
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
