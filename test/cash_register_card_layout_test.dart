import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/dashboard/cash_register/cash_register_logic.dart';
import 'package:lotus_erp/ui/dashboard/cash_register_card.dart';

void main() {
  testWidgets('cash and bank card fits narrow widths and opens Day Book',
      (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final logic = CashRegisterLogic(db: database);
    await database.into(database.shopProfiles).insert(
          ShopProfilesCompanion.insert(
            openingCashBalance: const drift.Value(123456789.25),
          ),
        );
    await database.into(database.cashTransactions).insert(
          CashTransactionsCompanion.insert(
            txnId: 'test-income',
            txnDate: DateTime.now(),
            type: 'INCOME',
            category: 'TEST',
            paymentMode: const drift.Value('CASH'),
            amount: const drift.Value(87654321.75),
          ),
        );
    await database.into(database.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'New Bank',
            bankName: 'Test Bank',
            accountNumber: '100000004',
            activeSince: drift.Value(DateTime.now()),
            openingBalance: const drift.Value(2500),
          ),
        );

    String? route;
    for (final width in [260.0, 320.0, 420.0, 600.0]) {
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.4),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: CashRegisterCard(
                  logic: logic,
                  onNavigate: (value) => route = value,
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('CASH & BANK'), findsOneWidget);
      expect(find.textContaining('₹'), findsWidgets);
      expect(tester.takeException(), isNull,
          reason: 'Cash and bank card overflowed at width $width');
    }

    await tester.tap(find.byTooltip('View Day Book Report'));
    expect(route, AppRoutes.dayBookRoute);
    logic.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
