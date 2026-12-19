// =============================================================================
// FILE        : bank_book_repository.dart
// MODULE      : Finance & Ledgers / Bank Book
// LAYER       : Repository / Data Access
// DESCRIPTION : All database operations for the Bank Book module.
//               — CRUD for bank accounts
//               — Fetch / watch transactions with date-range + filters
//               — Compute summary aggregates (opening + closing balance)
//               — Auto-sync UPI/Card/NEFT payments from POS bills
//               — Cheque management (update status)
//               — Reconciliation marking
//               — Sequential BTXN ID generation
//               — NEVER exposes Drift types to caller
//
// CA ALIGNMENT:
//   Closing Balance = Opening Balance + Sum(Credits) - Sum(Debits)
//   Only non-voided transactions are included in balance calculation
// =============================================================================

import 'package:drift/drift.dart';
import 'package:lotus_erp/core/domain/money.dart';
import 'package:intl/intl.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/transactions/domain/services/finance_transaction_numbering.dart';
import '../../models/finance/bank_book/bank_book_enums.dart';
import '../../models/finance/bank_book/bank_account_model.dart';
import '../../models/finance/bank_book/bank_book_summary_model.dart';
import '../../models/finance/ledger_source_label.dart';
import '../reports/day_book_money_repository.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';

class UnassignedBankMovement {
  const UnassignedBankMovement({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.paymentMode,
    required this.sourceLabel,
    this.partyName,
    this.referenceId,
    this.referenceType,
  });

  final int id;
  final DateTime date;
  final String type;
  final double amount;
  final String paymentMode;
  final String sourceLabel;
  final String? partyName;
  final String? referenceId;
  final String? referenceType;
}

class BankBookRepository {
  final AppDatabase _db;

  BankBookRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  // ── Currency Formatter ────────────────────────────────────────────────────

  static final _currencyFmt = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹ ',
    decimalDigits: 2,
  );

  static String _fmt(double v) => _currencyFmt.format(v);

  Stream<List<UnassignedBankMovement>> watchUnassignedMovements() => (_db
          .select(_db.bankTransactions)
        ..where((row) => row.accountId.isNull() & row.isVoided.equals(false))
        ..orderBy([(row) => OrderingTerm.desc(row.txnDate)]))
      .watch()
      .map((rows) => rows
          .map((row) => UnassignedBankMovement(
                id: row.id,
                date: row.txnDate,
                type: row.type,
                amount: row.amount,
                paymentMode: row.paymentMode,
                sourceLabel: LedgerSourceLabel.resolve(
                  referenceType: row.referenceType,
                  category: row.category,
                  categoryLabel: row.type == 'CREDIT'
                      ? BankCreditCategory.fromDb(row.category).displayLabel
                      : BankDebitCategory.fromDb(row.category).displayLabel,
                  isCredit: row.type == 'CREDIT',
                ),
                partyName: row.partyName,
                referenceId: row.referenceId,
                referenceType: row.referenceType,
              ))
          .toList(growable: false));

  Future<void> assignUnassignedMovement({
    required int transactionId,
    required int accountId,
  }) =>
      _db.transaction(() async {
        final account = await (_db.select(_db.bankAccounts)
              ..where((row) =>
                  row.id.equals(accountId) & row.isActive.equals(true)))
            .getSingleOrNull();
        if (account == null) throw StateError('Select an active bank account.');
        final updated = await (_db.update(_db.bankTransactions)
              ..where((row) =>
                  row.id.equals(transactionId) &
                  row.accountId.isNull() &
                  row.isVoided.equals(false)))
            .write(BankTransactionsCompanion(
          accountId: Value(accountId),
          reconciliationNote: Value(
              'Account assigned after source review on ${DateTime.now().toIso8601String()}'),
        ));
        if (updated != 1) {
          throw StateError('This movement is already assigned or unavailable.');
        }
      });

  Future<({double credits, double debits, int unreconciled})>
      portfolioMovement({
    required DateTime from,
    required DateTime to,
  }) async {
    final row = await _db.customSelect(
      '''SELECT
           COALESCE(SUM(CASE WHEN t.type = 'CREDIT' THEN CAST(ROUND(t.amount*100) AS INTEGER) ELSE 0 END), 0)/100.0 AS credits,
           COALESCE(SUM(CASE WHEN t.type = 'DEBIT' THEN CAST(ROUND(t.amount*100) AS INTEGER) ELSE 0 END), 0)/100.0 AS debits,
           COUNT(CASE WHEN t.is_reconciled = 0 THEN 1 END) AS unreconciled
         FROM bank_transactions t
         JOIN bank_accounts a ON a.id = t.account_id
         WHERE a.is_active = 1 AND t.is_voided = 0
           AND t.txn_date >= ? AND t.txn_date <= ?''',
      variables: [Variable.withDateTime(from), Variable.withDateTime(to)],
      readsFrom: {_db.bankTransactions, _db.bankAccounts},
    ).getSingle();
    return (
      credits: row.read<double>('credits'),
      debits: row.read<double>('debits'),
      unreconciled: row.read<int>('unreconciled'),
    );
  }

  Future<Map<int, ({double credits, double debits})>> accountPeriodMovements({
    required DateTime from,
    required DateTime to,
  }) async {
    final rows = await _db.customSelect(
      '''SELECT t.account_id AS account_id,
           COALESCE(SUM(CASE WHEN t.type = 'CREDIT' THEN CAST(ROUND(t.amount*100) AS INTEGER) ELSE 0 END), 0)/100.0 AS credits,
           COALESCE(SUM(CASE WHEN t.type = 'DEBIT' THEN CAST(ROUND(t.amount*100) AS INTEGER) ELSE 0 END), 0)/100.0 AS debits
         FROM bank_transactions t
         JOIN bank_accounts a ON a.id = t.account_id
         WHERE a.is_active = 1 AND t.is_voided = 0
           AND t.txn_date >= ? AND t.txn_date <= ?
         GROUP BY t.account_id''',
      variables: [Variable.withDateTime(from), Variable.withDateTime(to)],
      readsFrom: {_db.bankTransactions, _db.bankAccounts},
    ).get();
    return {
      for (final row in rows)
        row.read<int>('account_id'): (
          credits: row.read<double>('credits'),
          debits: row.read<double>('debits'),
        ),
    };
  }

  Future<double> cashBalanceAt(DateTime exclusiveEnd) =>
      DayBookMoneyRepository(_db).fetchOpeningCash(exclusiveEnd);

  Stream<void> watchCashBalanceChanges() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.cashTransactions, _db.shopProfiles},
      )
      .watch()
      .map((_) {});

  Stream<void> watchPortfolioBalanceChanges() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.bankAccounts, _db.bankTransactions},
      )
      .watch()
      .map((_) {});

  Future<double> unassignedBalanceAt(DateTime exclusiveEnd) async {
    final row = await _db.customSelect(
      '''SELECT COALESCE(SUM(CASE type WHEN 'CREDIT' THEN CAST(ROUND(amount*100) AS INTEGER)
                 WHEN 'DEBIT' THEN -CAST(ROUND(amount*100) AS INTEGER) ELSE 0 END), 0) / 100.0 AS balance
         FROM bank_transactions
         WHERE account_id IS NULL AND is_voided = 0 AND txn_date < ?''',
      variables: [Variable.withDateTime(exclusiveEnd)],
      readsFrom: {_db.bankTransactions},
    ).getSingle();
    return row.read<double>('balance');
  }

  Future<
          ({
            BankBookSummaryModel summary,
            Map<int, BankBookSummaryModel> accounts
          })>
      portfolioSummary({required DateTime from, required DateTime to}) async {
    final accounts = await fetchAccounts();
    final summaries = await Future.wait([
      for (final account in accounts)
        computeSummary(accountId: account.id, from: from, to: to),
    ]);
    final byAccount = <int, BankBookSummaryModel>{
      for (var i = 0; i < accounts.length; i++) accounts[i].id: summaries[i],
    };
    double sum(double Function(BankBookSummaryModel) value) =>
        Money.sum(summaries.map(value));
    int count(int Function(BankBookSummaryModel) value) =>
        summaries.fold(0, (total, item) => total + value(item));
    List<BankCategoryBreakdownItem> combine(
        List<BankCategoryBreakdownItem> Function(BankBookSummaryModel) items,
        BankTransactionType type,
        double total) {
      final values = <String, double>{};
      final counts = <String, int>{};
      for (final summary in summaries) {
        for (final item in items(summary)) {
          values.update(item.categoryDbValue, (v) => v + item.amount,
              ifAbsent: () => item.amount);
          counts.update(item.categoryDbValue, (v) => v + item.count,
              ifAbsent: () => item.count);
        }
      }
      return _buildBreakdown(values, counts, type, total);
    }

    final credits = sum((item) => item.totalCredit);
    final debits = sum((item) => item.totalDebit);
    final opening = sum((item) => item.openingBalance);
    final adjustment = sum((item) => item.openingAdjustment);
    final cheques = ChequeSummary(
      totalIssued: count((item) => item.chequeSummary.totalIssued),
      totalCleared: count((item) => item.chequeSummary.totalCleared),
      totalBounced: count((item) => item.chequeSummary.totalBounced),
      totalPending: count((item) => item.chequeSummary.totalPending),
      pendingAmount: sum((item) => item.chequeSummary.pendingAmount),
      pendingAmountFormatted:
          _fmt(sum((item) => item.chequeSummary.pendingAmount)),
    );
    return (
      summary: BankBookSummaryModel(
        openingBalance: opening,
        openingAdjustment: adjustment,
        totalCredit: credits,
        totalDebit: debits,
        closingBalance: Money.sum([opening, adjustment, credits, -debits]),
        netFlow: Money.sum([credits, -debits]),
        openingBalanceStr: _fmt(opening),
        totalCreditStr: _fmt(credits),
        totalDebitStr: _fmt(debits),
        closingBalanceStr:
            _fmt(Money.sum([opening, adjustment, credits, -debits])),
        netFlowStr: _fmt((credits - debits).abs()),
        creditBreakdown: combine((item) => item.creditBreakdown,
            BankTransactionType.credit, credits),
        debitBreakdown: combine(
            (item) => item.debitBreakdown, BankTransactionType.debit, debits),
        totalTransactions: count((item) => item.totalTransactions),
        creditCount: count((item) => item.creditCount),
        debitCount: count((item) => item.debitCount),
        reconciledCount: count((item) => item.reconciledCount),
        unreconciledCount: count((item) => item.unreconciledCount),
        chequeSummary: cheques,
      ),
      accounts: byAccount,
    );
  }

  // ==========================================================================
  // 1. BANK ACCOUNTS — CRUD
  // ==========================================================================

  /// Fetch all active bank accounts with computed balances
  Future<List<BankAccountModel>> fetchAccounts({bool activeOnly = true}) async {
    try {
      var query = _db.select(_db.bankAccounts);
      if (activeOnly) {
        query = query..where((t) => t.isActive.equals(true));
      }
      query = query
        ..orderBy([
          (t) => OrderingTerm.desc(t.isPrimary),
          (t) => OrderingTerm.asc(t.accountName),
        ]);

      final rows = await query.get();
      final movements = await _accountMovements();
      return rows.map((row) {
        final movement = movements[row.id] ?? 0.0;
        return _rowToAccountModel(
            row, Money.sum([row.openingBalance, movement]));
      }).toList(growable: false);
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.fetchAccounts: $e');
      rethrow;
    }
  }

  /// Watch all active accounts — live stream
  Stream<List<BankAccountModel>> watchAccounts() {
    return _db
        .customSelect(
          '''SELECT a.id FROM bank_accounts a
         LEFT JOIN bank_transactions t ON t.account_id = a.id
         WHERE a.is_active = 1 GROUP BY a.id''',
          readsFrom: {_db.bankAccounts, _db.bankTransactions},
        )
        .watch()
        .asyncMap((_) => fetchAccounts());
  }

  /// Save new bank account — returns id
  Future<int?> saveAccount({
    required String accountName,
    required String bankName,
    required String accountNumber,
    required BankAccountType accountType,
    String? holderName,
    String? ifscCode,
    String? branchName,
    String? upiId,
    double openingBalance = 0.0,
    bool isPrimary = false,
    String? colorHex,
  }) async {
    try {
      final id = await _db.into(_db.bankAccounts).insert(
            BankAccountsCompanion.insert(
              accountName: accountName,
              bankName: bankName,
              accountNumber: accountNumber,
              accountType:
                  Value(accountType.dbValue), // ✅ FIX: Wrapped in Value()
              holderName: Value(holderName),
              ifscCode: Value(ifscCode),
              branchName: Value(branchName),
              upiId: Value(upiId),
              openingBalance: Value(openingBalance),
              isPrimary: Value(isPrimary),
              isActive: const Value(true),
              colorHex: Value(colorHex),
              activeSince: Value(DateTime.now()),
            ),
          );
      return id;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.saveAccount: $e');
      return null;
    }
  }

  /// Update opening balance for an account
  Future<bool> updateOpeningBalance(int accountId, double amount) async {
    try {
      await (_db.update(_db.bankAccounts)..where((t) => t.id.equals(accountId)))
          .write(BankAccountsCompanion(openingBalance: Value(amount)));
      return true;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.updateOpeningBalance: $e');
      return false;
    }
  }

  /// Set primary account (unset others first)
  Future<void> setPrimaryAccount(int accountId) async {
    try {
      await (_db.update(_db.bankAccounts))
          .write(const BankAccountsCompanion(isPrimary: Value(false)));
      await (_db.update(_db.bankAccounts)..where((t) => t.id.equals(accountId)))
          .write(const BankAccountsCompanion(isPrimary: Value(true)));
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.setPrimaryAccount: $e');
    }
  }

  // ==========================================================================
  // 2. TRANSACTIONS — FETCH
  // ==========================================================================

  /// Fetch transactions for a given account and date range
  Future<List<BankTransactionModel>> fetchTransactions({
    required int accountId,
    required DateTime from,
    required DateTime to,
    BankBookFilter filter = BankBookFilter.all,
    String? searchQuery,
  }) async {
    try {
      var query = _db.select(_db.bankTransactions)
        ..where((t) => t.isVoided.equals(false))
        ..where((t) => t.accountId.equals(accountId))
        ..where((t) => t.txnDate.isBiggerOrEqualValue(from))
        ..where((t) => t.txnDate.isSmallerOrEqualValue(to))
        ..orderBy([(t) => OrderingTerm.desc(t.txnDate)]);

      if (filter == BankBookFilter.creditOnly) {
        query = query
          ..where((t) => t.type.equals(BankTransactionType.credit.dbValue));
      } else if (filter == BankBookFilter.debitOnly) {
        query = query
          ..where((t) => t.type.equals(BankTransactionType.debit.dbValue));
      } else if (filter == BankBookFilter.chequeOnly) {
        query = query
          ..where((t) => t.paymentMode.equals(BankPaymentMode.cheque.dbValue));
      } else if (filter == BankBookFilter.pendingReconciliation) {
        query = query..where((t) => t.isReconciled.equals(false));
      }

      final rows = await query.get();
      final accountName = await _getAccountName(accountId);
      var models = rows.map((r) => _rowToTxnModel(r, accountName)).toList();

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        models = models.where((m) {
          return m.categoryLabel.toLowerCase().contains(q) ||
              (m.partyName?.toLowerCase().contains(q) ?? false) ||
              (m.description?.toLowerCase().contains(q) ?? false) ||
              m.txnId.toLowerCase().contains(q) ||
              (m.chequeNumber?.toLowerCase().contains(q) ?? false);
        }).toList();
      }

      return models;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.fetchTransactions: $e');
      rethrow;
    }
  }

  /// Watch transactions — live stream for real-time updates
  Stream<List<BankTransactionModel>> watchTransactions({
    required int accountId,
    required DateTime from,
    required DateTime to,
  }) {
    return (_db.select(_db.bankTransactions)
          ..where((t) => t.isVoided.equals(false))
          ..where((t) => t.accountId.equals(accountId))
          ..where((t) => t.txnDate.isBiggerOrEqualValue(from))
          ..where((t) => t.txnDate.isSmallerOrEqualValue(to))
          ..orderBy([(t) => OrderingTerm.desc(t.txnDate)]))
        .watch()
        .asyncMap((rows) async {
      final accountName = await _getAccountName(accountId);
      return rows.map((r) => _rowToTxnModel(r, accountName)).toList();
    });
  }

  Stream<List<BankTransactionModel>> watchPortfolioTransactions({
    required DateTime from,
    required DateTime to,
  }) =>
      (_db.select(_db.bankTransactions).join([
        innerJoin(_db.bankAccounts,
            _db.bankAccounts.id.equalsExp(_db.bankTransactions.accountId)),
      ])
            ..where(_db.bankAccounts.isActive.equals(true) &
                _db.bankTransactions.isVoided.equals(false) &
                _db.bankTransactions.txnDate.isBiggerOrEqualValue(from) &
                _db.bankTransactions.txnDate.isSmallerOrEqualValue(to))
            ..orderBy([OrderingTerm.desc(_db.bankTransactions.txnDate)]))
          .watch()
          .map((rows) => [
                for (final row in rows)
                  _rowToTxnModel(row.readTable(_db.bankTransactions),
                      row.readTable(_db.bankAccounts).accountName),
              ]);

  // ==========================================================================
  // 3. COMPUTE SUMMARY
  // ==========================================================================

  Future<BankBookSummaryModel> computeSummary({
    required int accountId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      // Get account for opening balance
      final account = await (_db.select(_db.bankAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();

      if (account == null) {
        throw StateError('Bank account is unavailable.');
      }
      final activeDate = DateTime(account.activeSince.year,
          account.activeSince.month, account.activeSince.day);
      final prior = await _db.customSelect(
        '''SELECT COALESCE(SUM(CASE WHEN type = 'CREDIT' THEN CAST(ROUND(amount*100) AS INTEGER)
               WHEN type = 'DEBIT' THEN -CAST(ROUND(amount*100) AS INTEGER) ELSE 0 END), 0) / 100.0 AS movement
           FROM bank_transactions
           WHERE account_id = ? AND is_voided = 0 AND txn_date < ?''',
        variables: [Variable.withInt(accountId), Variable.withDateTime(from)],
        readsFrom: {_db.bankTransactions},
      ).getSingle();
      final openingBalance = Money.sum([
        activeDate.isAfter(from) ? 0.0 : account.openingBalance,
        prior.read<double>('movement')
      ]);
      final openingAdjustment =
          activeDate.isAfter(from) && !activeDate.isAfter(to)
              ? account.openingBalance
              : 0.0;

      // All non-voided transactions in range
      final rows = await (_db.select(_db.bankTransactions)
            ..where((t) => t.isVoided.equals(false))
            ..where((t) => t.accountId.equals(accountId))
            ..where((t) => t.txnDate.isBiggerOrEqualValue(from))
            ..where((t) => t.txnDate.isSmallerOrEqualValue(to)))
          .get();

      double totalCredit = 0;
      double totalDebit = 0;
      int creditCount = 0;
      int debitCount = 0;
      int reconciledCount = 0;
      int unreconciledCount = 0;

      final Map<String, double> creditByCategory = {};
      final Map<String, int> creditCountByCategory = {};
      final Map<String, double> debitByCategory = {};
      final Map<String, int> debitCountByCategory = {};

      // Cheque tracking
      int totalIssued = 0;
      int totalCleared = 0;
      int totalBounced = 0;
      double pendingAmount = 0;

      for (final row in rows) {
        if (row.type == BankTransactionType.credit.dbValue) {
          totalCredit = Money.sum([totalCredit, row.amount]);
          creditCount++;
          creditByCategory[row.category] =
              Money.sum([creditByCategory[row.category] ?? 0, row.amount]);
          creditCountByCategory[row.category] =
              (creditCountByCategory[row.category] ?? 0) + 1;
        } else {
          totalDebit = Money.sum([totalDebit, row.amount]);
          debitCount++;
          debitByCategory[row.category] =
              Money.sum([debitByCategory[row.category] ?? 0, row.amount]);
          debitCountByCategory[row.category] =
              (debitCountByCategory[row.category] ?? 0) + 1;
        }

        if (row.isReconciled) {
          reconciledCount++;
        } else {
          unreconciledCount++;
        }

        // Cheque summary
        if (row.paymentMode == BankPaymentMode.cheque.dbValue) {
          totalIssued++;
          final status = row.chequeStatus;
          if (status == ChequeStatus.cleared.dbValue) totalCleared++;
          if (status == ChequeStatus.bounced.dbValue) totalBounced++;
          if (status != ChequeStatus.cleared.dbValue &&
              status != ChequeStatus.bounced.dbValue) {
            pendingAmount = Money.sum([pendingAmount, row.amount]);
          }
        }
      }

      final closingBalance = Money.sum(
          [openingBalance, openingAdjustment, totalCredit, -totalDebit]);
      final netFlow = Money.sum([totalCredit, -totalDebit]);
      final pendingCheques = totalIssued - totalCleared - totalBounced;

      final creditBreakdown = _buildBreakdown(creditByCategory,
          creditCountByCategory, BankTransactionType.credit, totalCredit);
      final debitBreakdown = _buildBreakdown(debitByCategory,
          debitCountByCategory, BankTransactionType.debit, totalDebit);

      return BankBookSummaryModel(
        openingBalance: openingBalance,
        openingAdjustment: openingAdjustment,
        totalCredit: totalCredit,
        totalDebit: totalDebit,
        closingBalance: closingBalance,
        netFlow: netFlow,
        openingBalanceStr: _fmt(openingBalance),
        totalCreditStr: _fmt(totalCredit),
        totalDebitStr: _fmt(totalDebit),
        closingBalanceStr: _fmt(closingBalance),
        netFlowStr: _fmt(netFlow.abs()),
        creditBreakdown: creditBreakdown,
        debitBreakdown: debitBreakdown,
        totalTransactions: rows.length,
        creditCount: creditCount,
        debitCount: debitCount,
        reconciledCount: reconciledCount,
        unreconciledCount: unreconciledCount,
        chequeSummary: ChequeSummary(
          totalIssued: totalIssued,
          totalCleared: totalCleared,
          totalBounced: totalBounced,
          totalPending: pendingCheques,
          pendingAmount: pendingAmount,
          pendingAmountFormatted: _fmt(pendingAmount),
        ),
      );
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.computeSummary: $e');
      rethrow;
    }
  }

  // ==========================================================================
  // 4. SAVE MANUAL TRANSACTION
  // ==========================================================================

  Future<bool> saveTransaction({
    required int accountId,
    required BankTransactionType type,
    required String categoryDbValue,
    required double amount,
    required BankPaymentMode paymentMode,
    required DateTime txnDate,
    DateTime? valueDate,
    String? chequeNumber,
    ChequeStatus? chequeStatus,
    DateTime? chequeDate,
    String? description,
    String? partyName,
    String? referenceId,
    String? referenceType,
  }) async {
    if (!amount.isFinite ||
        amount <= 0 ||
        (amount * 100 - (amount * 100).round()).abs() > 0.000001) {
      return false;
    }
    try {
      await _db.transaction(() async {
        final account = await (_db.select(_db.bankAccounts)
              ..where((row) =>
                  row.id.equals(accountId) & row.isActive.equals(true)))
            .getSingleOrNull();
        if (account == null) throw StateError('Bank account is inactive.');
        final txnId = await _generateTxnId();
        final finalChequeStatus = paymentMode == BankPaymentMode.cheque
            ? (chequeStatus ?? ChequeStatus.issued).dbValue
            : null;
        await _db.into(_db.bankTransactions).insert(
              BankTransactionsCompanion.insert(
                txnId: txnId,
                accountId: Value(accountId),
                txnDate: txnDate,
                type: type.dbValue,
                category: categoryDbValue,
                amount: Value(amount),
                paymentMode: Value(paymentMode.dbValue),
                valueDate: Value(valueDate),
                chequeNumber: Value(chequeNumber),
                chequeStatus: Value(finalChequeStatus),
                chequeDate: Value(chequeDate),
                description: Value(description),
                partyName: Value(partyName),
                referenceId: Value(referenceId),
                referenceType: Value(referenceType ?? 'MANUAL'),
                isAutoGenerated: const Value(false),
                isVoided: const Value(false),
              ),
            );
      });
      return true;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.saveTransaction: $e');
      return false;
    }
  }

  // ==========================================================================
  // 5. AUTO-SYNC FROM POS BILLS (UPI / Card / Bank payments)
  // ==========================================================================

  Future<int> syncBillsToBank({
    required int accountId,
    required DateTime date,
  }) async {
    return _db.transaction(() async {
      final account = await (_db.select(_db.bankAccounts)
            ..where(
                (row) => row.id.equals(accountId) & row.isActive.equals(true)))
          .getSingleOrNull();
      if (account == null) throw StateError('Select an active bank account.');
      var synced = 0;
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final bills = await (_db.select(_db.bills)
            ..where((t) => t.billDate.isBiggerOrEqualValue(dayStart))
            ..where((t) => t.billDate.isSmallerOrEqualValue(dayEnd))
            ..where((t) => t.status.equals('ACTIVE')))
          .get();

      for (final bill in bills) {
        for (final payment in <(String, double)>[
          ('UPI', bill.upiPaid),
          ('CARD', bill.cardPaid),
        ]) {
          final (mode, amount) = payment;
          if (amount <= 0) continue;
          final reference = '${bill.billNo}#$mode';
          final legacyBankEntry = await (_db.select(_db.bankTransactions)
                ..where((t) =>
                    t.referenceType.equals('BILL') &
                    t.referenceId.equals(bill.billNo) &
                    t.isVoided.equals(false)))
              .get();
          final bankEntry = await (_db.select(_db.bankTransactions)
                ..where((t) =>
                    t.referenceType.equals('BILL') &
                    t.referenceId.equals(reference)))
              .getSingleOrNull();
          final legacyEntry = await (_db.select(_db.cashTransactions)
                ..where((t) =>
                    t.referenceType.equals('BILL') &
                    t.referenceId.equals(reference)))
              .getSingleOrNull();
          if (bankEntry != null) {
            if (!bankEntry.isVoided && bankEntry.accountId == null) {
              await (_db.update(_db.bankTransactions)
                    ..where((row) => row.id.equals(bankEntry.id)))
                  .write(BankTransactionsCompanion(
                accountId: Value(accountId),
              ));
              synced++;
            }
            continue;
          }
          if (legacyBankEntry.isNotEmpty) {
            final hasConflictingEntry = legacyBankEntry.any((row) =>
                !((row.paymentMode == 'UPI' &&
                        (row.amount - bill.upiPaid).abs() < 0.005) ||
                    (row.paymentMode == 'CARD' &&
                        (row.amount - bill.cardPaid).abs() < 0.005)));
            if (hasConflictingEntry) {
              throw StateError(
                  'Bill ${bill.billNo} has an unsplit legacy bank receipt. Review it before reconciliation.');
            }
            final matched = legacyBankEntry.any((row) =>
                row.paymentMode == mode && (row.amount - amount).abs() < 0.005);
            if (matched) continue;
          }
          if (legacyEntry != null && !legacyEntry.isVoided) {
            if (legacyEntry.paymentMode != mode ||
                (legacyEntry.amount - amount).abs() >= 0.005) {
              throw StateError(
                  'Bill ${bill.billNo} has a mismatched legacy payment.');
            }
            await (_db.update(_db.cashTransactions)
                  ..where((row) => row.id.equals(legacyEntry.id)))
                .write(CashTransactionsCompanion(
              isVoided: const Value(true),
              voidReason:
                  const Value('Moved to Bank Book during reconciliation'),
              updatedAt: Value(DateTime.now()),
            ));
          }

          final txnId = await _generateTxnId();
          await _db.into(_db.bankTransactions).insert(
                BankTransactionsCompanion.insert(
                  txnId: txnId,
                  accountId: Value(accountId),
                  txnDate: bill.billDate,
                  type: BankTransactionType.credit.dbValue,
                  category: BankCreditCategory.salePayment.dbValue,
                  amount: Value(amount),
                  paymentMode: Value(mode),
                  description: Value('Sale — ${bill.billNo}'),
                  referenceId: Value(reference),
                  referenceType: const Value('BILL'),
                  partyName: Value(bill.customerName),
                  isAutoGenerated: const Value(true),
                  isVoided: const Value(false),
                ),
              );
          synced++;
        }
      }
      return synced;
    });
  }

  // ==========================================================================
  // 6. CHEQUE STATUS UPDATE
  // ==========================================================================

  Future<bool> updateChequeStatus(int txnId, ChequeStatus status) async {
    try {
      await (_db.update(_db.bankTransactions)..where((t) => t.id.equals(txnId)))
          .write(BankTransactionsCompanion(
        chequeStatus: Value(status.dbValue),
        valueDate: status == ChequeStatus.cleared
            ? Value(DateTime.now())
            : const Value.absent(),
      ));
      return true;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.updateChequeStatus: $e');
      return false;
    }
  }

  // ==========================================================================
  // 7. RECONCILIATION
  // ==========================================================================

  Future<bool> markReconciled(int txnId, {String? note}) async {
    final statementReference = note?.trim() ?? '';
    if (statementReference.isEmpty) return false;
    try {
      final updated = await (_db.update(_db.bankTransactions)
            ..where((t) =>
                t.id.equals(txnId) &
                t.isVoided.equals(false) &
                t.isReconciled.equals(false)))
          .write(BankTransactionsCompanion(
        isReconciled: const Value(true),
        reconciliationNote: Value(statementReference),
      ));
      return updated == 1;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.markReconciled: $e');
      return false;
    }
  }

  // ==========================================================================
  // 8. VOID TRANSACTION (Soft Delete)
  // ==========================================================================

  Future<bool> voidTransaction(int id, String reason) async {
    if (reason.trim().isEmpty) return false;
    try {
      final transaction = await (_db.select(_db.bankTransactions)
            ..where((row) => row.id.equals(id)))
          .getSingleOrNull();
      if (transaction == null ||
          transaction.isAutoGenerated ||
          transaction.isVoided) {
        return false;
      }
      final changed = await (_db.update(_db.bankTransactions)
            ..where((t) =>
                t.id.equals(id) &
                t.isAutoGenerated.equals(false) &
                t.isVoided.equals(false)))
          .write(BankTransactionsCompanion(
        isVoided: const Value(true),
        voidReason: Value(reason.trim()),
        updatedAt: Value(DateTime.now()),
      ));
      return changed == 1;
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.voidTransaction: $e');
      return false;
    }
  }

  // ==========================================================================
  // PRIVATE HELPERS
  // ==========================================================================

  Future<Map<int, double>> _accountMovements() async {
    final rows = await _db.customSelect(
      '''SELECT account_id,
                COALESCE(SUM(CASE type WHEN 'CREDIT' THEN CAST(ROUND(amount*100) AS INTEGER)
                                       WHEN 'DEBIT' THEN -CAST(ROUND(amount*100) AS INTEGER) ELSE 0 END), 0) / 100.0
                  AS movement
         FROM bank_transactions
         WHERE is_voided = 0 AND account_id IS NOT NULL
         GROUP BY account_id''',
      readsFrom: {_db.bankTransactions},
    ).get();
    return {
      for (final row in rows)
        row.read<int>('account_id'): row.read<double>('movement'),
    };
  }

  Future<String> _getAccountName(int accountId) async {
    try {
      final account = await (_db.select(_db.bankAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();
      if (account == null) throw StateError('Bank account is unavailable.');
      return account.accountName;
    } catch (error) {
      AppLogger.debug('Bank account lookup failed: $error');
      rethrow;
    }
  }

  Future<String> _generateTxnId() async {
    return FinanceTransactionNumbering(_db).nextBankTransactionId();
  }

  BankAccountModel _rowToAccountModel(
    BankAccount row,
    double currentBalance,
  ) {
    return BankAccountModel(
      id: row.id,
      accountName: row.accountName,
      holderName: row.holderName,
      bankName: row.bankName,
      accountNumber: row.accountNumber,
      accountNumberMasked:
          BankAccountModel.maskAccountNumber(row.accountNumber),
      ifscCode: row.ifscCode,
      branchName: row.branchName,
      accountType: BankAccountType.fromDb(row.accountType),
      upiId: row.upiId,
      openingBalance: row.openingBalance,
      openingBalanceFormatted: _fmt(row.openingBalance),
      activeSince: row.activeSince,
      isActive: row.isActive,
      isPrimary: row.isPrimary,
      colorHex: row.colorHex,
      currentBalance: currentBalance,
      currentBalanceFormatted: _fmt(currentBalance),
      totalCredit: 0, // computed separately in summary
      totalDebit: 0,
    );
  }

  BankTransactionModel _rowToTxnModel(BankTransaction row, String accountName) {
    final type = BankTransactionType.fromDb(row.type);

    final categoryLabel = type == BankTransactionType.credit
        ? BankCreditCategory.fromDb(row.category).displayLabel
        : BankDebitCategory.fromDb(row.category).displayLabel;

    return BankTransactionModel(
      id: row.id,
      txnId: row.txnId,
      accountId: row.accountId!,
      accountName: accountName,
      txnDate: row.txnDate,
      valueDate: row.valueDate,
      type: type,
      categoryDbValue: row.category,
      categoryLabel: categoryLabel,
      amount: row.amount,
      amountFormatted: _fmt(row.amount),
      paymentMode: BankPaymentMode.fromDb(row.paymentMode),
      chequeNumber: row.chequeNumber,
      chequeStatus: row.chequeStatus != null
          ? ChequeStatus.fromDb(row.chequeStatus!)
          : null,
      chequeDate: row.chequeDate,
      description: row.description,
      referenceId: row.referenceId,
      referenceType: row.referenceType,
      partyName: row.partyName,
      isReconciled: row.isReconciled,
      isAutoGenerated: row.isAutoGenerated,
      isVoided: row.isVoided,
    );
  }

  List<BankCategoryBreakdownItem> _buildBreakdown(
    Map<String, double> amountMap,
    Map<String, int> countMap,
    BankTransactionType type,
    double total,
  ) {
    final items = amountMap.entries.map((e) {
      final pct = total > 0 ? (e.value / total) * 100 : 0.0;
      final label = type == BankTransactionType.credit
          ? BankCreditCategory.fromDb(e.key).displayLabel
          : BankDebitCategory.fromDb(e.key).displayLabel;

      return BankCategoryBreakdownItem(
        label: label,
        categoryDbValue: e.key,
        type: type,
        amount: e.value,
        amountFormatted: _fmt(e.value),
        percentage: pct,
        count: countMap[e.key] ?? 0,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }
}
