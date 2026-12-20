part of '../bank_book_repository.dart';

extension _AccountsAndTransactions on BankBookRepository {
  /// Fetch all active bank accounts with computed balances
  Future<List<BankAccountModel>> _fetchAccounts(
      {bool activeOnly = true}) async {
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
  Stream<List<BankAccountModel>> _watchAccounts() {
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
  Future<int?> _saveAccount({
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
  Future<bool> _updateOpeningBalance(int accountId, double amount) async {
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
  Future<void> _setPrimaryAccount(int accountId) async {
    try {
      await (_db.update(_db.bankAccounts))
          .write(const BankAccountsCompanion(isPrimary: Value(false)));
      await (_db.update(_db.bankAccounts)..where((t) => t.id.equals(accountId)))
          .write(const BankAccountsCompanion(isPrimary: Value(true)));
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.setPrimaryAccount: $e');
    }
  }

  /// Fetch transactions for a given account and date range
  Future<List<BankTransactionModel>> _fetchTransactions({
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
  Stream<List<BankTransactionModel>> _watchTransactions({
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

  Stream<List<BankTransactionModel>> _watchPortfolioTransactions({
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
}
