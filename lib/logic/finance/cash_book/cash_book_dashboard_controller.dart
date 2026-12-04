import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../models/finance/cash_book/cash_book_summary_model.dart';
import '../../../models/finance/cash_book/cash_transaction_model.dart';
import '../../../repositories/finance/cash_book_repository.dart';
import '../../../repositories/finance/bank_book_repository.dart';
import 'cash_book_export_service.dart';

enum CashBookPeriod { day, month, year }

enum CashBookDirection { all, cashIn, cashOut }

class CashBookDashboardController extends ChangeNotifier {
  CashBookDashboardController({
    CashBookRepository? repository,
    BankBookRepository? bankRepository,
  })  : _repository = repository ?? CashBookRepository(),
        _bankRepository = bankRepository ?? BankBookRepository() {
    _watch();
    _watchBankBalances();
  }

  final CashBookRepository _repository;
  final BankBookRepository _bankRepository;
  StreamSubscription<void>? _ledgerSubscription;
  StreamSubscription<void>? _bankSubscription;
  int _generation = 0;
  int _refreshSequence = 0;
  int _bankRefreshSequence = 0;
  int _bankWatchGeneration = 0;
  bool _disposed = false;
  CashBookPeriod period = CashBookPeriod.month;
  CashBookDirection direction = CashBookDirection.all;
  DateTime activeDate = DateTime.now();
  String search = '';
  bool loading = true;
  String? error;
  CashBookSummaryModel summary = CashBookSummaryModel.loading();
  double? currentCashBalance;
  double? bankBalance;
  double? unassignedDigitalBalance;
  String? balanceError;
  double? get totalAvailableBalance {
    final cash = currentCashBalance;
    final bank = bankBalance;
    final unassigned = unassignedDigitalBalance;
    if (cash == null || bank == null || unassigned == null) return null;
    return cash + bank + unassigned;
  }

  List<CashTransactionModel> periodTransactions = const [];
  Map<int, double> runningBalances = const {};

  DateTime get periodStart => switch (period) {
        CashBookPeriod.day =>
          DateTime(activeDate.year, activeDate.month, activeDate.day),
        CashBookPeriod.month => DateTime(activeDate.year, activeDate.month),
        CashBookPeriod.year => DateTime(activeDate.year),
      };

  DateTime get periodEnd => switch (period) {
        CashBookPeriod.day => DateTime(
            activeDate.year, activeDate.month, activeDate.day, 23, 59, 59, 999),
        CashBookPeriod.month => DateTime(activeDate.year, activeDate.month + 1)
            .subtract(const Duration(milliseconds: 1)),
        CashBookPeriod.year => DateTime(activeDate.year + 1)
            .subtract(const Duration(milliseconds: 1)),
      };

  String get periodLabel => switch (period) {
        CashBookPeriod.day => DateFormat('d MMM yyyy').format(activeDate),
        CashBookPeriod.month => DateFormat('MMMM yyyy').format(activeDate),
        CashBookPeriod.year => DateFormat('yyyy').format(activeDate),
      };

  bool get canNavigateNext => switch (period) {
        CashBookPeriod.day => DateTime(
                activeDate.year, activeDate.month, activeDate.day)
            .isBefore(DateTime(
                DateTime.now().year, DateTime.now().month, DateTime.now().day)),
        CashBookPeriod.month => DateTime(activeDate.year, activeDate.month)
            .isBefore(DateTime(DateTime.now().year, DateTime.now().month)),
        CashBookPeriod.year => activeDate.year < DateTime.now().year,
      };

  List<CashTransactionModel> get transactions {
    final query = search.trim().toLowerCase();
    return periodTransactions.where((transaction) {
      if (direction == CashBookDirection.cashIn && !transaction.isIncome) {
        return false;
      }
      if (direction == CashBookDirection.cashOut && !transaction.isExpense) {
        return false;
      }
      if (query.isEmpty) return true;
      return [
        transaction.partyName,
        transaction.categoryLabel,
        transaction.sourceLabel,
        transaction.description,
        transaction.referenceId,
        transaction.referenceType,
        transaction.txnId,
      ].any((value) => value?.toLowerCase().contains(query) ?? false);
    }).toList(growable: false);
  }

  CashBookExportData get exportData {
    return CashBookExportData(
      periodStart: periodStart,
      periodEnd: periodEnd,
      summary: summary,
      transactions: List.unmodifiable(periodTransactions),
      runningBalances: runningBalances,
    );
  }

  Map<int, double> _balancesFor(
      List<CashTransactionModel> transactions, double opening) {
    var balance = opening;
    final result = <int, double>{};
    final chronological = [...transactions]..sort((a, b) {
        final date = a.txnDate.compareTo(b.txnDate);
        return date != 0 ? date : a.id.compareTo(b.id);
      });
    for (final transaction in chronological) {
      balance +=
          transaction.isIncome ? transaction.amount : -transaction.amount;
      result[transaction.id] = balance;
    }
    return Map.unmodifiable(result);
  }

  void setPeriod(CashBookPeriod value) {
    if (period == value) return;
    period = value;
    _watch();
  }

  void setDate(DateTime value) {
    activeDate = DateTime(value.year, value.month, value.day);
    _watch();
  }

  void navigate(int offset) {
    final next = switch (period) {
      CashBookPeriod.day =>
        DateTime(activeDate.year, activeDate.month, activeDate.day + offset),
      CashBookPeriod.month =>
        DateTime(activeDate.year, activeDate.month + offset),
      CashBookPeriod.year => DateTime(activeDate.year + offset),
    };
    if (offset > 0 && !canNavigateNext) return;
    setDate(next);
  }

  void setDirection(CashBookDirection value) {
    direction = value;
    notifyListeners();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void retry() {
    _watch();
    _watchBankBalances();
  }

  void _watchBankBalances() {
    final generation = ++_bankWatchGeneration;
    _bankSubscription?.cancel();
    unawaited(_refreshBankBalances());
    _bankSubscription = _bankRepository.watchPortfolioBalanceChanges().listen(
      (_) => _refreshBankBalances(),
      onError: (_) {
        if (generation == _bankWatchGeneration) _bankFailed();
      },
    );
  }

  Future<void> _refreshBankBalances() async {
    final sequence = ++_bankRefreshSequence;
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    try {
      final accountsFuture = _bankRepository.fetchAccounts();
      final unassignedFuture = _bankRepository.unassignedBalanceAt(end);
      final accounts = await accountsFuture;
      final unassigned = await unassignedFuture;
      if (sequence != _bankRefreshSequence) return;
      bankBalance = accounts.fold<double>(
          0, (total, account) => total + account.currentBalance);
      unassignedDigitalBalance = unassigned;
      balanceError = null;
      notifyListeners();
    } catch (_) {
      if (sequence == _bankRefreshSequence) _bankFailed();
    }
  }

  void _bankFailed() {
    if (_disposed) return;
    bankBalance = null;
    unassignedDigitalBalance = null;
    balanceError = 'Total available balance could not be loaded.';
    notifyListeners();
  }

  void _watch() {
    final generation = ++_generation;
    final from = periodStart;
    final to = periodEnd;
    _ledgerSubscription?.cancel();
    loading = true;
    error = null;
    summary = CashBookSummaryModel.loading();
    periodTransactions = const [];
    runningBalances = const {};
    notifyListeners();
    _ledgerSubscription = _repository.watchLedgerChanges().listen(
          (_) => _refresh(generation, from, to),
          onError: (_) => _fail(generation),
        );
  }

  Future<void> _refresh(int generation, DateTime from, DateTime to) async {
    final sequence = ++_refreshSequence;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayEnd = today
        .add(const Duration(days: 1))
        .subtract(const Duration(milliseconds: 1));
    try {
      final rowsFuture = _repository.fetchTransactions(from: from, to: to);
      final summaryFuture = _repository.computeSummary(from: from, to: to);
      final currentFuture =
          _repository.computeSummary(from: today, to: todayEnd);
      final rows = await rowsFuture;
      final result = await summaryFuture;
      final current = await currentFuture;
      if (generation != _generation || sequence != _refreshSequence) return;
      periodTransactions = rows;
      summary = result;
      runningBalances = _balancesFor(rows, result.openingBalance);
      currentCashBalance = current.closingBalance;
      loading = false;
      error = null;
      notifyListeners();
    } catch (_) {
      if (sequence == _refreshSequence) _fail(generation);
    }
  }

  void _fail(int generation) {
    if (generation != _generation) return;
    loading = false;
    currentCashBalance = null;
    error = 'Cash Book could not be loaded. Please retry.';
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _bankRefreshSequence++;
    _bankWatchGeneration++;
    _ledgerSubscription?.cancel();
    _bankSubscription?.cancel();
    super.dispose();
  }
}
