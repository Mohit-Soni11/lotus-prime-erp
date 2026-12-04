import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/expense/expense_available_balance_controller.dart';
import 'package:lotus_erp/logic/finance/expense/expense_controller.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/finance/expense/expense_enums.dart';
import 'package:lotus_erp/repositories/finance/bank_book_repository.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100 && !condition(); attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(condition(), isTrue);
}

void main() {
  test('expense saves and voids update cash, bank and period totals', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.shopProfiles).insert(const ShopProfilesCompanion(
          openingCashBalance: drift.Value(1000),
        ));
    final accountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Current Account',
            bankName: 'HDFC Bank',
            accountNumber: '111122223333',
            openingBalance: const drift.Value(500),
          ),
        );

    final today = DateTime.now();
    final repository = ExpenseRepository(db: db);
    final expense = ExpenseController(
      initialDate: today,
      repository: repository,
    );
    final balance = ExpenseAvailableBalanceController(
      repository: BankBookRepository(db: db),
    );
    addTearDown(expense.dispose);
    addTearDown(balance.dispose);
    await _waitUntil(() => !expense.isLoading && balance.totalBalance != null);
    expect(balance.totalBalance, 1500);

    expect(
      await repository.saveExpense(
        category: ExpenseCategory.shopRent,
        amount: 120,
        paymentMode: PaymentMode.cash,
        expenseDate: today,
      ),
      isTrue,
    );
    await _waitUntil(() =>
        expense.summary.totalExpense == 120 && balance.cashBalance == 880);
    expect(balance.bankBalance, 500);
    expect(balance.totalBalance, 1380);

    expect(
      await repository.saveExpense(
        category: ExpenseCategory.electricity,
        amount: 75,
        paymentMode: PaymentMode.upi,
        bankAccountId: accountId,
        expenseDate: today,
      ),
      isTrue,
    );
    await _waitUntil(() =>
        expense.summary.totalExpense == 195 && balance.bankBalance == 425);
    expect(balance.cashBalance, 880);
    expect(balance.totalBalance, 1305);

    expense.setViewMode(ExpenseViewMode.monthly);
    await _waitUntil(() => !expense.isLoading);
    expect(expense.summary.totalExpense, 195);
    expense.setViewMode(ExpenseViewMode.yearly);
    await _waitUntil(() => !expense.isLoading);
    expect(expense.summary.totalExpense, 195);

    final upiEntry = (await repository.fetchExpenses(
      from: DateTime(today.year, today.month, today.day),
      to: DateTime(today.year, today.month, today.day + 1),
    ))
        .singleWhere((entry) => entry.paymentMode == PaymentMode.upi);
    expect(await repository.voidExpense(upiEntry.id, 'Correction'), isTrue);
    await _waitUntil(() =>
        expense.summary.totalExpense == 120 && balance.bankBalance == 500);
    expect(balance.totalBalance, 1380);
  });

  test('expense read failures do not appear as empty records or zero totals',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = ExpenseRepository(db: db);
    await db.customStatement('DROP TABLE cash_transactions');

    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 31);
    await expectLater(
      repository.fetchExpenses(from: from, to: to),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      repository.computeSummary(from: from, to: to),
      throwsA(isA<Exception>()),
    );
  });

  test('day, month and year views calculate from their own date ranges',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = ExpenseRepository(db: db);
    for (final (date, amount) in [
      (DateTime(2025, 3, 5), 20.0),
      (DateTime(2025, 3, 6), 30.0),
      (DateTime(2025, 4, 1), 40.0),
    ]) {
      expect(
        await repository.saveExpense(
          category: ExpenseCategory.shopRent,
          amount: amount,
          paymentMode: PaymentMode.cash,
          expenseDate: date,
        ),
        isTrue,
      );
    }
    final controller = ExpenseController(
      initialDate: DateTime(2025, 3, 5),
      repository: repository,
    );
    addTearDown(controller.dispose);
    await _waitUntil(() => !controller.isLoading);
    expect(controller.summary.totalExpense, 20);
    controller.setViewMode(ExpenseViewMode.monthly);
    await _waitUntil(() => !controller.isLoading);
    expect(controller.summary.totalExpense, 50);
    controller.setViewMode(ExpenseViewMode.yearly);
    await _waitUntil(() => !controller.isLoading);
    expect(controller.summary.totalExpense, 90);
  });

  test('linked purchase reference opens the matching Expense Book entry',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final date = DateTime.now();
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'BANK-PURCHASE-1',
            txnDate: date,
            type: 'DEBIT',
            category: 'PURCHASE_PAYMENT',
            amount: const drift.Value(250),
            referenceType: const drift.Value('PURCHASE'),
            referenceId: const drift.Value('PUR-2026-001'),
          ),
        );
    final controller = ExpenseController(
      initialDate: date,
      initialReference: 'PUR-2026-001',
      repository: ExpenseRepository(db: db),
    );
    addTearDown(controller.dispose);
    await _waitUntil(() => !controller.isLoading);
    expect(controller.groups.expand((group) => group.entries), hasLength(1));
    expect(
        controller.groups.single.entries.single.expenseId, 'BANK-PURCHASE-1');
  });
}
