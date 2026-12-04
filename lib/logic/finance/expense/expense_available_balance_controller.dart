import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../repositories/finance/bank_book_repository.dart';

class ExpenseAvailableBalanceController extends ChangeNotifier {
  ExpenseAvailableBalanceController({BankBookRepository? repository})
      : _repository = repository ?? BankBookRepository() {
    _watch();
  }

  final BankBookRepository _repository;
  StreamSubscription<void>? _cashSubscription;
  StreamSubscription<void>? _bankSubscription;
  int _refreshSequence = 0;
  bool _disposed = false;

  double? cashBalance;
  double? bankBalance;
  double? unassignedDigitalBalance;
  String? error;

  double? get totalBalance {
    final cash = cashBalance;
    final bank = bankBalance;
    final unassigned = unassignedDigitalBalance;
    if (cash == null || bank == null || unassigned == null) return null;
    return cash + bank + unassigned;
  }

  void retry() => unawaited(_refresh());

  void _watch() {
    retry();
    _cashSubscription = _repository.watchCashBalanceChanges().listen(
          (_) => retry(),
          onError: (_) => _fail(),
        );
    _bankSubscription = _repository.watchPortfolioBalanceChanges().listen(
          (_) => retry(),
          onError: (_) => _fail(),
        );
  }

  Future<void> _refresh() async {
    final sequence = ++_refreshSequence;
    final now = DateTime.now();
    final exclusiveEnd = DateTime(now.year, now.month, now.day + 1);
    try {
      final values = await Future.wait<double>([
        _repository.cashBalanceAt(exclusiveEnd),
        _repository.unassignedBalanceAt(exclusiveEnd),
      ]);
      final accounts = await _repository.fetchAccounts();
      if (_disposed || sequence != _refreshSequence) return;
      cashBalance = values[0];
      bankBalance = accounts.fold<double>(
        0,
        (balance, account) => balance + account.currentBalance,
      );
      unassignedDigitalBalance = values[1];
      error = null;
      notifyListeners();
    } catch (_) {
      if (!_disposed && sequence == _refreshSequence) _fail();
    }
  }

  void _fail() {
    if (_disposed) return;
    _refreshSequence++;
    cashBalance = null;
    bankBalance = null;
    unassignedDigitalBalance = null;
    error = 'Available balance could not be loaded.';
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _refreshSequence++;
    _cashSubscription?.cancel();
    _bankSubscription?.cancel();
    super.dispose();
  }
}
