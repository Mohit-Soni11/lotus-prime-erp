// Standalone audit probes for 1.0.52. Known failures are documented in the accompanying report.
// All records are synthetic. No application database is opened.
import 'dart:io';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/sales/return_reversal/data/repositories/return_reversal_drift_repository.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_operation_type.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_process.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/application/metal_valuation_controller.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/data/metal_valuation_change_watcher.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/data/metal_valuation_grade_repository.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/data/metal_valuation_repository.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/presentation/widgets/metal_valuation_breakdown_panel.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/presentation/widgets/metal_valuation_summary_panel.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/presentation/widgets/metal_valuation_tables.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_models.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/direct_stock_intake_repository.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/theme/lotus_theme.dart';

void main() {
  test('ready grade shows actual purity for non-standard input', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final grade = MetalValuationGradeRepository(database: db);
    await _insertStockUnit(db,
        unitCode: 'CUSTOM-90',
        netWeight: 10,
        actualFineWeight: 9,
        purityPercent: 90,
        wastagePercent: 0,
        valuationFineWeight: 9,
        status: 'Available');
    final row = (await grade.fetchGradeSnapshot('Gold')).grades.single;
    debugPrint('custom purity=90 grade=${row.gradeLabel}');
    expect(row.gradeLabel, isNot(contains('91.6%')));
  });
  test('available and sold unit labels remain distinct', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = MetalValuationRepository(database: db);
    for (final mode in ['PIECES', 'PAIR']) {
      final id = await _insertStockUnit(db,
          unitCode: 'UNIT-$mode',
          quantityMode: mode,
          netWeight: 10,
          actualFineWeight: 9,
          purityPercent: 90,
          wastagePercent: 0,
          valuationFineWeight: 9,
          status: mode == 'PAIR' ? 'Sold' : 'Available');
      if (mode == 'PAIR') {
        final billId = await db
            .into(db.bills)
            .insert(BillsCompanion.insert(billNo: 'TEST-02'));
        await db.into(db.billItems).insert(BillItemsCompanion.insert(
            billId: billId,
            metalType: const drift.Value('Gold'),
            itemName: 'Earring',
            linkedStockUnitId: drift.Value(id),
            quantity: const drift.Value(2),
            itemTotal: const drift.Value(75000)));
      }
    }
    final snap = await repo.fetchSnapshot();
    debugPrint(
        'mixed sold label=${snap.breakdown.single.soldQuantityLabel} audit label=${snap.soldStock.single.unitLabel} available=${snap.breakdown.single.availableQuantityLabel}');
    expect(snap.breakdown.single.soldQuantityLabel,
        snap.soldStock.single.unitLabel);
  });
  test('live unit cost change refreshes the open desk', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = MetalValuationRepository(database: db);
    await _insertStockUnit(db,
        unitCode: 'LIVE-90',
        netWeight: 10,
        actualFineWeight: 9,
        purityPercent: 90,
        wastagePercent: 0,
        valuationFineWeight: 9,
        unitCost: 8000,
        status: 'Available');
    final ctrl = MetalValuationController(
        repository: repo,
        changeWatcher: MetalValuationChangeWatcher(database: db));
    addTearDown(ctrl.dispose);
    ctrl.startLiveRefresh();
    await ctrl.load();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await db.customStatement('UPDATE stock_item_units SET unit_cost=8888');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final price = ctrl.snapshot.summary.availableCost;
    await ctrl.refresh();
    debugPrint(
        'live unit-only change: live=$price refresh=${ctrl.snapshot.summary.availableCost}');
    expect(price, ctrl.snapshot.summary.availableCost);
  });
  test('full return restores stock and removes the sale from net valuation',
      () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = ReturnReversalDriftRepository(database);

    await database.ensureReturnReversalSchema();
    final customerId = await _insertCustomer(database);
    final stockItemId = await _insertSoldStockItem(database);
    final stockUnitId = await _insertSoldStockUnit(database, stockItemId);
    await _insertSalesInvoice(
      database,
      customerId: customerId,
      linkedStockItemId: stockItemId,
      linkedStockUnitId: stockUnitId,
    );
    final desk = MetalValuationRepository(database: database);
    final grades = MetalValuationGradeRepository(database: database);
    await database
        .customStatement("UPDATE stock_item_units SET unit_cost=8000");
    final original = await desk.fetchSnapshot();
    debugPrint(
        'before: sold=${original.summary.soldUnits} sale=${original.summary.saleValue} profit=${original.summary.profit} date=${original.soldStock.first.billDate}');
    final sourceDocument =
        await repository.findSourceDocumentByNumber('INV-RET-0001');

    final result = await repository.processReturn(
      ReturnReversalProcessRequest(
        operationType: ReturnReversalOperationType.salesReturn,
        sourceDocument: sourceDocument!,
        lines: const [
          ReturnReversalProcessLineInput(
            sourceLineNo: 1,
            receivedNetWeight: 10,
            huidMatched: true,
            unitMatched: true,
            includeMakingCharge: true,
            stockDisposition: ReturnReversalStockDisposition.addToStock,
          ),
        ],
      ),
    );

    expect(result.status, 'POSTED');
    expect(result.returnValue, 10500);
    expect(result.dueAdjustedAmount, 2000);
    expect(result.refundPayableAmount, 8500);

    final bill = await (database.select(database.bills)
          ..where((table) => table.billNo.equals('INV-RET-0001')))
        .getSingle();
    expect(bill.status, 'RETURNED');
    expect(bill.dueAmount, 0);
    expect(bill.paymentStatus, 'PAID');

    final unitRow = await database.customSelect(
      'SELECT status, sold_at FROM stock_item_units WHERE id = ?',
      variables: [drift.Variable.withInt(stockUnitId)],
    ).getSingle();
    expect(unitRow.read<String>('status'), 'Available');
    expect(unitRow.readNullable<int>('sold_at'), isNull);

    final now = await desk.fetchSnapshot();
    final grade = await grades.fetchGradeSnapshot('GOLD');
    debugPrint(
        'returned: stock=${now.summary.availableUnits} sold=${now.summary.soldUnits} sale=${now.summary.saleValue} profit=${now.summary.profit} gradeSold=${grade.soldUnits} cards=${now.breakdown.map((r) => r.metalType)}');
    expect(now.summary.saleValue, 0);
  });
  test('batch access matches grade movement', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final desk = MetalValuationRepository(database: db);
    final grades = MetalValuationGradeRepository(database: db);
    await _insertStockUnit(db,
        unitCode: 'RING-101',
        netWeight: 10,
        actualFineWeight: 9.16,
        purityPercent: 91.6,
        wastagePercent: 1,
        valuationFineWeight: 9.26,
        status: 'Available');
    for (final name in ['Gold', 'Silver', 'Platinum', 'Diamond', 'GOLD']) {
      await db
          .customStatement('UPDATE stock_item_units SET metal_type=?', [name]);
      final all = await desk.fetchSnapshot();
      final grade = await grades.fetchGradeSnapshot(name);
      final filtered = await desk.fetchSnapshot(
          filter: MetalValuationFilter.fromMetalType(name));
      debugPrint(
          'metal=$name all=${all.summary.availableUnits} grade=${grade.availableUnits} filtered=${filtered.summary.availableUnits} batchRows=${filtered.availableStock.length}');
    }
    await db.customStatement("UPDATE stock_item_units SET metal_type='Gold'");
    expect(
        (await desk.fetchSnapshot(filter: MetalValuationFilter.gold))
            .availableStock,
        isNotEmpty);
  });
  test('older batches remain accessible', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final desk = MetalValuationRepository(database: db);
    final grades = MetalValuationGradeRepository(database: db);
    await db.ensureStockInventorySchema();
    await db.transaction(() async {
      for (var i = 0; i < 130; i++) {
        final id = await _insertStockUnit(db,
            unitCode: 'RING-${10000 + i}',
            netWeight: 10,
            actualFineWeight: 9.16,
            purityPercent: 91.6,
            wastagePercent: 1,
            valuationFineWeight: 9.26,
            status: 'Available');
        await db.customStatement(
            "UPDATE stock_item_units SET metal_type='GOLD', batch_code=?,created_at=? WHERE id=?",
            ['B-$i', 1700000000000 + i, id]);
      }
    });
    final rows = await grades.fetchGradeBatchRows('GOLD');
    final data = await desk.fetchSnapshot(filter: MetalValuationFilter.gold);
    debugPrint(
        'summary=${data.summary.availableUnits} gradeBatches=${rows.length} batchSummaries=${data.batchSummaries.length} availableRows=${data.availableStock.length} oldestItemCount=${data.availableStock.where((r) => r.batchCode == "B-0").length}');
    expect(data.availableStock.where((r) => r.batchCode == 'B-0'), isNotEmpty);
  });
  test('Diamond intake is visible in the filtered desk', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final first = _row('Diamond Pendant', quantity: 2, netWeight: 3.5);
    final second = _row('Diamond Ring', quantity: 1, netWeight: 2);
    await DirectStockIntakeRepository(db).save(
      metal: StockCategory.diamond,
      rows: [first, second],
      purityLabel: (_) => 'Diamond',
      fallbackTouch: 100,
      defaultHsnCode: '7113',
    );

    final repo = MetalValuationRepository(database: db);
    final overview = await repo.fetchSnapshot();
    final detail =
        await repo.fetchSnapshot(filter: MetalValuationFilter.diamond);
    debugPrint(
        'stock=${overview.breakdown.map((r) => r.metalType)} wt=${overview.summary.availableNetWeight} cost=${overview.summary.availableCost} rows=${overview.availableStock.length} filtered=${detail.availableStock.length}');
    expect(overview.summary.availableNetWeight, 9);
    expect(overview.summary.availableCost, 9000);
    expect(detail.availableStock.length, 2);
  });
  if (Platform.isWindows && File('C:/Windows/Fonts/segoeui.ttf').existsSync()) {
    for (final w in [960, 1024, 1280, 1366, 1440, 1920]) {
      testWidgets('Desk panels at $w', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(w.toDouble(), 768);
        addTearDown(tester.view.reset);
        final data = await tester.runAsync(() async {
          final fonts = FontLoader('Segoe UI');
          for (final font in ['segoeui', 'segoeuib']) {
            fonts.addFont(Future.value(ByteData.sublistView(
                File('C:/Windows/Fonts/$font.ttf').readAsBytesSync())));
          }
          await fonts.load();
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          try {
            final repo = MetalValuationRepository(database: db);
            for (final mode in ['PIECES', 'PAIR']) {
              final id = await _insertStockUnit(db,
                  unitCode: 'UNIT-$mode',
                  quantityMode: mode,
                  netWeight: 10,
                  actualFineWeight: 9,
                  purityPercent: 90,
                  wastagePercent: 0,
                  valuationFineWeight: 9,
                  status: mode == 'PAIR' ? 'Sold' : 'Available');
              if (mode == 'PAIR') {
                final billId = await db
                    .into(db.bills)
                    .insert(BillsCompanion.insert(billNo: 'TEST-02'));
                await db.into(db.billItems).insert(BillItemsCompanion.insert(
                    billId: billId,
                    metalType: const drift.Value('Gold'),
                    itemName: 'Earring',
                    linkedStockUnitId: drift.Value(id),
                    quantity: const drift.Value(2),
                    itemTotal: const drift.Value(75000)));
              }
            }
            final snap = await repo.fetchSnapshot();
            return snap;
          } finally {
            await db.close();
          }
        });
        final snapshot = data!;
        await tester.pumpWidget(MaterialApp(
            theme: LotusTheme.workspace,
            home: Scaffold(
                body: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          MetalValuationSummaryPanel(
                              snapshot: snapshot, onMetalSelected: (_) {}),
                          MetalValuationBreakdownPanel(
                              rows: snapshot.breakdown,
                              onMetalSelected: (_) {}),
                          SoldStockValuationTable(
                              rows: snapshot.soldStock,
                              onInvoiceSelected: (_) {},
                              onCustomerSelected: (_) {}),
                        ])))));
        await tester.pumpAndSettle();
        expect(find.byType(MetalValuationSummaryPanel), findsOneWidget);
      });
    }
  }
}

Future<int> _insertCustomer(AppDatabase database) {
  return database.into(database.customers).insert(
        CustomersCompanion.insert(
          name: 'Test Customer',
          mobile: '9999999999',
          city: const drift.Value('Surat'),
        ),
      );
}

Future<int> _insertSoldStockItem(AppDatabase database) {
  return database.into(database.stockItems).insert(
        StockItemsCompanion.insert(
          sku: 'RET-GOLD-RING-001',
          itemName: 'Gold Ring',
          category: 'Gold Jewellery',
          subCategory: 'Ring',
          metalType: const drift.Value('Gold'),
          purity: const drift.Value('22K'),
          grossWeight: const drift.Value(10),
          netWeight: const drift.Value(10),
          purchaseRate: const drift.Value(6000),
          purchasePrice: const drift.Value(60000),
          quantity: const drift.Value(0),
          status: const drift.Value('Sold'),
          isActive: const drift.Value(false),
        ),
      );
}

Future<int> _insertSoldStockUnit(
  AppDatabase database,
  int stockItemId,
) async {
  final nowMs = DateTime(2026, 9, 1).millisecondsSinceEpoch;
  await database.customStatement(
    '''
    INSERT INTO stock_item_units (
      stock_item_id,
      batch_code,
      unit_code,
      piece_no,
      metal_type,
      item_type,
      item_name,
      huid,
      gross_weight,
      less_weight,
      net_weight,
      purity_percent,
      actual_fine_weight,
      rate_per_gram,
      making_amount,
      unit_cost,
      status,
      created_at,
      updated_at,
      sold_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''',
    [
      stockItemId,
      'RET-BATCH',
      'RET-GOLD-RING-001-U001',
      1,
      'Gold',
      'Ring',
      'Gold Ring',
      'HUID123456',
      10.0,
      0.0,
      10.0,
      91.6,
      9.16,
      1000.0,
      500.0,
      10500.0,
      'Sold',
      nowMs,
      nowMs,
      nowMs,
    ],
  );
  final row = await database
      .customSelect('SELECT last_insert_rowid() AS id')
      .getSingle();
  return row.read<int>('id');
}

Future<int> _insertSalesInvoice(
  AppDatabase database, {
  required int customerId,
  int? linkedStockItemId,
  int? linkedStockUnitId,
}) async {
  final billId = await database.into(database.bills).insert(
        BillsCompanion.insert(
          billNo: 'INV-RET-0001',
          customerId: drift.Value(customerId),
          customerName: const drift.Value('Test Customer'),
          mobile: const drift.Value('9999999999'),
          totalAmount: const drift.Value(10500),
          taxableAmount: const drift.Value(10500),
          finalAmount: const drift.Value(10500),
          paidAmount: const drift.Value(8500),
          cashPaid: const drift.Value(8500),
          dueAmount: const drift.Value(2000),
          paymentStatus: const drift.Value('PARTIAL'),
          status: const drift.Value('ACTIVE'),
          billDate: drift.Value(DateTime(2026, 9, 1)),
        ),
      );
  await database.into(database.billItems).insert(
        BillItemsCompanion.insert(
          billId: billId,
          lineNo: const drift.Value(1),
          metalType: const drift.Value('GOLD'),
          itemName: 'Gold Ring',
          hsnCode: const drift.Value('7113'),
          huid: const drift.Value('HUID123456'),
          purity: const drift.Value('22K'),
          grossWeight: const drift.Value(10),
          netWeight: const drift.Value(10),
          fineWeight: const drift.Value(9.16),
          rate: const drift.Value(1000),
          makingChargeType: const drift.Value('PER_GRAM'),
          makingChargeInput: const drift.Value(50),
          makingCharge: const drift.Value(500),
          itemTotal: const drift.Value(10500),
          taxableAmountSnapshot: const drift.Value(10500),
          invoiceValueSnapshot: const drift.Value(10500),
          linkedStockItemId: drift.Value(linkedStockItemId),
          linkedStockUnitId: drift.Value(linkedStockUnitId),
          linkedStockSku: const drift.Value('RET-GOLD-RING-001'),
        ),
      );
  return billId;
}

Future<int> _insertStockUnit(
  AppDatabase database, {
  required String unitCode,
  String itemType = 'Ring',
  String itemName = 'Gold Ring',
  String quantityMode = 'PIECES',
  required double netWeight,
  required double actualFineWeight,
  required double purityPercent,
  required double wastagePercent,
  required double valuationFineWeight,
  double grossWeight = 0,
  double ratePerGram = 7000,
  double makingAmount = 0,
  double? unitCost,
  int? purchaseVoucherId,
  int? purchaseVoucherItemId,
  required String status,
}) async {
  final resolvedGrossWeight = grossWeight > 0 ? grossWeight : netWeight;
  final resolvedUnitCost = unitCost ?? (valuationFineWeight * ratePerGram);
  final stockItemId = await database.into(database.stockItems).insert(
        StockItemsCompanion.insert(
          sku: unitCode.replaceAll('-001', ''),
          itemName: itemName,
          category: 'Gold',
          subCategory: itemType,
          metalType: const drift.Value('Gold'),
          purity: const drift.Value('22KT'),
          grossWeight: drift.Value(resolvedGrossWeight),
          netWeight: drift.Value(netWeight),
          quantity: const drift.Value(1),
          status: drift.Value(status),
          isActive: const drift.Value(true),
        ),
      );

  await database.ensureStockInventorySchema();
  await database.customStatement(
    'UPDATE stock_items SET quantity_mode = ? WHERE id = ?',
    [quantityMode, stockItemId],
  );
  final hasPurchaseLink =
      purchaseVoucherId != null && purchaseVoucherItemId != null;
  return database.customInsert(
    '''
    INSERT INTO stock_item_units (
      stock_item_id,
      ${hasPurchaseLink ? 'purchase_voucher_id,' : ''}
      ${hasPurchaseLink ? 'purchase_voucher_item_id,' : ''}
      batch_code,
      unit_code,
      piece_no,
      metal_type,
      item_type,
      segment,
      item_name,
      huid,
      gross_weight,
      less_weight,
      net_weight,
      purity_percent,
      actual_fine_weight,
      wastage_percent,
      wastage_fine_weight,
      valuation_fine_weight,
      rate_per_gram,
      making_amount,
      unit_cost,
      company_name,
      supplier_name,
      status,
      created_at
    ) VALUES (${List.filled(hasPurchaseLink ? 26 : 24, '?').join(', ')})
    ''',
    variables: [
      drift.Variable<int>(stockItemId),
      if (hasPurchaseLink) drift.Variable<int>(purchaseVoucherId),
      if (hasPurchaseLink) drift.Variable<int>(purchaseVoucherItemId),
      const drift.Variable<String>('BATCH-VAL-001'),
      drift.Variable<String>(unitCode),
      const drift.Variable<int>(1),
      const drift.Variable<String>('Gold'),
      drift.Variable<String>(itemType),
      const drift.Variable<String>('Retail'),
      drift.Variable<String>(itemName),
      drift.Variable<String>(unitCode),
      drift.Variable<double>(resolvedGrossWeight),
      const drift.Variable<double>(0),
      drift.Variable<double>(netWeight),
      drift.Variable<double>(purityPercent),
      drift.Variable<double>(actualFineWeight),
      drift.Variable<double>(wastagePercent),
      drift.Variable<double>(netWeight * wastagePercent / 100),
      drift.Variable<double>(valuationFineWeight),
      drift.Variable<double>(ratePerGram),
      drift.Variable<double>(makingAmount),
      drift.Variable<double>(resolvedUnitCost),
      const drift.Variable<String>('Lotus Test Brand'),
      const drift.Variable<String>('Lotus Test Supplier'),
      drift.Variable<String>(status),
      drift.Variable<int>(DateTime(2026, 8, 9, 12).millisecondsSinceEpoch),
    ],
  );
}

StockRowEntry _row(String name,
    {required int quantity, required double netWeight}) {
  final row = StockRowEntry(id: name, hsnCode: '7113');
  row.itemName = name;
  row.quantity = quantity;
  row.grossWeight = netWeight;
  row.purchaseRate = 1000;
  return row;
}
