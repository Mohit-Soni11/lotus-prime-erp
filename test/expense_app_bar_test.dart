import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/ui/finance/expense/expense_app_bar.dart';
import 'package:lotus_erp/ui/layout/sidebar/sidebar_menu.dart';

void main() {
  testWidgets('Expense Book uses the shared module header', (tester) async {
    var backPressed = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: ExpenseAppBar(onBack: () => backPressed = true),
      ),
    ));

    expect(find.text('EXPENSE BOOK'), findsOneWidget);
    expect(find.text('SYSTEM ONLINE'), findsOneWidget);
    expect(find.byIcon(Icons.payments_outlined), findsOneWidget);
    expect(find.text('LIVE'), findsNothing);
    expect(find.text('Newest First'), findsNothing);
    expect(find.text('Add Expense'), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(backPressed, isTrue);
  });

  test('sidebar and route title use Expense Book', () {
    final finance = SidebarMenu.menuItems.singleWhere(
      (item) => item.title == 'Finance & Ledgers',
    );
    final entry = finance.subItems.singleWhere(
      (item) => item.routeId == AppRoutes.expenseEntryRoute,
    );
    expect(entry.displayTitle, 'Expense Book');
    expect(AppRoutes.getTitle(AppRoutes.expenseEntryRoute), 'Expense Book');
  });
}
