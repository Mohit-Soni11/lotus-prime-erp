import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/expense/expense_controller.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_book_type.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_dashboard_body.dart';

void main() {
  testWidgets('overview cards filter saved expenses and keep dropdown in sync',
      (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = ExpenseRepository(db: database);
    for (final record in [
      (ExpenseCategory.shopRent, 'Business Party'),
      (ExpenseCategory.personalHousehold, 'Personal Party'),
      (ExpenseCategory.purchasePayment, 'Stock Party'),
    ]) {
      expect(
        await repository.saveExpense(
          category: record.$1,
          amount: 100,
          paymentMode: PaymentMode.cash,
          expenseDate: DateTime.now(),
          partyName: record.$2,
        ),
        isTrue,
      );
    }
    final controller = ExpenseController(repository: repository);
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: ExpenseDashboardBody(
          controller: controller,
          openCompactEntry: () {},
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Business Party'), findsOneWidget);
    expect(find.text('Personal Party'), findsOneWidget);
    expect(find.text('Stock Party'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('expense-overview-business')));
    await tester.pump();
    expect(find.text('Business Party'), findsOneWidget);
    expect(find.text('Personal Party'), findsNothing);
    expect(find.text('Stock Party'), findsNothing);
    expect(
        tester
            .widget<DropdownButton<ExpenseBookType?>>(
              find.byType(DropdownButton<ExpenseBookType?>),
            )
            .value,
        ExpenseBookType.business);

    await tester.tap(find.byKey(const ValueKey('expense-overview-personal')));
    await tester.pump();
    expect(find.text('Business Party'), findsNothing);
    expect(find.text('Personal Party'), findsOneWidget);
    expect(find.text('Stock Party'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('expense-overview-stock')));
    await tester.pump();
    expect(find.text('Business Party'), findsNothing);
    expect(find.text('Personal Party'), findsNothing);
    expect(find.text('Stock Party'), findsOneWidget);

    await tester.tap(find.text('Expense Report'));
    await tester.pump();
    await tester.tap(find.text('Expense Entry'));
    await tester.pump();
    expect(find.text('Stock Party'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<ExpenseBookType?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Expenses').last);
    await tester.pumpAndSettle();
    expect(find.text('Business Party'), findsOneWidget);
    expect(find.text('Personal Party'), findsOneWidget);
    expect(find.text('Stock Party'), findsOneWidget);
    expect(
        tester
            .widget<DropdownButton<ExpenseBookType?>>(
              find.byType(DropdownButton<ExpenseBookType?>),
            )
            .value,
        isNull);

    await tester.tap(find.byKey(const ValueKey('expense-overview-business')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('expense-overview-business')));
    await tester.pump();
    expect(find.text('Personal Party'), findsOneWidget);
  });
}
