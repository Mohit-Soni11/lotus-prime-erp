import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_table_viewport.dart';

void main() {
  testWidgets(
      'narrow invoice table exposes the last column and expands without a scrollbar',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 540));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: PosTableViewport(
                minWidth: 1260,
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text('Item'), Text('Total')])))));
    final bar = find.byType(RawScrollbar);
    expect(bar, findsOneWidget);
    expect(tester.widget<RawScrollbar>(bar).thumbVisibility, isTrue);
    final total = find.text('Total');
    expect(tester.getRect(total).right, greaterThan(800));
    await tester.dragFrom(const Offset(600, 8), const Offset(-540, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(total).right, lessThanOrEqualTo(800));
    await tester.binding.setSurfaceSize(const Size(1440, 810));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(tester.getRect(total).right, 1440);
  });
}
