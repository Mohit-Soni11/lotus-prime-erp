import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/cash_book/cash_book_dashboard_controller.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_summary_model.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_transaction_model.dart';
import 'package:lotus_erp/repositories/finance/cash_book_repository.dart';
import 'package:lotus_erp/repositories/finance/bank_book_repository.dart';
import 'package:lotus_erp/models/finance/bank_book/bank_account_model.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_source_navigation.dart';
import 'package:lotus_erp/ui/finance/cash_book/cash_book_screen.dart';
import 'package:lotus_erp/ui/layout/sidebar/sidebar_menu.dart';

Future<void> _waitFor(CashBookDashboardController controller) async {
  for (var attempt = 0; attempt < 100 && controller.loading; attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(controller.error, isNull);
  expect(controller.loading, isFalse);
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100 && !condition(); attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(condition(), isTrue);
}

class _UiRepository extends CashBookRepository {
  _UiRepository(AppDatabase db) : super(db: db);

  @override
  Stream<void> watchLedgerChanges() => Stream.value(null);

  @override
  Future<List<CashTransactionModel>> fetchTransactions({
    required DateTime from,
    required DateTime to,
    CashBookFilter filter = CashBookFilter.all,
    String? searchQuery,
  }) async =>
      const [];

  @override
  Future<CashBookSummaryModel> computeSummary({
    required DateTime from,
    required DateTime to,
  }) async =>
      CashBookSummaryModel.zero();
}

class _UiBankRepository extends BankBookRepository {
  _UiBankRepository(AppDatabase db) : super(db: db);

  @override
  Stream<void> watchPortfolioBalanceChanges() => const Stream.empty();

  @override
  Future<List<BankAccountModel>> fetchAccounts(
          {bool activeOnly = true}) async =>
      const [];

  @override
  Future<double> unassignedBalanceAt(DateTime exclusiveEnd) async => 0;
}

void main() {
  test('Cash Book sidebar maps to its own stacked ledger route', () {
    final finance = SidebarMenu.menuItems
        .singleWhere((item) => item.title == 'Finance & Ledgers');
    expect(finance.subItems.map((item) => item.routeId),
        contains(AppRoutes.cashLedgerRoute));
    expect(RouteMapper.toPath(AppRoutes.cashLedgerRoute),
        RoutePaths.financeCashLedger);
    expect(RouteMapper.toPath(AppRoutes.cashBookRoute),
        RoutePaths.financeCashBook);
  });

  test('period totals use only active cash movements and exports all rows',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.shopProfiles).insert(const ShopProfilesCompanion(
          openingCashBalance: drift.Value(100),
        ));
    Future<void> add(String id, DateTime date, String type, double amount,
        {String mode = 'CASH', bool voided = false}) async {
      await db
          .into(db.cashTransactions)
          .insert(CashTransactionsCompanion.insert(
            txnId: id,
            txnDate: date,
            type: type,
            category: type == 'INCOME'
                ? IncomeCategory.miscIncome.dbValue
                : ExpenseCategory.shopRent.dbValue,
            amount: drift.Value(amount),
            paymentMode: drift.Value(mode),
            isVoided: drift.Value(voided),
          ));
    }

    await add('PRIOR', DateTime(2024, 2, 28), 'INCOME', 20);
    await add('IN', DateTime(2024, 3, 5), 'INCOME', 50);
    await add('OUT', DateTime(2024, 3, 6), 'EXPENSE', 10);
    await add('BANK', DateTime(2024, 3, 7), 'INCOME', 500,
        mode: 'BANK_TRANSFER');
    await add('VOID', DateTime(2024, 3, 8), 'EXPENSE', 100, voided: true);

    final accountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Operating',
            bankName: 'SBI',
            accountNumber: 'CASH-BOOK-001',
            openingBalance: const drift.Value(500),
          ),
        );
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'BANK-CREDIT',
            accountId: drift.Value(accountId),
            txnDate: DateTime(2024, 3, 8),
            type: 'CREDIT',
            category: 'SALE',
            amount: const drift.Value(50),
            paymentMode: const drift.Value('UPI'),
          ),
        );
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'UNASSIGNED-DEBIT',
            txnDate: DateTime(2024, 3, 9),
            type: 'DEBIT',
            category: 'SHOP_RENT',
            amount: const drift.Value(20),
            paymentMode: const drift.Value('UPI'),
          ),
        );

    final controller = CashBookDashboardController(
      repository: CashBookRepository(db: db),
      bankRepository: BankBookRepository(db: db),
    );
    addTearDown(controller.dispose);
    controller.setDate(DateTime(2024, 3, 6));
    await _waitFor(controller);
    expect(controller.summary.openingBalance, 120);
    expect(controller.summary.totalIncome, 50);
    expect(controller.summary.totalExpense, 10);
    expect(controller.summary.closingBalance, 160);
    await _waitUntil(() => controller.totalAvailableBalance == 690);
    expect(controller.bankBalance, 550);
    expect(controller.unassignedDigitalBalance, -20);
    expect(controller.periodTransactions.map((item) => item.txnId),
        containsAll(['IN', 'OUT']));
    expect(controller.periodTransactions, hasLength(2));

    controller.setDirection(CashBookDirection.cashOut);
    expect(controller.transactions.single.txnId, 'OUT');
    expect(controller.exportData.transactions, hasLength(2));
    expect(controller.exportData.runningBalances.values.toSet(), {170, 160});

    controller.setPeriod(CashBookPeriod.day);
    await _waitFor(controller);
    expect(controller.periodTransactions.single.txnId, 'OUT');
    expect(controller.summary.openingBalance, 170);
    expect(controller.summary.closingBalance, 160);

    controller.setPeriod(CashBookPeriod.year);
    await _waitFor(controller);
    expect(controller.summary.openingBalance, 100);
    expect(controller.summary.closingBalance, 160);

    controller.setPeriod(CashBookPeriod.month);
    await _waitFor(controller);
    await add('BACKDATED', DateTime(2024, 2, 1), 'INCOME', 30);
    await _waitUntil(() => controller.summary.openingBalance == 150);
    expect(controller.summary.closingBalance, 190);

    await db.update(db.shopProfiles).write(const ShopProfilesCompanion(
          openingCashBalance: drift.Value(200),
        ));
    await _waitUntil(() => controller.summary.openingBalance == 250);
    expect(controller.summary.closingBalance, 290);
    expect(controller.currentCashBalance, 290);
    expect(controller.totalAvailableBalance, 820);

    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'BANK-DEBIT',
            accountId: drift.Value(accountId),
            txnDate: DateTime(2024, 3, 10),
            type: 'DEBIT',
            category: 'SHOP_RENT',
            amount: const drift.Value(25),
            paymentMode: const drift.Value('UPI'),
          ),
        );
    await _waitUntil(() => controller.totalAvailableBalance == 795);
  });

  test('cash source references share invoice navigation rules', () {
    expect(
        BankBookSourceNavigation.canOpenReference(
            referenceType: 'BILL', referenceId: 'INV-42#CASH'),
        isTrue);
    expect(
        BankBookSourceNavigation.canOpenReference(
            referenceType: 'EXPENSE', referenceId: 'EXP-42'),
        isTrue);
    expect(
        BankBookSourceNavigation.canOpenReference(
            referenceType: 'MANUAL', referenceId: null),
        isFalse);
  });

  testWidgets('Cash Book dashboard renders at desktop and compact widths',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = CashBookDashboardController(
      repository: _UiRepository(db),
      bankRepository: _UiBankRepository(db),
    );
    for (final width in [1600.0, 900.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
          home: CashBookScreen(
        controller: controller,
        onBack: () {},
      )));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('CASH BOOK'), findsOneWidget);
      expect(find.text('Cash Account'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Opening Cash'), findsNothing);
      expect(find.text('Total Available Balance'), findsNWidgets(2));
      expect(find.text('Day Wise Summary'), findsNothing);
      expect(controller.bankBalance, 0);
      expect(controller.totalAvailableBalance, 0);
      expect(tester.takeException(), isNull);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      controller.dispose();
      await db.close();
    });
  });
}
