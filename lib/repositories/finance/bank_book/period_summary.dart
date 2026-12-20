part of '../bank_book_repository.dart';

extension _PeriodSummary on BankBookRepository {
  Future<BankBookSummaryModel> _computeSummary({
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
        openingBalanceStr: BankBookRepository._fmt(openingBalance),
        totalCreditStr: BankBookRepository._fmt(totalCredit),
        totalDebitStr: BankBookRepository._fmt(totalDebit),
        closingBalanceStr: BankBookRepository._fmt(closingBalance),
        netFlowStr: BankBookRepository._fmt(netFlow.abs()),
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
          pendingAmountFormatted: BankBookRepository._fmt(pendingAmount),
        ),
      );
    } catch (e) {
      AppLogger.debug('❌ BankBookRepository.computeSummary: $e');
      rethrow;
    }
  }
}
