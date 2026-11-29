import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/expense/expense_controller.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_dashboard_body.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_dashboard_tokens.dart';

void main() {
  testWidgets('desktop dashboard shows entry form and opens its report',
      (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final controller =
        ExpenseController(repository: ExpenseRepository(db: database));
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
    expect(find.text('Expense Overview'), findsNothing);
    expect(find.textContaining('Expense Overview'), findsOneWidget);
    expect(Theme.of(tester.element(find.text('Quick Add'))).brightness,
        Brightness.light);
    expect(
        tester.widget<Text>(find.text('No expenses in this view')).style?.color,
        ExpenseDashboardTokens.ink);

    await tester.tap(find.text('Electricity').first);
    await tester.pump();
    final amountField = find.byWidgetPredicate((widget) =>
        widget is TextFormField && widget.controller == controller.amountCtrl);
    await tester.enterText(amountField, '1250.00');
    expect(controller.entryCategory.displayLabel, 'Electricity / Utilities');

    await tester.tap(find.text('Expense Report'));
    await tester.pump();
    expect(find.text('Category Breakdown'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Expense Entry'));
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1024, 768);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
