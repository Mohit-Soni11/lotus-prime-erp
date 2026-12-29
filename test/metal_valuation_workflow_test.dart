import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/presentation/metal_valuation_batch_detail_screen.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/presentation/widgets/metal_valuation_tables.dart';

void main() {
  testWidgets('Batch shows pairs, stock fine and valuation fine separately',
      (tester) async {
    const batch = BatchValuationRow(
        batchCode: 'TEST-001',
        metalType: 'Silver',
        supplierName: 'Test supplier',
        createdAt: null,
        totalUnits: 150,
        availableUnits: 149,
        soldUnits: 1,
        availableQuantity: 149,
        soldQuantity: 1,
        quantityUnitLabel: 'pair',
        totalGrossWeight: 1906.601,
        totalNetWeight: 1906.601,
        availableNetWeight: 1870.909,
        soldNetWeight: 35.692,
        totalFineWeight: 770.1374,
        valuationFineWeight: 960.7975,
        soldValuationFineWeight: 16.23986,
        purityPercentValue: 35.5,
        wastagePercent: 10,
        availableFineWeight: 757.46674,
        soldFineWeight: 12.67066,
        ratePerGram: 150,
        makingAmount: 0,
        totalCost: 144119.625,
        availableCost: 141683.646,
        soldCost: 2435.979,
        saleValue: 4710.71,
        profit: 2274.731);
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final width in [960, 1024, 1280, 1366, 1920]) {
      tester.view.physicalSize = Size(width.toDouble(), 850);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: MetalValuationBatchHeader(
                      batchCode: batch.batchCode,
                      metalType: batch.metalType,
                      batch: batch)))));
      await tester.pumpAndSettle();
      for (final text in [
        '150 pairs',
        '149 pairs',
        '1 pair',
        '12.671 g',
        '16.240 g'
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Older walk-in bill is clickable, customer is not a link',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1366, 900);
    final rows = List.generate(
        41,
        (index) => SoldValuationRow(
            billId: index + 1,
            customerId: index == 40 ? null : 1,
            billNo: 'INV-${index + 1}',
            customerName: '',
            billDate: null,
            batchCode: 'B',
            metalType: 'Gold',
            itemName: 'Ring',
            huid: '',
            unitCode: '',
            quantity: 1,
            quantityMode: 'PCS',
            netWeight: 1,
            saleValue: 100,
            costBasis: 70,
            profit: 30));
    int? invoice;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: SoldStockValuationTable(
                    rows: rows,
                    onInvoiceSelected: (row) => invoice = row.billId,
                    onCustomerSelected: (_) => fail('no walk-in profile'))))));
    await tester.pumpAndSettle();
    expect(find.text('INV-41'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.rows.single.cells[3].onTap, isNull);
    await tester.tap(find.text('INV-41'));
    await tester.pumpAndSettle();
    expect(invoice, 41);
  });
}
