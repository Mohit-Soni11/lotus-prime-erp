import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_controller.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_models.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/screens/customer_metal_purchase_metal_detail_screen.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/exports/customer_metal_purchase_report_print_service.dart';
import 'package:pdf/pdf.dart';

void main() {
  for (final split in [false, true]) {
    final batchSizes = split ? [2, 3] : [5];
    testWidgets(
        'New Sales mixed bill keeps silver ready for gold batches $batchSizes',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final repo = DriftCustomerMetalPurchaseLedgerRepository(db);
      final bill = await db.into(db.bills).insert(BillsCompanion.insert(
          billNo: 'BILL-005',
          customerName: const Value('Test seller'),
          billDate: Value(DateTime.now())));
      for (var i = 0; i < 8; i++) {
        await db.into(db.billTradeInItems).insert(
            BillTradeInItemsCompanion.insert(
                billId: bill,
                settlementType: const Value('PURCHASE_FROM_CUSTOMER'),
                metalType: Value(i < 5 ? 'GOLD' : 'SILVER'),
                itemDescription: Value('Ring $i'),
                grossWeight: const Value(10),
                netWeight: const Value(10),
                purity: const Value(90),
                fineWeight: const Value(9),
                rate: const Value(100),
                lineAmount: const Value(900)));
      }
      const gold = CustomerMetalPurchaseMetal.gold;
      const silver = CustomerMetalPurchaseMetal.silver;
      final controller =
          CustomerMetalPurchaseLedgerController(repository: repo);
      addTearDown(controller.dispose);
      Future<void> open(CustomerMetalPurchaseMetal metal) async {
        await tester.pumpWidget(MaterialApp(
            home: CustomerMetalPurchaseMetalDetailScreen(
                metal: metal, controller: controller)));
        await tester.pumpAndSettle();
      }

      Future<void> press(String text) async {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await open(gold);
      expect(controller.dashboardSummary.voucherCount, 1);
      expect(find.byType(Checkbox), findsNWidgets(5));
      if (split) {
        for (final index in [1, 3]) {
          final box = find.byType(Checkbox).at(index);
          await tester.ensureVisible(box);
          await tester.pumpAndSettle();
          await tester.tap(box);
          await tester.pumpAndSettle();
        }
      } else {
        await press('Select All (5)');
      }
      await press('Checkout to Melting (${batchSizes.first})');
      await press('Confirm Checkout');
      expect(find.text('Receive Metal'), findsOneWidget);
      expect(find.text('Documents'), findsNothing);
      final sent = (await repo.meltingBatches()).single;
      expect(sent.references, 'BILL-005');
      expect(sent.itemCount, batchSizes.first);
      if (split) {
        expect(controller.entriesForMetal(gold), hasLength(3));
        expect(find.byType(Checkbox), findsNWidgets(3));
        await press('Select All (3)');
        await press('Checkout to Melting (3)');
        await press('Confirm Checkout');
      }
      expect(controller.entriesForMetal(gold), isEmpty);
      expect((await repo.meltingBatches()).map((b) => b.itemCount),
          unorderedEquals(batchSizes));
      expect(sent.metal, 'GOLD');
      await open(silver);
      expect(find.text('Receive Metal'), findsNothing);
      expect(controller.entriesForMetal(silver), hasLength(3));
      await press('Select All (3)');
      await press('Checkout to Melting (3)');
      await press('Cancel');
      expect(await repo.meltingBatches(), hasLength(batchSizes.length));
      await open(gold);
      expect(find.text('Receive Metal'), findsNWidgets(batchSizes.length));
      expect(find.text('Checkout to Melting (3)'), findsNothing);
      await open(silver);
      expect(find.text('Select All (3)'), findsOneWidget);
      expect(
          (await repo.fetchLedger())
              .where((e) => e.isAvailable)
              .map((e) => e.metalType),
          ['SILVER', 'SILVER', 'SILVER']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
      await tester.pumpAndSettle();
    });
  }

  for (final metal in [
    CustomerMetalPurchaseMetal.gold,
    CustomerMetalPurchaseMetal.silver
  ]) {
    testWidgets(
        '$metal direct checkout without a challan, receive, verify, post a raw lot and export the checkout report',
        (tester) async {
      tester.view.physicalSize = metal == CustomerMetalPurchaseMetal.gold
          ? const Size(1440, 900)
          : const Size(1024, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      final repo = DriftCustomerMetalPurchaseLedgerRepository(db);
      final bill = await db.into(db.bills).insert(BillsCompanion.insert(
          billNo: 'TEST-101',
          customerName: const Value('Test seller'),
          billDate: Value(DateTime.now())));
      await db.into(db.billTradeInItems).insert(
          BillTradeInItemsCompanion.insert(
              billId: bill,
              metalType: Value(metal.storageValue),
              itemDescription: const Value('Old rings'),
              grossWeight: const Value(10),
              netWeight: const Value(10),
              purity: const Value(91.6),
              fineWeight: const Value(9.16),
              rate: const Value(10000),
              lineAmount: const Value(91600)));
      final controller =
          CustomerMetalPurchaseLedgerController(repository: repo);
      addTearDown(controller.dispose);
      await tester.pumpWidget(MaterialApp(
          theme: metal == CustomerMetalPurchaseMetal.silver
              ? ThemeData.dark()
              : ThemeData.light(),
          home: CustomerMetalPurchaseMetalDetailScreen(
              metal: metal, controller: controller)));
      await tester.pumpAndSettle();
      Future<void> press(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await press(find.text('Select All (1)'));
      await press(find.text('Checkout to Melting (1)'));
      await press(find.text('Cancel'));
      expect(await repo.meltingBatches(), isEmpty);
      await press(find.text('Checkout to Melting (1)'));
      final dispatchStart = DateTime.now().millisecondsSinceEpoch;
      await press(find.text('Confirm Checkout'));
      expect(find.text('Documents'), findsNothing);
      expect(find.text('Preview PDF'), findsNothing);
      final sent = (await repo.meltingBatches()).single;
      expect(
          sent.dispatched.millisecondsSinceEpoch,
          inInclusiveRange(
              dispatchStart, DateTime.now().millisecondsSinceEpoch));
      expect(sent.metal, metal.storageValue);
      expect(sent.hasArchivedDocuments, isFalse);
      expect(await repo.documents(sent.number), isEmpty);
      await press(find.text('Receive Metal'));
      expect(Theme.of(tester.element(find.byType(AlertDialog))).brightness,
          Brightness.light);
      await press(find.text('Cancel'));
      expect((await repo.meltingBatches()).single.receivedMg, isNull);
      await press(find.text('Receive Metal'));
      await tester.enterText(find.byType(TextField).at(0), '9.310');
      await tester.enterText(find.byType(TextField).at(1), '98');
      await tester.pumpAndSettle();
      expect(find.textContaining('Fine loss 0.036 g'), findsOneWidget);
      await press(find.byType(CheckboxListTile));
      await press(find.text('Save Receipt'));
      final first = (await repo.meltingBatches()).single;
      await press(find.text('Verify & Post'));
      await press(find.text('Correct Receipt'));
      await tester.enterText(find.byType(TextField).at(0), '9.300');
      await tester.enterText(find.byType(TextField).at(1), '98');
      await tester.enterText(find.byType(TextField).at(2), 'Scale rechecked');
      await tester.pumpAndSettle();
      await press(find.byType(CheckboxListTile));
      await press(find.text('Save Correction'));
      await expectLater(
          repo.verifyAndPost(first, note: 'Stale'), throwsStateError);
      final original = await db
          .customSelect(
              'SELECT received_mg FROM customer_metal_receipt_revisions')
          .getSingle();
      expect(original.read<int>('received_mg'), 9310);
      await press(find.text('Verify & Post'));
      await press(find.byType(CheckboxListTile));
      await press(find.text('Post Stock & Close'));
      await press(find.textContaining('Raw Metal Stock'));
      expect(find.textContaining('RAW-MT-'), findsOneWidget);
      expect(find.textContaining('Fine loss 0.046 g'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final batches = await repo.meltingBatches();
      expect(batches.single.recoveredFineMg, 9114);
      final bytes =
          await CustomerMetalPurchaseReportPrintService.buildReportBytes(
              pageFormat: PdfPageFormat.a4.landscape,
              periodLabel: 'Checkout Report - Test',
              dashboard: controller.dashboardSummary,
              metalSummaries: controller.metalSummaries,
              entries: await repo.fetchLedger(),
              ledgerDateLabel: 'Checkout Date',
              batches: batches);
      expect(bytes.length, greaterThan(500));
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
      await tester.pumpAndSettle();
    });
  }
}
