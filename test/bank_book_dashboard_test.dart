import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/bank_book/bank_book_controller.dart';
import 'package:lotus_erp/logic/finance/bank_book/bank_book_export_service.dart';
import 'package:lotus_erp/repositories/finance/bank_book_repository.dart';
import 'package:lotus_erp/theme/finance/bank_book/bank_book_theme.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_dashboard.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_account_cards.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_ledger.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_report.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_summary.dart';

void main() {
  testWidgets('dashboard shows active account cards and portfolio totals',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final firstId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Operating',
            bankName: 'SBI',
            accountNumber: 'DASH-001',
            holderName: const Value('Lotus Jewellers'),
            openingBalance: const Value(500),
          ),
        );
    final secondId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Reserve',
            bankName: 'HDFC',
            accountNumber: 'DASH-002',
            holderName: const Value('Aman Shah'),
            openingBalance: const Value(50),
          ),
        );
    await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Closed',
            bankName: 'ICICI',
            accountNumber: 'DASH-003',
            isActive: const Value(false),
          ),
        );
    final now = DateTime.now();
    for (final (id, accountId, type, amount) in [
      ('DASH-CREDIT', firstId, 'CREDIT', 100.0),
      ('DASH-DEBIT', secondId, 'DEBIT', 20.0),
    ]) {
      await db.into(db.bankTransactions).insert(
            BankTransactionsCompanion.insert(
              txnId: id,
              accountId: Value(accountId),
              txnDate: now,
              type: type,
              category: 'SALE',
              amount: Value(amount),
              paymentMode: const Value('UPI'),
              referenceId: Value(
                  id == 'DASH-CREDIT' ? 'INV-2026-001#UPI' : 'EXP-2026-001'),
              referenceType: Value(id == 'DASH-CREDIT' ? 'BILL' : 'EXPENSE'),
            ),
          );
    }
    await db.into(db.cashTransactions).insert(
          CashTransactionsCompanion.insert(
            txnId: 'DASH-CASH',
            txnDate: now,
            type: 'INCOME',
            category: 'SALE',
            amount: const Value(40),
            paymentMode: const Value('CASH'),
          ),
        );
    final repository = BankBookRepository(db: db);
    expect(
        await repository
            .cashBalanceAt(DateTime.now().add(const Duration(days: 1))),
        40);
    final controller = BankBookController(repository: repository);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                      width: 284,
                      child: BankBookDashboard(controller: controller)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(children: [
                      BankBookAccountCards(controller: controller),
                      BankBookLedger(controller: controller, onExport: (_) {}),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 30; attempt++) {
        if (controller.cashBalance == 40 &&
            controller.transactions.length == 2 &&
            !controller.isLoading) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();

    expect(controller.accounts, hasLength(2));
    expect(controller.selectedAccount, isNull);
    expect(controller.transactions, hasLength(2));
    expect(controller.summary.totalCredit, 100);
    expect(controller.summary.totalDebit, 20);
    expect(controller.exportData?.account, isNull);
    expect(controller.exportData?.transactions, hasLength(2));
    final portfolioCsv = BankBookExportService.buildCsv(controller.exportData!);
    expect(portfolioCsv, contains('"All active accounts"'));
    expect(portfolioCsv, contains('"Operating"'));
    expect(portfolioCsv, contains('"Reserve"'));
    expect(portfolioCsv, contains('"Source"'));
    expect(portfolioCsv, contains('"Sales Bill"'));
    expect(controller.totalAvailableBalance, 630);
    expect(controller.errorMessage, isNull);
    expect(controller.cashBalance, 40);
    expect(controller.overallAvailableBalance, 670);
    expect(controller.portfolioCredits, 100);
    expect(controller.portfolioDebits, 20);
    expect(controller.portfolioUnreconciled, 2);
    expect(find.text('Available Bank Balance'), findsOneWidget);
    expect(find.text('Period Credits'), findsOneWidget);
    expect(find.text('Period Debits'), findsOneWidget);
    expect(find.text('Lotus Jewellers'), findsOneWidget);
    expect(find.text('Aman Shah'), findsOneWidget);
    expect(find.text('ICICI'), findsNothing);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('No.'), findsOneWidget);
    expect(find.text('INV-2026-001'), findsOneWidget);
    expect(find.text('Bank'), findsNWidgets(2));
    expect(find.text('Unreconciled'), findsNothing);
    final balanceLabel =
        tester.widget<Text>(find.text('Available Bank Balance'));
    expect(balanceLabel.style?.color, BankBookColors.textPrimary);
    expect(tester.takeException(), isNull);
    controller.selectAccount(controller.accounts.first);
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 30; attempt++) {
        if (!controller.isLoading && controller.transactions.length == 1) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(controller.transactions, hasLength(1));
    expect(controller.summary.totalCredit, 100);
    expect(controller.summary.totalDebit, 0);
    expect(controller.exportData?.account?.bankName, 'SBI');
    final selectedCsv = BankBookExportService.buildCsv(controller.exportData!);
    expect(selectedCsv, contains('"Operating"'));
    expect(selectedCsv, isNot(contains('"Reserve"')));
    controller.showAllAccounts();
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 30; attempt++) {
        if (!controller.isLoading && controller.transactions.length == 2) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(controller.selectedAccount, isNull);
    expect(controller.transactions, hasLength(2));
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(760, 900);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
        child: BankBookReport(controller: controller, onExport: (_) {}),
      )),
    ));
    expect(find.text('Credit Sources'), findsOneWidget);
    expect(find.text('Debit Uses'), findsOneWidget);
    expect(find.text('Payment Channels'), findsOneWidget);
    expect(find.text('Account Activity'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Download CSV'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Download CSV')).style?.color,
        BankBookColors.textPrimary);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
        child: BankBookSummaryView(controller: controller),
      )),
    ));
    expect(find.text('Account Performance'), findsOneWidget);
    expect(find.text('Most Active Bank'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(520, 900);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    await tester.pump(const Duration(milliseconds: 1));
  });
}
