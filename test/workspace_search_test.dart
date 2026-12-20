import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/enums.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/dashboard/dashboard_repository.dart';
import 'package:lotus_erp/models/dashboard/search_result.dart';
import 'package:lotus_erp/theme/lotus_theme.dart';
import 'package:lotus_erp/ui/dashboard/workspace_search.dart';

void main() {
  test('search returns current Girvi tickets and respects scope and limits',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = DashboardRepository(db: db);
    addTearDown(() async {
      repo.dispose();
      await db.close();
    });
    final id = await db.into(db.customers).insert(
        CustomersCompanion.insert(name: 'Test shop', mobile: '9000000001'));
    final loan = await db.into(db.girviLoans).insert(GirviLoansCompanion.insert(
        ticketNo: 'G-TEST-41', customerId: id, itemDescription: 'Pendant'));
    final results = await repo.searchUniversal('test', SearchScope.all);
    expect(results.map((e) => e.type), ['Customer', 'Loan']);
    expect(results.last.id, loan.toString());
    expect(
        (await repo.searchUniversal('Pendant', SearchScope.loan)).single.title,
        'G-TEST-41');
    expect(await repo.searchUniversal('shop', SearchScope.mobile), isEmpty);
    expect((await repo.searchUniversal('90000', SearchScope.mobile)).single.id,
        id.toString());
    expect(await repo.searchUniversal('test', SearchScope.all, limit: 1),
        hasLength(1));
  });

  test('invoice results retain the original bill month and number', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = DashboardRepository(db: db);
    addTearDown(() async {
      repo.dispose();
      await db.close();
    });
    final original = DateTime(2024, 3, 9, 10);
    await db.into(db.bills).insert(BillsCompanion.insert(
        billNo: 'INV/24-25/093', billDate: Value(original)));
    await db.into(db.bills).insert(BillsCompanion.insert(
        billNo: 'INV/25-26/093', billDate: Value(DateTime(2025, 5, 9))));
    final results = await repo.searchUniversal('093', SearchScope.invoice);
    expect(results.map((e) => e.title), ['INV/25-26/093', 'INV/24-25/093']);
    expect(results.last.invoiceDate, original);
    expect(SearchResult.fromJson(results.last.toJson()).invoiceDate, original);
  });

  Future<void> show(WidgetTester tester, RecordSearch search,
      ValueChanged<SearchResult?> pick) async {
    await tester.pumpWidget(MaterialApp(
        theme: LotusTheme.workspace,
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async =>
                        pick(await WorkspaceSearch.open(context, search)),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  const current = SearchResult(
      id: '10',
      title: 'Latest match',
      subtitle: 'A mobile number',
      type: 'Customer');
  const previous = SearchResult(
      id: '9',
      title: 'Stale match',
      subtitle: 'Other record',
      type: 'Customer');
  testWidgets('slow earlier results cannot replace the current selection',
      (tester) async {
    SearchResult? picked;
    final old = Completer<List<SearchResult>>();
    await show(
        tester,
        (term, scope) => term == 'first' ? old.future : Future.value([current]),
        (v) => picked = v);
    for (final term in ['first', 'second']) {
      await tester.enterText(find.byType(TextField), term);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
    }
    old.complete([previous]);
    await tester.pumpAndSettle();
    expect(find.text('Stale match'), findsNothing);
    await tester.tap(find.text('Latest match'));
    await tester.pumpAndSettle();
    expect(picked?.id, '10');
  });
  testWidgets(
      'keyboard navigation selects the second record and Enter opens it',
      (tester) async {
    SearchResult? picked;
    await show(tester, (q, s) async => [previous, current], (v) => picked = v);
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump(const Duration(milliseconds: 230));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, current);
  });
  testWidgets('narrow search retries errors, clears and dismisses with Escape',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var calls = 0;
    await show(tester, (term, scope) async {
      if (calls++ == 0) throw StateError('Database unavailable');
      return [current];
    }, (_) {});
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Latest match'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Workspaces'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceSearch), findsNothing);
  });
}
