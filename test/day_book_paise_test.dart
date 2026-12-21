import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_day_closure_repository.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_session_closure_repository.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_closing_reconciliation_card.dart';

void main() {
  final day = DateTime(2026, 11, 2);
  group('Day Book precision', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await db
          .into(db.cashTransactions)
          .insert(CashTransactionsCompanion.insert(
            txnId: 'sale',
            txnDate: day,
            type: 'INCOME',
            category: 'SALE',
            paymentMode: const Value('CASH'),
            amount: const Value(10),
          ));
    });
    tearDown(() => db.close());

    test('a one-paisa excess cannot permanently close the ledger', () async {
      final repository = FinanceDayClosureRepository(db);
      expect(
          await repository.closeDay(day, closingCash: 10.01, closedBy: 'owner'),
          isFalse);
      expect(await repository.isClosed(day), isFalse);
      expect(await repository.fetchSnapshot(day), isNull);
      expect(await repository.closeDay(day, closingCash: 10, closedBy: 'owner'),
          isTrue);
    });

    test('a one-paisa shortage in the denomination count leaves no session',
        () async {
      final repository = FinanceSessionClosureRepository(db);
      await expectLater(
          repository.closeSession(day,
              closingCash: 10,
              physicalBank: 0,
              closedBy: 'owner',
              denominationCount: {'coins': 9.99}),
          throwsStateError);
      expect(await repository.sessionCount(day), 0);
    });

    test('normal floating point noise still reconciles', () async {
      expect(
          await FinanceDayClosureRepository(db)
              .closeDay(day, closingCash: 10.00000000001, closedBy: 'owner'),
          isTrue);
    });
  });

  testWidgets(
      'one-paisa cash and bank differences stay visible even if they cancel',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: EodClosingReconciliation(
                expectedCash: 10,
                countedCash: 9.99,
                expectedBank: 10,
                countedBank: 10.01))));
    expect(find.text('Cash and bank match. Ready to close.'), findsNothing);
    expect(find.text('Short ₹0.01'), findsOneWidget);
    expect(find.text('Excess ₹0.01'), findsOneWidget);
    expect(find.text('Net zero'), findsOneWidget);
  });
}
