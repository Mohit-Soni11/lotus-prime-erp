import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart' show AppDatabase;
import 'package:lotus_erp/logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_stock_lookup_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/models/setting/metal_rate/metal_rate_model.dart';
import 'package:lotus_erp/repositories/setting/metal_rate/metal_rate_repository.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_sale_item_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

PosStockLookupModel stock(String name,
        {String category = 'Jewellery', MetalType metal = MetalType.silver}) =>
    PosStockLookupModel(
      stockItemId: 5,
      stockUnitId: 8,
      sku: 'TEST-8',
      itemName: name,
      description: '',
      huid: '',
      purity: '75',
      metal: metal,
      categoryLabel: category,
      grossWeight: 50,
      lessWeight: 2,
      netWeight: 48,
      quantity: 1,
      availableQuantity: 1,
      quantityUnitLabel: 'pcs',
      status: 'Available',
    );

class _RowController extends PosBillingController {
  _RowController() : super(initializeWorkspace: false);

  @override
  Future<void> applySaleItemMasterRate(SaleItemModel item,
      {bool force = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<PosBillingController> retail({double local = 110000}) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = MetalRateRepository(db: db);
    final silver = await repo.loadProfile(MetalRateMetal.silver);
    await repo.saveProfile(silver.copyWith(
      physicalMarketRatePer10g: 175000,
      purityPlans: [
        for (final plan in silver.purityPlans)
          plan.copyWith(
              manualDisplayRatePer10g: switch (plan.label) {
            '700' => local,
            '925' => 165000,
            '999' => 175000,
            _ => 140000,
          })
      ],
    ));
    final ctrl = PosBillingController(database: db, initializeWorkspace: false);
    addTearDown(ctrl.dispose);
    ctrl.saleItems.add(SaleItemModel()..purityCtrl.text = '24KT');
    return ctrl;
  }

  test('silver prices by name or stock category, independent of stock purity',
      () async {
    final ctrl = await retail();
    final item = ctrl.saleItems.single;
    for (final selection in [
      stock('Fancy PAYAL'),
      stock('No. 31', category: 'Anklet'),
      stock('Chain')
    ]) {
      ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: selection);
      await ctrl.applySaleItemMasterRate(item);
      expect(item.purityCtrl.text, isEmpty);
      expect(item.grossCtrl.text, '50');
      expect(item.pcs, 1);
      expect(item.netWt, 48);
      expect(item.linkedStockUnitId, 8);
      final expected = selection.itemName == 'Chain' ? 165 : 110;
      expect(item.rate, expected);
      expect(item.totalValue, 48 * expected);
      expect(item.makingChargeType, MakingChargeType.perGram);
    }
  });

  test('missing Local Jewellery rate never reuses the previous silver rate',
      () async {
    final ctrl = await retail(local: 0);
    final item = ctrl.saleItems.single;
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Chain'));
    await ctrl.applySaleItemMasterRate(item);
    expect(item.rate, 165);
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Payal'));
    await ctrl.applySaleItemMasterRate(item);
    expect(item.rateCtrl.text, isEmpty);
    expect(item.rate, 0);
  });

  test('a pending quote cannot overwrite a new selection or manual price',
      () async {
    final ctrl = await retail();
    final item = ctrl.saleItems.single;
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Chain'));
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Payal'));
    await ctrl.applySaleItemMasterRate(item);
    expect(item.rate, 110);
    final pending = ctrl.applySaleItemMasterRate(item, force: true);
    item.rateCtrl.text = '123';
    await pending;
    expect(item.rate, 123);
  });

  test('wholesale retains the stock purity and per gram labour', () async {
    final ctrl = await retail();
    ctrl.billingMode = BillingMode.wholesale;
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Payal'));
    final item = ctrl.saleItems.single;
    await ctrl.applySaleItemMasterRate(item);
    expect(item.purityCtrl.text, '750');
    expect(item.makingChargeType, MakingChargeType.perGram);
  });

  testWidgets('retail defaults survive a stock switch and a row remount',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final ctrl = _RowController();
    addTearDown(ctrl.dispose);
    ctrl.addNewSaleItem();
    final item = ctrl.saleItems.single;
    Widget row() => MaterialApp(
        home: Scaffold(body: PosSaleItemRow(index: 0, item: item, ctrl: ctrl)));
    await tester.pumpWidget(row());
    await tester.pump(const Duration(milliseconds: 150));
    expect(item.makingChargeType, MakingChargeType.percentage);
    expect(find.text('%'), findsOneWidget);
    final metal = tester.widget<DropdownButton<MetalType>>(
        find.byType(DropdownButton<MetalType>));
    metal.onChanged!(MetalType.silver);
    await tester.pump();
    expect(item.purityCtrl.text, isEmpty);
    expect(item.makingChargeType, MakingChargeType.perGram);
    item.purityCtrl.text = '999';
    ctrl.applyStockSuggestionToRow(rowIndex: 0, suggestion: stock('Payal'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(row());
    await tester.pump();
    expect(item.purityCtrl.text, isEmpty);
    expect(item.linkedStockUnitId, 8);
    expect(item.grossCtrl.text, '50');
    ctrl.applyStockSuggestionToRow(
        rowIndex: 0, suggestion: stock('Ring', metal: MetalType.gold));
    await tester.pump();
    expect(item.purityCtrl.text, '18KT');
    expect(item.makingChargeType, MakingChargeType.percentage);
    item.rateCtrl.text = '100';
    item.makingCtrl.text = '5';
    expect(item.makingAmt, 240);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
