import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_table_viewport.dart';

import 'package:lotus_erp/logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_billing_action_bar.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_metal_total.dart';

void main() {
  testWidgets(
      'item fields stay on one line at desktop and laptop widths and text scales',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final scale in [1.08, 1.18]) {
      for (final width in [800.0, 920.0, 1304.0, 1366.0]) {
        await tester.binding.setSurfaceSize(Size(width, 560));
        for (final settlement in [false, true]) {
          for (final wholesale in [false, true]) {
            final count =
                settlement ? (wholesale ? 8 : 11) : (wholesale ? 12 : 13);
            await tester.pumpWidget(MaterialApp(
                home: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Scaffold(
                        body: Column(children: [
                      PosTableViewport(
                          wholesale: wholesale, settlement: settlement),
                      PosTableViewport(
                          wholesale: wholesale,
                          settlement: settlement,
                          cells: [
                            for (int i = 0; i < count; i++)
                              SizedBox(height: 38, key: ValueKey(i))
                          ]),
                    ])))));
            expect(find.text('S.No.'), findsOneWidget);
            expect(find.byType(Scrollable), findsNothing);
            final first = tester.getRect(find.byKey(const ValueKey(0)));
            var right = 0.0;
            for (int i = 0; i < count; i++) {
              final rect = tester.getRect(find.byKey(ValueKey(i)));
              expect(rect.right, lessThanOrEqualTo(width + .001));
              expect(rect.left, greaterThanOrEqualTo(right));
              expect(rect.center.dy, closeTo(first.center.dy, .01));
              right = rect.right;
            }
          }
        }
      }
    }
  });
  testWidgets('gold and silver captions, weight and amount always use black',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Column(children: [
      PosMetalTotal('GOLD', 1, 5900, Colors.amber, isGrams: true),
      PosMetalTotal('SILVER', 2, 300, Colors.grey, isGrams: true),
    ]))));
    final texts = find.byType(Text);
    expect(texts, findsNWidgets(6));
    for (final text in tester.widgetList<Text>(texts)) {
      expect(text.style!.color, Colors.black);
    }
  });
  testWidgets('reviewing a bill keeps the live amount due beside payable',
      (tester) async {
    final ctrl = PosBillingController(initializeWorkspace: false);
    addTearDown(ctrl.dispose);
    ctrl.saleItems.add(SaleItemModel()
      ..grossCtrl.text = '1'
      ..rateCtrl.text = '28833.84');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListenableBuilder(
                listenable: ctrl,
                builder: (context, _) => PosBillingActionBar(
                    ctrl: ctrl,
                    isOpeningInvoicePreview: false,
                    onGenerateInvoicePressed: () {},
                    onParkBillPressed: () {})))));
    ctrl.cashCtrl.text = '26500';
    await tester.pump();
    expect(find.text('REVIEW INVOICE'), findsOneWidget);
    expect(find.text('Rs 28833.84'), findsOneWidget);
    expect(find.text('BALANCE DUE'), findsOneWidget);
    expect(find.text('Rs 2333.84'), findsOneWidget);
    ctrl.cashCtrl.text = '28833.84';
    await tester.pump();
    expect(find.text('Rs 0.00'), findsOneWidget);
    ctrl.cashCtrl.text = '29000';
    await tester.pump();
    expect(find.text('CHANGE / CREDIT'), findsOneWidget);
    expect(find.text('Rs 166.16'), findsOneWidget);
  });
}
