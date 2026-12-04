import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/stock_funding/data/stock_funding_repository.dart';
import 'package:lotus_erp/features/finance/stock_funding/domain/stock_funding_models.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/finance/bank_book/bank_book_enums.dart'
    as bank;
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';

void main() {
  test('stock transfer posts UPI and bank modes to the selected account',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
        'INSERT INTO shop_profiles (opening_cash_balance) VALUES (1000)');
    final accountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Business Bank',
            bankName: 'Test Bank',
            accountNumber: 'TEST-TRANSFER-001',
          ),
        );
    final funding = StockFundingRepository(db: db);

    for (final (mode, amount) in [
      (PaymentMode.upi, 200.0),
      (PaymentMode.bank, 100.0),
    ]) {
      final result = await funding.save(StockFundingRequest(
        metal: PurchaseMetalType.gold,
        amount: amount,
        paymentMode: mode,
        bankAccountId: accountId,
        date: DateTime.now(),
        supplierName: 'Test Supplier',
      ));
      expect(result.isSuccess, isTrue, reason: result.error);
    }

    final bankEntries = await db.select(db.bankTransactions).get();
    expect(bankEntries.map((entry) => entry.paymentMode), ['UPI', 'NEFT']);
    expect(bankEntries.every((entry) => entry.accountId == accountId), isTrue);
    expect((await funding.loadBalance(DateTime.now())).total, 700);

    final rejected = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.silver,
      amount: 701,
      paymentMode: PaymentMode.upi,
      bankAccountId: accountId,
      date: DateTime.now(),
      supplierName: 'Test Supplier',
    ));
    expect(rejected.isSuccess, isFalse);
    expect((await db.select(db.bankTransactions).get()).length, 2);
  });

  test('stock funding uses business balance and posts each payment once',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
        'INSERT INTO shop_profiles (opening_cash_balance) VALUES (1000)');
    final accountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Business Bank',
            bankName: 'Test Bank',
            accountNumber: 'TEST-001',
            openingBalance: const Value(500),
            activeSince: Value(DateTime.now()),
            isPrimary: const Value(true),
          ),
        );
    final funding = StockFundingRepository(db: db);
    final expenses = ExpenseRepository(db: db);
    final date = DateTime.now();
    final initial = await funding.loadBalance(date);
    expect(initial.total, 1500);
    expect(initial.cash, 1000);

    final cash = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.gold,
      amount: 400,
      paymentMode: PaymentMode.cash,
      date: date,
      supplierName: 'Gold Supplier',
      batchCode: 'GS-PENDING-001',
    ));
    expect(cash.isSuccess, isTrue, reason: cash.error);
    final bank = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.silver,
      amount: 200,
      paymentMode: PaymentMode.upi,
      bankAccountId: accountId,
      date: date,
      supplierName: 'Silver Supplier',
    ));
    expect(bank.isSuccess, isTrue, reason: bank.error);

    final current = await funding.loadBalance(date);
    expect(current.total, 900);
    expect(current.cash, 600);
    expect((await db.select(db.bankTransactions).get()).single.accountId,
        accountId);
    final records = await expenses.fetchExpenses(
      from: DateTime(date.year, date.month, date.day),
      to: DateTime(date.year, date.month, date.day, 23, 59, 59),
    );
    expect(records.length, 2);
    expect(records.map((entry) => entry.categoryLabel),
        containsAll(['Gold Purchase', 'Silver Purchase']));
    expect((await db.select(db.stockMovements).get()), isEmpty);

    final rejected = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.silver,
      amount: 901,
      paymentMode: PaymentMode.upi,
      bankAccountId: accountId,
      date: date,
      supplierName: 'Silver Supplier',
    ));
    expect(rejected.isSuccess, isFalse);
    expect((await db.select(db.bankTransactions).get()).length, 1);

    final silver = records
        .singleWhere((entry) => entry.categoryLabel == 'Silver Purchase');
    expect(await expenses.voidExpense(silver.id, 'Incorrect supplier payment'),
        isTrue);
    final restored = await funding.loadBalance(date);
    expect(restored.total, 1100);
  });

  test('Add Stock batch is suggested and a paid purchase voucher is rejected',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
        'INSERT INTO shop_profiles (opening_cash_balance) VALUES (1000)');
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement('''
      INSERT INTO purchase_vouchers
        (voucher_no, sequence_no, source_type, entry_origin,
         party_name, created_at)
      VALUES ('BATCH-001', 1, 'SUPPLIER', 'ADD_STOCK', 'Gold Supplier', ?)
    ''', [now]);
    await db.customStatement('''
      INSERT INTO purchase_voucher_items
        (purchase_voucher_id, line_no, metal_type, created_at)
      VALUES (1, 1, 'GOLD', ?)
    ''', [now]);
    final funding = StockFundingRepository(db: db);
    final matches = await funding.findBatches(
      date: DateTime.now(),
      metal: PurchaseMetalType.gold,
      supplierName: 'gold supplier',
    );
    expect(matches.map((batch) => batch.code), ['BATCH-001']);
    final saved = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.gold,
      amount: 100,
      paymentMode: PaymentMode.cash,
      date: DateTime.now(),
      supplierName: 'Gold Supplier',
      batchCode: 'BATCH-001',
    ));
    expect(saved.isSuccess, isTrue, reason: saved.error);
    expect((await db.select(db.stockMovements).get()), isEmpty);

    await db.customStatement('''
      INSERT INTO purchase_vouchers
        (voucher_no, sequence_no, source_type, entry_origin,
         party_name, created_at)
      VALUES ('PAID-001', 2, 'SUPPLIER', 'PURCHASE_ENTRY',
              'Gold Supplier', ?)
    ''', [now]);
    final rejected = await funding.save(StockFundingRequest(
      metal: PurchaseMetalType.gold,
      amount: 100,
      paymentMode: PaymentMode.cash,
      date: DateTime.now(),
      supplierName: 'Gold Supplier',
      batchCode: 'PAID-001',
    ));
    expect(rejected.isSuccess, isFalse);
    expect((await db.select(db.cashTransactions).get()).length, 1);
  });

  test('purchase bank payout appears once in the stock expense register',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final accountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Business Bank',
            bankName: 'Test Bank',
            accountNumber: 'TEST-002',
          ),
        );
    final now = DateTime.now();
    await db.into(db.bankTransactions).insert(
          BankTransactionsCompanion.insert(
            txnId: 'BNK-TEST-001',
            accountId: Value(accountId),
            txnDate: now,
            type: bank.BankTransactionType.debit.dbValue,
            category: bank.BankDebitCategory.purchasePayment.dbValue,
            amount: const Value(250),
            paymentMode: Value(bank.BankPaymentMode.upi.dbValue),
            referenceId: const Value('PURCHASE-001'),
            referenceType: const Value('PURCHASE'),
          ),
        );
    final repository = ExpenseRepository(db: db);
    final from = DateTime(now.year, now.month, now.day);
    final to =
        from.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
    final items = await repository.fetchExpenses(from: from, to: to);
    expect(items, hasLength(1));
    expect(items.single.amount, 250);
    expect(items.single.category, ExpenseCategory.purchasePayment);
    expect((await repository.computeSummary(from: from, to: to)).totalExpense,
        250);
  });
}
