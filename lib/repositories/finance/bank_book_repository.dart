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
import 'package:lotus_erp/features/finance/transactions/data/finance_transaction_numbering.dart';
import '../../models/finance/bank_book/bank_book_enums.dart';
import '../../models/finance/bank_book/bank_account_model.dart';
import '../../models/finance/bank_book/bank_book_summary_model.dart';
import '../../models/finance/ledger_source_label.dart';
import '../reports/day_book_money_repository.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
part 'bank_book/portfolio.dart';
part 'bank_book/accounts_and_transactions.dart';
part 'bank_book/period_summary.dart';
part 'bank_book/transaction_posting.dart';
part 'bank_book/movement_mapping.dart';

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

  Stream<List<UnassignedBankMovement>> watchUnassignedMovements() =>
      _watchUnassignedMovements();

  Future<void> assignUnassignedMovement({
    required int transactionId,
    required int accountId,
  }) =>
      _assignUnassignedMovement(
          transactionId: transactionId, accountId: accountId);

  Future<({double credits, double debits, int unreconciled})>
      portfolioMovement({
    required DateTime from,
    required DateTime to,
  }) =>
          _portfolioMovement(from: from, to: to);

  Future<Map<int, ({double credits, double debits})>> accountPeriodMovements({
    required DateTime from,
    required DateTime to,
  }) =>
      _accountPeriodMovements(from: from, to: to);

  Future<double> cashBalanceAt(DateTime exclusiveEnd) =>
      DayBookMoneyRepository(_db).fetchOpeningCash(exclusiveEnd);

  Stream<void> watchCashBalanceChanges() => _watchCashBalanceChanges();

  Stream<void> watchPortfolioBalanceChanges() =>
      _watchPortfolioBalanceChanges();

  Future<double> unassignedBalanceAt(DateTime exclusiveEnd) =>
      _unassignedBalanceAt(exclusiveEnd);

  Future<
      ({
        BankBookSummaryModel summary,
        Map<int, BankBookSummaryModel> accounts
      })> portfolioSummary(
          {required DateTime from, required DateTime to}) =>
      _portfolioSummary(from: from, to: to);

  // ==========================================================================
  // 1. BANK ACCOUNTS — CRUD
  // ==========================================================================

  /// Fetch all active bank accounts with computed balances
  Future<List<BankAccountModel>> fetchAccounts({bool activeOnly = true}) =>
      _fetchAccounts(activeOnly: activeOnly);

  /// Watch all active accounts — live stream
  Stream<List<BankAccountModel>> watchAccounts() => _watchAccounts();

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
  }) =>
      _saveAccount(
          accountName: accountName,
          bankName: bankName,
          accountNumber: accountNumber,
          accountType: accountType,
          holderName: holderName,
          ifscCode: ifscCode,
          branchName: branchName,
          upiId: upiId,
          openingBalance: openingBalance,
          isPrimary: isPrimary,
          colorHex: colorHex);

  /// Update opening balance for an account
  Future<bool> updateOpeningBalance(int accountId, double amount) =>
      _updateOpeningBalance(accountId, amount);

  /// Set primary account (unset others first)
  Future<void> setPrimaryAccount(int accountId) =>
      _setPrimaryAccount(accountId);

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
  }) =>
      _fetchTransactions(
          accountId: accountId,
          from: from,
          to: to,
          filter: filter,
          searchQuery: searchQuery);

  /// Watch transactions — live stream for real-time updates
  Stream<List<BankTransactionModel>> watchTransactions({
    required int accountId,
    required DateTime from,
    required DateTime to,
  }) =>
      _watchTransactions(accountId: accountId, from: from, to: to);

  Stream<List<BankTransactionModel>> watchPortfolioTransactions({
    required DateTime from,
    required DateTime to,
  }) =>
      _watchPortfolioTransactions(from: from, to: to);

  // ==========================================================================
  // 3. COMPUTE SUMMARY
  // ==========================================================================

  Future<BankBookSummaryModel> computeSummary({
    required int accountId,
    required DateTime from,
    required DateTime to,
  }) =>
      _computeSummary(accountId: accountId, from: from, to: to);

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
  }) =>
      _saveTransaction(
          accountId: accountId,
          type: type,
          categoryDbValue: categoryDbValue,
          amount: amount,
          paymentMode: paymentMode,
          txnDate: txnDate,
          valueDate: valueDate,
          chequeNumber: chequeNumber,
          chequeStatus: chequeStatus,
          chequeDate: chequeDate,
          description: description,
          partyName: partyName,
          referenceId: referenceId,
          referenceType: referenceType);

  // ==========================================================================
  // 5. AUTO-SYNC FROM POS BILLS (UPI / Card / Bank payments)
  // ==========================================================================

  Future<int> syncBillsToBank({
    required int accountId,
    required DateTime date,
  }) =>
      _syncBillsToBank(accountId: accountId, date: date);

  // ==========================================================================
  // 6. CHEQUE STATUS UPDATE
  // ==========================================================================

  Future<bool> updateChequeStatus(int txnId, ChequeStatus status) =>
      _updateChequeStatus(txnId, status);

  // ==========================================================================
  // 7. RECONCILIATION
  // ==========================================================================

  Future<bool> markReconciled(int txnId, {String? note}) =>
      _markReconciled(txnId, note: note);

  // ==========================================================================
  // 8. VOID TRANSACTION (Soft Delete)
  // ==========================================================================

  Future<bool> voidTransaction(int id, String reason) =>
      _voidTransaction(id, reason);
}
