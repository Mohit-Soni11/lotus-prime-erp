import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/expense/expense_controller.dart';
import 'package:lotus_erp/models/finance/expense/expense_enums.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_dashboard_body.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_dashboard_tokens.dart';

void main() {
  test('year navigation reaches the current year from any prior month',
      () async {
    final now = DateTime.now();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = ExpenseController(
      initialDate: DateTime(now.year - 1, 12, 31),
      repository: ExpenseRepository(db: db),
    );
    controller.setViewMode(ExpenseViewMode.yearly);
    controller.goToNext();
    expect(controller.activeDate, DateTime(now.year));
    controller.dispose();
    await db.close();
  });

  test('changing a filter does not finish a pending period load', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = ExpenseController(
      initialDate: DateTime(2026, 11, 15),
      repository: ExpenseRepository(db: db),
    );
    controller.goToPrevious();
    expect(controller.isLoading, isTrue);
    controller.searchCtrl.text = 'rent';
    expect(controller.isLoading, isTrue);
    controller.dispose();
    await db.close();
  });

  testWidgets('period card jumps directly to a selected month and year',
      (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = ExpenseController(
      initialDate: DateTime(2026, 11, 15),
      repository: ExpenseRepository(db: db),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ExpenseDashboardBody(
          controller: controller,
          openCompactEntry: () {},
        ),
      ),
    ));

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('expense-period-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Select Month'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('expense-select-year')));
    await tester.pumpAndSettle();
    expect(find.text('Select Year'), findsOneWidget);
    expect(find.text('2026'), findsWidgets);
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('expense-month-3')));
    await tester.pumpAndSettle();

    expect(controller.viewMode, ExpenseViewMode.monthly);
    expect(controller.activeDate, DateTime(2025, 3));
    expect(find.text('March 2025'), findsOneWidget);

    await tester.tap(find.byTooltip('Next period'));
    await tester.pumpAndSettle();
    expect(find.text('April 2025'), findsOneWidget);
    expect(find.text('Select Month'), findsNothing);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('expense-period-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Select Year'), findsOneWidget);
    await tester.tap(find.text('2024').last);
    await tester.pumpAndSettle();
    expect(controller.activeDate, DateTime(2024));
    expect(controller.viewMode, ExpenseViewMode.yearly);

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(find.text('1 Jan 2024'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('expense-period-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Select expense date'), findsOneWidget);
    expect(find.text('January 2024'), findsWidgets);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('period highlight and arrows follow the selected date',
      (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = ExpenseController(
      initialDate: DateTime(2026, 11, 15),
      repository: ExpenseRepository(db: db),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ExpenseDashboardBody(
          controller: controller,
          openCompactEntry: () {},
        ),
      ),
    ));

    Color? selectionColor(ExpenseViewMode mode) {
      final toggle = tester.widget<AnimatedContainer>(
        find.byKey(ValueKey('expense-period-${mode.name}')),
      );
      return (toggle.decoration as BoxDecoration).color;
    }

    expect(selectionColor(ExpenseViewMode.daily), ExpenseDashboardTokens.gold);
    expect(find.text('15 Nov 2026'), findsOneWidget);
    expect(find.textContaining('Sunday, 15 Nov 2026'), findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(controller.viewMode, ExpenseViewMode.monthly);
    expect(controller.activeDate, DateTime(2026, 11, 15));
    expect(find.text('November 2026'), findsOneWidget);
    expect(
        selectionColor(ExpenseViewMode.monthly), ExpenseDashboardTokens.gold);
    expect(selectionColor(ExpenseViewMode.daily), Colors.transparent);

    await tester.tap(find.byTooltip('Previous period'));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(controller.viewMode, ExpenseViewMode.yearly);
    expect(controller.activeDate.year, 2026);
    expect(selectionColor(ExpenseViewMode.yearly), ExpenseDashboardTokens.gold);

    await tester.tap(find.byTooltip('Previous period'));
    await tester.pumpAndSettle();
    expect(controller.activeDate.year, 2025);
    expect(find.text('2025'), findsOneWidget);

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(controller.viewMode, ExpenseViewMode.daily);
    expect(controller.activeDate.year, 2025);
    expect(selectionColor(ExpenseViewMode.daily), ExpenseDashboardTokens.gold);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
