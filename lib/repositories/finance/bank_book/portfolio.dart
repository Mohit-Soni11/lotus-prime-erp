part of '../bank_book_repository.dart';

extension _Portfolio on BankBookRepository {
  Stream<List<UnassignedBankMovement>> _watchUnassignedMovements() => (_db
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

  Future<void> _assignUnassignedMovement({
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
      _portfolioMovement({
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

  Future<Map<int, ({double credits, double debits})>> _accountPeriodMovements({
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

  Stream<void> _watchCashBalanceChanges() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.cashTransactions, _db.shopProfiles},
      )
      .watch()
      .map((_) {});

  Stream<void> _watchPortfolioBalanceChanges() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.bankAccounts, _db.bankTransactions},
      )
      .watch()
      .map((_) {});

  Future<double> _unassignedBalanceAt(DateTime exclusiveEnd) async {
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
      _portfolioSummary({required DateTime from, required DateTime to}) async {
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
      pendingAmountFormatted: BankBookRepository._fmt(
          sum((item) => item.chequeSummary.pendingAmount)),
    );
    return (
      summary: BankBookSummaryModel(
        openingBalance: opening,
        openingAdjustment: adjustment,
        totalCredit: credits,
        totalDebit: debits,
        closingBalance: Money.sum([opening, adjustment, credits, -debits]),
        netFlow: Money.sum([credits, -debits]),
        openingBalanceStr: BankBookRepository._fmt(opening),
        totalCreditStr: BankBookRepository._fmt(credits),
        totalDebitStr: BankBookRepository._fmt(debits),
        closingBalanceStr: BankBookRepository._fmt(
            Money.sum([opening, adjustment, credits, -debits])),
        netFlowStr: BankBookRepository._fmt((credits - debits).abs()),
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
}
