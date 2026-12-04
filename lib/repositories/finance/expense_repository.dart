// =============================================================================
// FILE        : expense_repository.dart
// MODULE      : Expense Entry
// LAYER       : Repository / Data Access
// DESCRIPTION : Expense register projections and ledger writes. Purchase
//               payouts from Bank Book are included without reposting them.
// =============================================================================

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/transactions/domain/services/finance_transaction_numbering.dart';
import '../../models/finance/bank_book/bank_book_enums.dart' as bank;
import '../../models/finance/cash_book/cash_book_enums.dart';
import '../../models/finance/expense/expense_model.dart';
import '../../models/finance/expense/expense_summary_model.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';

class ExpenseRepository {
  final AppDatabase _db;
  ExpenseRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  Stream<List<({ExpenseCategory category, String label})>>
      watchCustomCategories() => _db
          .customSelect('''
        SELECT category, TRIM(custom_label) AS label
        FROM cash_transactions
        WHERE type = 'EXPENSE' AND is_voided = 0
          AND category IN ('OTHER_EXPENSE', 'OWNER_DRAWING')
          AND custom_label IS NOT NULL AND TRIM(custom_label) <> ''
        UNION
        SELECT 'PURCHASE_PAYMENT' AS category,
          UPPER(SUBSTR(f.metal_type, 1, 1)) ||
          LOWER(SUBSTR(f.metal_type, 2)) || ' Purchase' AS label
        FROM stock_funding_entries f
        JOIN cash_transactions c ON c.id = f.cash_transaction_id
        WHERE c.is_voided = 0
      ''', readsFrom: {
            _db.cashTransactions,
          })
          .watch()
          .map((rows) => rows
              .map((row) => (
                    category:
                        ExpenseCategory.fromDb(row.read<String>('category')),
                    label: row.read<String>('label'),
                  ))
              .toList(growable: false));

  // ── Currency formatter ────────────────────────────────────────────────────
  static final _fmt = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹ ',
    decimalDigits: 2,
  );
  static String _f(double v) => _fmt.format(v);

  // ==========================================================================
  // 1. WATCH EXPENSES — Live stream for a date range
  // ==========================================================================

  Stream<List<ExpenseModel>> watchExpenses({
    required DateTime from,
    required DateTime to,
  }) =>
      _expenseQuery(from, to)
          .watch()
          .map((rows) => rows.map(_rowToModel).toList(growable: false));

  // ==========================================================================
  // 2. FETCH EXPENSES — One-shot with optional category & search filter
  // ==========================================================================

  Future<List<ExpenseModel>> fetchExpenses({
    required DateTime from,
    required DateTime to,
    String? categoryDbValue, // null = all categories
    String? searchQuery,
  }) async {
    try {
      final rows = await _expenseQuery(from, to).get();
      var models = rows.map(_rowToModel).toList();
      if (categoryDbValue != null) {
        models = models
            .where((item) => item.categoryDbValue == categoryDbValue)
            .toList();
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        models = models.where((m) {
          return m.categoryLabel.toLowerCase().contains(q) ||
              (m.partyName?.toLowerCase().contains(q) ?? false) ||
              (m.description?.toLowerCase().contains(q) ?? false) ||
              (m.customLabel?.toLowerCase().contains(q) ?? false) ||
              (m.referenceId?.toLowerCase().contains(q) ?? false) ||
              m.expenseId.toLowerCase().contains(q);
        }).toList();
      }

      return models;
    } catch (e) {
      AppLogger.debug('❌ ExpenseRepository.fetchExpenses: $e');
      rethrow;
    }
  }

  // ==========================================================================
  // 3. COMPUTE SUMMARY — Aggregated stats for left panel
  // ==========================================================================

  Future<ExpenseSummaryModel> computeSummary({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final rows = (await _expenseQuery(from, to).get())
          .map(_rowToModel)
          .toList(growable: false);

      if (rows.isEmpty) return ExpenseSummaryModel.zero();

      double totalExpense = 0.0;
      double highestSingle = 0.0;
      final Map<String, double> byCategory = {};
      final Map<String, double> byMode = {};
      final Map<String, int> countCat = {};
      final Map<String, int> countMode = {};

      for (final row in rows) {
        totalExpense += row.amount;
        if (row.amount > highestSingle) highestSingle = row.amount;

        final category = row.categoryDbValue;
        final mode = row.paymentMode.dbValue;
        byCategory[category] = (byCategory[category] ?? 0) + row.amount;
        byMode[mode] = (byMode[mode] ?? 0) + row.amount;
        countCat[category] = (countCat[category] ?? 0) + 1;
        countMode[mode] = (countMode[mode] ?? 0) + 1;
      }

      // Daily average (days in range)
      final days = to.difference(from).inDays + 1;
      final dailyAvg = totalExpense / days.clamp(1, days);

      // Top category
      String topCatDb = '';
      double topCatAmt = 0.0;
      byCategory.forEach((k, v) {
        if (v > topCatAmt) {
          topCatAmt = v;
          topCatDb = k;
        }
      });
      final topLabel = topCatDb.isNotEmpty
          ? ExpenseCategory.fromDb(topCatDb).displayLabel
          : '—';

      // Category breakdown list
      final catBreakdown = byCategory.entries.map((e) {
        final cat = ExpenseCategory.fromDb(e.key);
        final pct = totalExpense > 0 ? (e.value / totalExpense) * 100 : 0.0;
        return ExpenseCategoryBreakdown(
          categoryDbValue: e.key,
          label: cat.displayLabel,
          amount: e.value,
          amountFormatted: _f(e.value),
          percentage: pct,
          count: countCat[e.key] ?? 0,
        );
      }).toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

      // Payment mode breakdown list
      final modeBreakdown = byMode.entries.map((e) {
        final mode = PaymentMode.fromDb(e.key);
        return ExpensePaymentBreakdown(
          paymentModeLabel: mode.displayLabel,
          amount: e.value,
          amountFormatted: _f(e.value),
          count: countMode[e.key] ?? 0,
        );
      }).toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

      return ExpenseSummaryModel(
        totalExpense: totalExpense,
        totalExpenseFormatted: _f(totalExpense),
        dailyAverage: dailyAvg,
        dailyAverageFormatted: _f(dailyAvg),
        totalCount: rows.length,
        highestSingleExpense: highestSingle,
        highestSingleFormatted: _f(highestSingle),
        topCategoryLabel: topLabel,
        topCategoryAmount: topCatAmt,
        topCategoryFormatted: _f(topCatAmt),
        categoryBreakdown: catBreakdown,
        paymentBreakdown: modeBreakdown,
      );
    } catch (e) {
      AppLogger.debug('❌ ExpenseRepository.computeSummary: $e');
      rethrow;
    }
  }

  // ==========================================================================
  // 4. SAVE EXPENSE — Inserts into CashTransactions as EXPENSE type
  // ==========================================================================

  Future<bool> saveExpense({
    required ExpenseCategory category,
    required double amount,
    required PaymentMode paymentMode,
    int? bankAccountId,
    required DateTime expenseDate,
    String? customLabel,
    String? description,
    String? partyName,
  }) async {
    if (!amount.isFinite ||
        amount <= 0 ||
        (amount * 100 - (amount * 100).round()).abs() > 0.000001) {
      return false;
    }
    if (paymentMode != PaymentMode.cash && bankAccountId == null) return false;
    try {
      await _db.transaction(() async {
        if (bankAccountId != null) {
          final account = await (_db.select(_db.bankAccounts)
                ..where((row) =>
                    row.id.equals(bankAccountId) & row.isActive.equals(true)))
              .getSingleOrNull();
          if (account == null) {
            throw StateError('Select an active bank account.');
          }
        }
        final expenseId = await _generateExpenseId();
        await _db.into(_db.cashTransactions).insert(
              CashTransactionsCompanion.insert(
                txnId: expenseId,
                txnDate: expenseDate,
                type: CashTransactionType.expense.dbValue,
                category: category.dbValue,
                amount: Value(amount),
                paymentMode: Value(paymentMode.dbValue),
                customLabel: Value(customLabel),
                description: Value(description),
                partyName: Value(partyName),
                referenceId: paymentMode == PaymentMode.cash
                    ? const Value.absent()
                    : Value(expenseId),
                referenceType: Value(
                    paymentMode == PaymentMode.cash ? 'MANUAL' : 'EXPENSE'),
                isAutoGenerated: const Value(false),
                isVoided: const Value(false),
              ),
            );
        if (paymentMode != PaymentMode.cash) {
          final bankId =
              await FinanceTransactionNumbering(_db).nextBankTransactionId();
          await _db.into(_db.bankTransactions).insert(
                BankTransactionsCompanion.insert(
                  txnId: bankId,
                  accountId: Value(bankAccountId),
                  txnDate: expenseDate,
                  type: bank.BankTransactionType.debit.dbValue,
                  category: _bankCategory(category).dbValue,
                  amount: Value(amount),
                  paymentMode: Value(_bankMode(paymentMode).dbValue),
                  description: Value(description),
                  partyName: Value(partyName),
                  referenceId: Value(expenseId),
                  referenceType: const Value('EXPENSE'),
                  isAutoGenerated: const Value(true),
                ),
              );
        }
      });
      return true;
    } catch (e) {
      AppLogger.debug('❌ ExpenseRepository.saveExpense: $e');
      return false;
    }
  }

  // ==========================================================================
  // 5. VOID EXPENSE — Soft delete (never hard-delete financial records)
  // ==========================================================================

  Future<bool> voidExpense(int id, String reason) async {
    if (reason.trim().isEmpty) return false;
    try {
      return await _db.transaction(() async {
        final expense = await (_db.select(_db.cashTransactions)
              ..where((row) => row.id.equals(id)))
            .getSingleOrNull();
        if (expense == null ||
            expense.type != CashTransactionType.expense.dbValue ||
            expense.isVoided ||
            expense.isAutoGenerated) {
          return false;
        }
        final now = DateTime.now();
        await (_db.update(_db.cashTransactions)
              ..where((row) => row.id.equals(id)))
            .write(CashTransactionsCompanion(
          isVoided: const Value(true),
          voidReason: Value(reason.trim()),
          updatedAt: Value(now),
        ));
        if (expense.referenceType == 'EXPENSE' ||
            expense.referenceType == 'STOCK_FUNDING') {
          final bankReference = expense.referenceType == 'STOCK_FUNDING'
              ? expense.txnId
              : expense.referenceId;
          if (bankReference == null) return true;
          await (_db.update(_db.bankTransactions)
                ..where((row) =>
                    row.referenceType.equals(expense.referenceType!) &
                    row.referenceId.equals(bankReference)))
              .write(BankTransactionsCompanion(
            isVoided: const Value(true),
            voidReason: Value(reason.trim()),
            updatedAt: Value(now),
          ));
        }
        return true;
      });
    } catch (e) {
      AppLogger.debug('❌ ExpenseRepository.voidExpense: $e');
      return false;
    }
  }

  // ==========================================================================
  // 6. WATCH TODAY'S TOTAL — For dashboard integration
  // ==========================================================================

  Stream<double> watchTodayTotal() {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd = DateTime(now.year, now.month, now.day + 1)
        .subtract(const Duration(microseconds: 1));

    return (_db.select(_db.cashTransactions)
          ..where((t) => t.isVoided.equals(false))
          ..where((t) => t.type.equals(CashTransactionType.expense.dbValue))
          ..where((t) => t.txnDate.isBiggerOrEqualValue(dayStart))
          ..where((t) => t.txnDate.isSmallerOrEqualValue(dayEnd)))
        .watch()
        .map((rows) => rows.fold(0.0, (sum, r) => sum + r.amount));
  }

  // ==========================================================================
  // PRIVATE HELPERS
  // ==========================================================================

  Selectable<QueryRow> _expenseQuery(DateTime from, DateTime to) =>
      _db.customSelect('''
        SELECT c.id, c.txn_id, c.txn_date, c.category, c.amount,
               c.payment_mode, c.custom_label, c.description, c.party_name,
               c.reference_id, c.is_auto_generated,
               funding.metal_type AS funding_metal
        FROM cash_transactions c
        LEFT JOIN stock_funding_entries funding
          ON funding.cash_transaction_id = c.id
        WHERE c.is_voided = 0 AND c.type = 'EXPENSE'
          AND c.txn_date >= ? AND c.txn_date <= ?
        UNION ALL
        SELECT -b.id AS id, b.txn_id, b.txn_date, b.category, b.amount,
               CASE WHEN b.payment_mode IN ('BANK', 'NEFT', 'RTGS', 'IMPS')
                    THEN 'BANK' ELSE b.payment_mode END AS payment_mode,
               NULL AS custom_label, b.description, b.party_name,
               b.reference_id, 1 AS is_auto_generated,
               NULL AS funding_metal
        FROM bank_transactions b
        WHERE b.is_voided = 0 AND b.type = 'DEBIT'
          AND b.category = 'PURCHASE_PAYMENT'
          AND b.reference_type = 'PURCHASE'
          AND b.txn_date >= ? AND b.txn_date <= ?
        ORDER BY txn_date DESC
      ''', variables: [
        Variable.withDateTime(from),
        Variable.withDateTime(to),
        Variable.withDateTime(from),
        Variable.withDateTime(to),
      ], readsFrom: {
        _db.cashTransactions,
        _db.bankTransactions
      });

  Future<String> _generateExpenseId() async {
    return FinanceTransactionNumbering(_db).nextExpenseTransactionId();
  }

  static bank.BankPaymentMode _bankMode(PaymentMode mode) => switch (mode) {
        PaymentMode.upi => bank.BankPaymentMode.upi,
        PaymentMode.card => bank.BankPaymentMode.card,
        PaymentMode.bank => bank.BankPaymentMode.neft,
        PaymentMode.cheque => bank.BankPaymentMode.cheque,
        PaymentMode.cash => throw ArgumentError('Cash does not use Bank Book'),
      };

  static bank.BankDebitCategory _bankCategory(ExpenseCategory category) =>
      switch (category) {
        ExpenseCategory.shopRent => bank.BankDebitCategory.shopRent,
        ExpenseCategory.staffSalary => bank.BankDebitCategory.staffSalary,
        ExpenseCategory.electricity => bank.BankDebitCategory.electricity,
        ExpenseCategory.purchasePayment =>
          bank.BankDebitCategory.purchasePayment,
        ExpenseCategory.maintenance => bank.BankDebitCategory.maintenance,
        ExpenseCategory.advertising => bank.BankDebitCategory.advertising,
        ExpenseCategory.transport => bank.BankDebitCategory.transport,
        ExpenseCategory.bankCharges => bank.BankDebitCategory.bankCharges,
        ExpenseCategory.girviGiven => bank.BankDebitCategory.girviGiven,
        ExpenseCategory.governmentFees => bank.BankDebitCategory.gstPayment,
        ExpenseCategory.ownerDrawing ||
        ExpenseCategory.personalHousehold ||
        ExpenseCategory.personalFamily ||
        ExpenseCategory.personalMedical ||
        ExpenseCategory.personalEducation ||
        ExpenseCategory.personalTravel =>
          bank.BankDebitCategory.ownerDrawing,
        ExpenseCategory.miscExpense ||
        ExpenseCategory.otherExpense =>
          bank.BankDebitCategory.miscDebit,
      };

  ExpenseModel _rowToModel(QueryRow row) {
    final category = row.read<String>('category');
    final customLabel = row.readNullable<String>('custom_label');
    final fundingMetal = row.readNullable<String>('funding_metal');
    final cat = ExpenseCategory.fromDb(category);
    final categoryLabel = fundingMetal != null
        ? '${fundingMetal[0]}${fundingMetal.substring(1).toLowerCase()} Purchase'
        : cat.requiresCustomLabel &&
                customLabel != null &&
                customLabel.isNotEmpty
            ? customLabel
            : cat.displayLabel;

    return ExpenseModel(
      id: row.read<int>('id'),
      expenseId: row.read<String>('txn_id'),
      expenseDate: row.read<DateTime>('txn_date'),
      category: cat,
      categoryLabel: categoryLabel,
      amount: row.read<double>('amount'),
      amountFormatted: _f(row.read<double>('amount')),
      paymentMode: PaymentMode.fromDb(row.read<String>('payment_mode')),
      customLabel: customLabel,
      description: row.readNullable<String>('description'),
      partyName: row.readNullable<String>('party_name'),
      referenceId: row.readNullable<String>('reference_id'),
      isVoided: false,
      isAutoGenerated: row.read<int>('is_auto_generated') != 0,
    );
  }
}
