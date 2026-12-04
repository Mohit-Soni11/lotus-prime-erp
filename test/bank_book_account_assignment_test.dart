import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/finance/bank_book_repository.dart';

void main() {
  test('portfolio uses active accounts and reviewed legacy movements only',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = BankBookRepository(db: db);
    final activeId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Operating',
            bankName: 'SBI',
            accountNumber: 'ACTIVE-001',
            openingBalance: const Value(500),
          ),
        );
    final inactiveId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Closed',
            bankName: 'HDFC',
            accountNumber: 'CLOSED-002',
            isActive: const Value(false),
          ),
        );
    final date = DateTime(2026, 12, 3);
    final legacyId = await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'LEGACY-UPI-1',
            txnDate: date,
            type: 'DEBIT',
            category: 'EXPENSE',
            amount: const Value(200),
            paymentMode: const Value('UPI'),
            referenceId: const Value('EXP-001'),
          ),
        );
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'ACTIVE-CREDIT-1',
            accountId: Value(activeId),
            txnDate: date,
            type: 'CREDIT',
            category: 'SALE',
            amount: const Value(100),
            paymentMode: const Value('CARD'),
          ),
        );
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'INACTIVE-CREDIT-1',
            accountId: Value(inactiveId),
            txnDate: date,
            type: 'CREDIT',
            category: 'SALE',
            amount: const Value(300),
            paymentMode: const Value('UPI'),
          ),
        );
    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 31, 23, 59, 59);
    expect((await repository.fetchAccounts()).single.currentBalance, 600);
    expect(await repository.portfolioMovement(from: from, to: to),
        (credits: 100.0, debits: 0.0, unreconciled: 1));
    expect(await repository.accountPeriodMovements(from: from, to: to), {
      activeId: (credits: 100.0, debits: 0.0),
    });
    expect((await repository.watchUnassignedMovements().first).single.id,
        legacyId);

    await expectLater(
      repository.assignUnassignedMovement(
          transactionId: legacyId, accountId: inactiveId),
      throwsStateError,
    );
    await repository.assignUnassignedMovement(
        transactionId: legacyId, accountId: activeId);
    expect(await repository.watchUnassignedMovements().first, isEmpty);
    expect((await repository.fetchAccounts()).single.currentBalance, 400);
    expect(await repository.portfolioMovement(from: from, to: to),
        (credits: 100.0, debits: 200.0, unreconciled: 2));
    expect(await repository.accountPeriodMovements(from: from, to: to), {
      activeId: (credits: 100.0, debits: 200.0),
    });
    expect(await repository.markReconciled(legacyId), isFalse);
    expect(await repository.markReconciled(legacyId, note: 'Statement UTR-001'),
        isTrue);
    expect(await repository.markReconciled(legacyId, note: 'Duplicate match'),
        isFalse);
    final reviewed = await (db.select(db.bankTransactions)
          ..where((row) => row.id.equals(legacyId)))
        .getSingle();
    expect(reviewed.reconciliationNote, 'Statement UTR-001');
    await expectLater(
      repository.assignUnassignedMovement(
          transactionId: legacyId, accountId: activeId),
      throwsStateError,
    );
  });
}
