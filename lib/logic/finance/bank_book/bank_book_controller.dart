// =============================================================================
// FILE        : bank_book_controller.dart
// MODULE      : Finance & Ledgers / Bank Book
// LAYER       : Logic / Controller
// DESCRIPTION : Master ChangeNotifier controller for the Bank Book screen.
//               Zero-lag state management — UI uses ListenableBuilder only.
//               Handles account selection, view mode, date navigation,
//               transaction filtering, reconciliation and summaries.
//
// PATTERN     : ChangeNotifier (identical to CashBookController)
// DB LAYER    : BankBookRepository (never calls DB directly)
// =============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/finance/bank_book/bank_book_enums.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../models/finance/bank_book/bank_book_summary_model.dart';
import '../../../repositories/finance/bank_book_repository.dart';
import '../../../core/logging/app_logger.dart';
import 'bank_book_export_service.dart';

class BankBookController extends ChangeNotifier {
  BankBookController({BankBookRepository? repository})
      : _repository = repository ?? BankBookRepository() {
    _init();
  }

  // ── Dependencies ──────────────────────────────────────────────────────────
  final BankBookRepository _repository;

  // ── Account State ─────────────────────────────────────────────────────────
  List<BankAccountModel> _accounts = [];
  BankAccountModel? _selectedAccount;
  bool _accountsLoading = true;

  List<BankAccountModel> get accounts => _accounts;
  double get totalAvailableBalance =>
      _accounts.fold(0.0, (sum, account) => sum + account.currentBalance);
  double _cashBalance = 0;
  double _unassignedBalance = 0;
  double get cashBalance => _cashBalance;
  double get unassignedBalance => _unassignedBalance;
  double get overallAvailableBalance =>
      _cashBalance + totalAvailableBalance + _unassignedBalance;
  BankAccountModel? get selectedAccount => _selectedAccount;
  bool get accountsLoading => _accountsLoading;

  // ── View State ────────────────────────────────────────────────────────────
  BankBookViewMode _viewMode = BankBookViewMode.monthly;
  BankBookFilter _filter = BankBookFilter.all;
  DateTime _activeDate = DateTime.now();

  BankBookViewMode get viewMode => _viewMode;
  BankBookFilter get filter => _filter;
  DateTime get activeDate => _activeDate;
  bool get canNavigateNext => !_shift(1).isAfter(DateTime.now());

  // ── Data State ────────────────────────────────────────────────────────────
  BankBookSummaryModel _summary = BankBookSummaryModel.loading();
  double _portfolioCredits = 0;
  double _portfolioDebits = 0;
  int _portfolioUnreconciled = 0;
  Map<int, ({double credits, double debits})> _accountPeriodMovements = {};
  int _portfolioRefreshGeneration = 0;
  int _watchGeneration = 0;
  List<BankTransactionGroup> _groups = [];
  List<BankTransactionModel> _allTxns = [];
  List<UnassignedBankMovement> _unassignedMovements = [];
  bool _isLoading = true;
  String? _errorMessage;

  BankBookSummaryModel get summary => _summary;
  double get portfolioCredits => _portfolioCredits;
  double get portfolioDebits => _portfolioDebits;
  int get portfolioUnreconciled => _portfolioUnreconciled;
  ({double credits, double debits}) movementForAccount(int accountId) =>
      _accountPeriodMovements[accountId] ?? (credits: 0, debits: 0);
  List<BankTransactionGroup> get groups => _groups;
  List<UnassignedBankMovement> get unassignedMovements => _unassignedMovements;
  List<BankTransactionModel> get transactions =>
      [for (final group in _groups) ...group.transactions];
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  BankBookExportData? get exportData {
    if (_isLoading || _errorMessage != null) return null;
    final range = _dateRange;
    return BankBookExportData(
      account: _selectedAccount,
      periodStart: range.start,
      periodEnd: range.end,
      summary: _summary,
      transactions: List.unmodifiable(_allTxns),
    );
  }

  // ── Search ────────────────────────────────────────────────────────────────
  final TextEditingController searchCtrl = TextEditingController();
  String _searchQuery = '';

  // ── Stream ────────────────────────────────────────────────────────────────
  StreamSubscription<List<BankTransactionModel>>? _watchSub;
  StreamSubscription<List<BankAccountModel>>? _accountWatchSub;
  StreamSubscription<void>? _cashBalanceWatchSub;
  StreamSubscription<List<UnassignedBankMovement>>? _unassignedWatchSub;

  // ==========================================================================
  // INIT
  // ==========================================================================

  void _init() {
    searchCtrl.addListener(_onSearchChanged);
    _loadAccounts();
    _cashBalanceWatchSub = _repository.watchCashBalanceChanges().skip(1).listen(
          (_) => unawaited(_refreshPortfolio().catchError((Object error) {
            _errorMessage = 'Available balance could not be refreshed: $error';
            notifyListeners();
          })),
        );
    _unassignedWatchSub = _repository.watchUnassignedMovements().listen(
      (movements) {
        _unassignedMovements = movements;
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = 'Unassigned movements could not be loaded: $error';
        notifyListeners();
      },
    );
    _accountWatchSub = _repository.watchAccounts().listen((accounts) {
      final selectedId = _selectedAccount?.id;
      final previousIds = _accounts.map((account) => account.id).toSet();
      _accounts = accounts;
      final selected = accounts.where((account) => account.id == selectedId);
      _selectedAccount = selected.isNotEmpty ? selected.first : null;
      if (selectedId != _selectedAccount?.id ||
          !previousIds.containsAll(accounts.map((account) => account.id)) ||
          previousIds.length != accounts.length) {
        _startWatch();
      }
      notifyListeners();
      unawaited(_refreshPortfolio().catchError((Object error) {
        _errorMessage = 'Bank portfolio could not be refreshed: $error';
        notifyListeners();
      }));
    }, onError: (Object error) {
      _errorMessage = 'Bank accounts could not be refreshed: $error';
      notifyListeners();
    });
  }

  // ==========================================================================
  // ACCOUNTS
  // ==========================================================================

  Future<void> _loadAccounts() async {
    _accountsLoading = true;
    notifyListeners();
    try {
      _accounts = await _repository.fetchAccounts();
      _errorMessage = null;
      _startWatch();
    } catch (error, stackTrace) {
      AppLogger.debug('Bank account load failed: $error\n$stackTrace');
      _accounts = [];
      _selectedAccount = null;
      _summary = BankBookSummaryModel.loading();
      _errorMessage = 'Bank accounts could not be loaded. Retry this screen.';
      _isLoading = false;
    } finally {
      _accountsLoading = false;
      notifyListeners();
    }
  }

  void selectAccount(BankAccountModel account) {
    _selectedAccount = _selectedAccount?.id == account.id ? null : account;
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  void showAllAccounts() {
    if (_selectedAccount == null) return;
    _selectedAccount = null;
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  Future<void> assignUnassignedMovement(
    UnassignedBankMovement movement,
    BankAccountModel account,
  ) =>
      _repository.assignUnassignedMovement(
        transactionId: movement.id,
        accountId: account.id,
      );

  // ==========================================================================
  // LIVE WATCH
  // ==========================================================================

  void _startWatch() {
    _watchSub?.cancel();
    final generation = ++_watchGeneration;
    final accId = _selectedAccount?.id;
    final range = _dateRange;
    _watchSub = (accId == null
            ? _repository.watchPortfolioTransactions(
                from: range.start, to: range.end)
            : _repository.watchTransactions(
                accountId: accId, from: range.start, to: range.end))
        .listen(
      (txns) async {
        if (generation != _watchGeneration) return;
        _allTxns = txns;
        await _refreshSummary(generation);
        if (generation != _watchGeneration) return;
        _applyFiltersAndGroup();
      },
      onError: (e) {
        AppLogger.debug('❌ BankBookController watch error: $e');
        _errorMessage = 'Failed to load transactions.';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  // ==========================================================================
  // SUMMARY REFRESH
  // ==========================================================================

  Future<void> _refreshSummary(int generation) async {
    final accId = _selectedAccount?.id;
    final range = _dateRange;
    try {
      final summary = accId == null
          ? (await _repository.portfolioSummary(
                  from: range.start, to: range.end))
              .summary
          : await _repository.computeSummary(
              accountId: accId, from: range.start, to: range.end);
      if (generation != _watchGeneration) return;
      _summary = summary;
      await _refreshPortfolio();
      if (generation != _watchGeneration) return;
      _errorMessage = null;
    } catch (error, stackTrace) {
      if (generation != _watchGeneration) return;
      AppLogger.debug('Bank Book summary failed: $error\n$stackTrace');
      _summary = BankBookSummaryModel.loading();
      _errorMessage =
          'Bank balance could not be loaded. Retry the date or account.';
    } finally {
      if (generation == _watchGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _refreshPortfolio() async {
    final generation = ++_portfolioRefreshGeneration;
    final range = _dateRange;
    final movementFuture = _repository.portfolioMovement(
      from: range.start,
      to: range.end,
    );
    final perAccountFuture = _repository.accountPeriodMovements(
      from: range.start,
      to: range.end,
    );
    final today = DateTime.now();
    final balanceDate = DateTime(today.year, today.month, today.day + 1);
    final cashFuture = _repository.cashBalanceAt(balanceDate);
    final unassignedFuture = _repository.unassignedBalanceAt(balanceDate);
    final movement = await movementFuture;
    final perAccount = await perAccountFuture;
    final cash = await cashFuture;
    final unassigned = await unassignedFuture;
    if (generation != _portfolioRefreshGeneration) return;
    _portfolioCredits = movement.credits;
    _portfolioDebits = movement.debits;
    _portfolioUnreconciled = movement.unreconciled;
    _accountPeriodMovements = perAccount;
    _cashBalance = cash;
    _unassignedBalance = unassigned;
    notifyListeners();
  }

  // ==========================================================================
  // FILTERING + GROUPING
  // ==========================================================================

  void _applyFiltersAndGroup() {
    var txns = List<BankTransactionModel>.from(_allTxns);

    switch (_filter) {
      case BankBookFilter.creditOnly:
        txns = txns.where((t) => t.isCredit).toList();
      case BankBookFilter.debitOnly:
        txns = txns.where((t) => t.isDebit).toList();
      case BankBookFilter.chequeOnly:
        txns = txns.where((t) => t.isCheque).toList();
      case BankBookFilter.pendingReconciliation:
        txns = txns.where((t) => !t.isReconciled).toList();
      case BankBookFilter.all:
        break;
    }

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      txns = txns.where((t) {
        return t.categoryLabel.toLowerCase().contains(q) ||
            (t.partyName?.toLowerCase().contains(q) ?? false) ||
            (t.description?.toLowerCase().contains(q) ?? false) ||
            t.txnId.toLowerCase().contains(q) ||
            (t.chequeNumber?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    _groups = _groupByDate(txns);
    notifyListeners();
  }

  List<BankTransactionGroup> _groupByDate(List<BankTransactionModel> txns) {
    final Map<String, List<BankTransactionModel>> map = {};

    for (final t in txns) {
      final key = DateFormat('yyyy-MM-dd').format(t.txnDate);
      map.putIfAbsent(key, () => []).add(t);
    }

    final groups = map.entries.map((e) {
      final list = e.value;
      final credit =
          list.where((t) => t.isCredit).fold(0.0, (s, t) => s + t.amount);
      final debit =
          list.where((t) => t.isDebit).fold(0.0, (s, t) => s + t.amount);
      final date = DateFormat('yyyy-MM-dd').parse(e.key);

      return BankTransactionGroup(
        date: date,
        dateLabel: _buildDateLabel(date),
        transactions: list,
        groupCredit: credit,
        groupDebit: debit,
        groupNet: credit - debit,
      );
    }).toList();

    groups.sort((a, b) => b.date.compareTo(a.date));
    return groups;
  }

  String _buildDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);

    if (d == today) return 'Today — ${DateFormat('d MMM yyyy').format(date)}';
    if (d == today.subtract(const Duration(days: 1))) {
      return 'Yesterday — ${DateFormat('d MMM yyyy').format(date)}';
    }
    return DateFormat('EEEE, d MMM yyyy').format(date);
  }

  // ==========================================================================
  // PUBLIC API — View Controls
  // ==========================================================================

  void setViewMode(BankBookViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  void setFilter(BankBookFilter f) {
    _filter = f;
    _applyFiltersAndGroup();
  }

  void navigatePrevious() {
    _activeDate = _shift(-1);
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  void navigateNext() {
    final shifted = _shift(1);
    if (shifted.isAfter(DateTime.now())) return;
    _activeDate = shifted;
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  void jumpToToday() {
    _activeDate = DateTime.now();
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  void setActiveDate(DateTime date) {
    _activeDate = date;
    _isLoading = true;
    notifyListeners();
    _startWatch();
  }

  // ==========================================================================
  // RECONCILIATION
  // ==========================================================================

  Future<bool> markReconciled(int txnId, {String? note}) async {
    return _repository.markReconciled(txnId, note: note);
  }

  // ==========================================================================
  // DISPLAY HELPERS
  // ==========================================================================

  String get activeDateLabel {
    switch (_viewMode) {
      case BankBookViewMode.daily:
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final d =
            DateTime(_activeDate.year, _activeDate.month, _activeDate.day);
        if (d == today) return 'Today';
        if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
        return DateFormat('d MMM yyyy').format(_activeDate);
      case BankBookViewMode.monthly:
        return DateFormat('MMMM yyyy').format(_activeDate);
      case BankBookViewMode.yearly:
        return _activeDate.year.toString();
    }
  }

  // ==========================================================================
  // PRIVATE HELPERS
  // ==========================================================================

  ({DateTime start, DateTime end}) get _dateRange {
    switch (_viewMode) {
      case BankBookViewMode.daily:
        return (
          start: DateTime(_activeDate.year, _activeDate.month, _activeDate.day),
          end: DateTime(
              _activeDate.year, _activeDate.month, _activeDate.day, 23, 59, 59),
        );
      case BankBookViewMode.monthly:
        return (
          start: DateTime(_activeDate.year, _activeDate.month, 1),
          end: DateTime(_activeDate.year, _activeDate.month + 1, 0, 23, 59, 59),
        );
      case BankBookViewMode.yearly:
        return (
          start: DateTime(_activeDate.year, 1, 1),
          end: DateTime(_activeDate.year, 12, 31, 23, 59, 59),
        );
    }
  }

  DateTime _shift(int delta) {
    switch (_viewMode) {
      case BankBookViewMode.daily:
        return _activeDate.add(Duration(days: delta));
      case BankBookViewMode.monthly:
        return DateTime(_activeDate.year, _activeDate.month + delta, 1);
      case BankBookViewMode.yearly:
        return DateTime(_activeDate.year + delta, 1, 1);
    }
  }

  void _onSearchChanged() {
    _searchQuery = searchCtrl.text.trim();
    _applyFiltersAndGroup();
  }

  // ==========================================================================
  // DISPOSE
  // ==========================================================================

  @override
  void dispose() {
    _watchSub?.cancel();
    _accountWatchSub?.cancel();
    _cashBalanceWatchSub?.cancel();
    _unassignedWatchSub?.cancel();
    searchCtrl.removeListener(_onSearchChanged);
    searchCtrl.dispose();
    super.dispose();
  }
}
