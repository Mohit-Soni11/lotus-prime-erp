import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/metal_dispatch.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/melting_checkout/metal_dispatch_documents.dart';

class _Docs implements MetalDispatchStore {
  final int version;
  final bool registered;
  _Docs(this.version, this.registered);

  @override
  Future<List<MetalDispatch>> documents(String batch) async => [
        MetalDispatch(
            batch: batch,
            number: 'DOC-1',
            metal: 'GOLD',
            previous: '',
            issued: DateTime(2026, 4, 1),
            layoutVersion: version,
            details: DispatchDetails({
              'mint': 'Test Mint',
              if (registered) 'shopGst': '10ABCDE1234F1Z5',
              'weight': '100.000'
            }),
            sources: List.generate(
                50,
                (i) => DispatchLine.fromJson({
                      'source': 'Exchange Adjustment',
                      'ref': 'S-$i',
                      'item': 'Old ring',
                      'id': i,
                      'doc': i,
                      'date': '2026-04-01',
                      'gross': 2000,
                      'net': 2000,
                      'paise': 1600000
                    })))
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> open(WidgetTester tester, _Docs docs) async {
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () =>
                        showDispatchDocuments(context, docs, 'B-1'),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Archived challan and optional supporting pages for a 50-entry batch',
      (tester) async {
    await open(tester, _Docs(2, true));
    final original = find.text('Delivery Challan   /   50 entries');
    expect(original, findsOneWidget);
    expect(find.text('Next processor / re-test'), findsNothing);
    expect(find.text('Print 3 copies'), findsOneWidget);
    expect(find.text('Save PDF'), findsOneWidget);
    await tester.tap(original);
    await tester.pumpAndSettle();
    expect(find.text('Packet tag'), findsOneWidget);
    expect(find.text('Print set   /   3 labelled copies'), findsOneWidget);
    await tester.tap(find.text('Item list   /   50 entries').last);
    await tester.pumpAndSettle();
    expect(find.text('Print'), findsOneWidget);
    expect(find.text('Print 3 copies'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Old records reopen as archived without a second print set',
      (tester) async {
    await open(tester, _Docs(1, true));
    expect(find.text('Print'), findsOneWidget);
    expect(find.text('Preview PDF'), findsOneWidget);
    expect(find.text('Delivery Challan   /   50 entries'), findsNothing);
    expect(find.text('Print 3 copies'), findsNothing);
  });

  testWidgets(
      'Unregistered sender gets a movement note with no triplicate option',
      (tester) async {
    await open(tester, _Docs(2, false));
    expect(find.text('Print'), findsOneWidget);
    await tester.tap(find.text('Metal Movement Note   /   50 entries'));
    await tester.pumpAndSettle();
    expect(find.text('Print set   /   3 labelled copies'), findsNothing);
    expect(find.text('Packet tag'), findsOneWidget);
  });
}
