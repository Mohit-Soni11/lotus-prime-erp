part of 'day_book_repository.dart';

extension _DayBookRevenueAndExpenses on DayBookRepository {
  Future<GstBillSummary> _fetchGstBills(DateTime start, DateTime end) async {
    try {
      final rows = await (_db.select(_db.bills)
            ..where((b) =>
                (b.billType.equals('GST') |
                    b.billNo.like('TAX-%') |
                    b.gstAmount.isBiggerThanValue(0.005)) &
                b.status
                    .isIn(const ['ACTIVE', 'PARTIALLY_RETURNED', 'RETURNED']) &
                b.billDate.isBiggerOrEqualValue(start) &
                b.billDate.isSmallerThanValue(end)))
          .get();

      if (rows.isEmpty) return const GstBillSummary();

      final paymentsByBill = await _fetchSalePaymentBreakupsForBills(
        rows,
        start,
        end,
      );
      final issues = await DayBookBillIssueSnapshotRepository(_db)
          .fetchForBills(rows.map((bill) => bill.id));

      double taxable = 0;
      double cgst = 0;
      double sgst = 0;
      double igst = 0;
      double finalTotal = 0;
      var payments = const PaymentBreakup();

      for (final b in rows) {
        final issue = issues[b.id];
        final taxableValue = issue?.taxableAmount ?? b.taxableAmount;
        final cgstValue = issue?.cgst ?? b.cgstAmount;
        final sgstValue = issue?.sgst ?? b.sgstAmount;
        final igstValue = issue?.igst ?? b.igstAmount;
        finalTotal += issue?.finalAmount ?? b.finalAmount;
        if (b.gstAmount > 0.005 &&
            (taxableValue <= 0 || cgstValue + sgstValue + igstValue <= 0.005)) {
          throw StateError(
              'Invoice ${b.billNo} has incomplete finalized tax data.');
        }
        taxable += taxableValue;
        cgst += cgstValue;
        sgst += sgstValue;
        igst += igstValue;
        payments += paymentsByBill[b.billNo] ?? const PaymentBreakup();
      }

      return GstBillSummary(
        billCount: rows.length,
        taxableAmount: taxable,
        cgst: cgst,
        sgst: sgst,
        igst: igst,
        finalAmount: finalTotal,
        payments: payments,
      );
    } catch (e) {
      AppLogger.debug('❌ _fetchGstBills: $e');
      rethrow;
    }
  }

  Future<NonGstBillSummary> _fetchNonGstBills(
      DateTime start, DateTime end) async {
    try {
      final rows = await (_db.select(_db.bills)
            ..where((b) =>
                (b.billType.equals('NORMAL') |
                    b.billNo.like('INV-%') |
                    b.billNo.like('EST-%')) &
                b.gstAmount.isSmallerThanValue(0.006) &
                b.status
                    .isIn(const ['ACTIVE', 'PARTIALLY_RETURNED', 'RETURNED']) &
                b.billDate.isBiggerOrEqualValue(start) &
                b.billDate.isSmallerThanValue(end)))
          .get();

      if (rows.isEmpty) return const NonGstBillSummary();

      final paymentsByBill = await _fetchSalePaymentBreakupsForBills(
        rows,
        start,
        end,
      );
      final issues = await DayBookBillIssueSnapshotRepository(_db)
          .fetchForBills(rows.map((bill) => bill.id));

      double total = 0;
      var payments = const PaymentBreakup();
      for (final b in rows) {
        total += issues[b.id]?.finalAmount ?? b.finalAmount;
        payments += paymentsByBill[b.billNo] ?? const PaymentBreakup();
      }

      return NonGstBillSummary(
        billCount: rows.length,
        totalAmount: total,
        payments: payments,
      );
    } catch (e) {
      AppLogger.debug('❌ _fetchNonGstBills: $e');
      rethrow;
    }
  }

  // ==========================================================================
  // 3. INCOME by Category
  // CashTransactions WHERE type='INCOME' AND isVoided=false
  // ==========================================================================
  Future<Map<String, double>> _fetchIncomeByCategory(
      DateTime start, DateTime end) async {
    try {
      final rows = await (_db.select(_db.cashTransactions)
            ..where((t) =>
                t.type.equals('INCOME') &
                t.isVoided.equals(false) &
                t.paymentMode.equals('CASH') &
                t.txnDate.isBiggerOrEqualValue(start) &
                t.txnDate.isSmallerThanValue(end)))
          .get();

      final map = <String, double>{};
      for (final r in rows) {
        map[r.category] = (map[r.category] ?? 0) + r.amount;
      }
      return map;
    } catch (e) {
      AppLogger.debug('❌ _fetchIncomeByCategory: $e');
      rethrow;
    }
  }

  // ==========================================================================
  // 4. EXPENSE by Category
  // CashTransactions WHERE type='EXPENSE' AND isVoided=false
  // ==========================================================================
  Future<Map<String, double>> _fetchExpenseByCategory(
      DateTime start, DateTime end) async {
    try {
      final rows = await (_db.select(_db.cashTransactions)
            ..where((t) =>
                t.type.equals('EXPENSE') &
                t.isVoided.equals(false) &
                t.paymentMode.equals('CASH') &
                t.txnDate.isBiggerOrEqualValue(start) &
                t.txnDate.isSmallerThanValue(end)))
          .get();

      final map = <String, double>{};
      for (final r in rows) {
        map[r.category] = (map[r.category] ?? 0) + r.amount;
      }
      return map;
    } catch (e) {
      AppLogger.debug('❌ _fetchExpenseByCategory: $e');
      rethrow;
    }
  }

  // Opening cash includes prior posted cash-only transactions.
  // ==========================================================================
  // 11. PAYMENT MODE BREAKUP
  // CashTransactions WHERE type='INCOME' AND isVoided=false
  // paymentMode: CASH | UPI | CARD | BANK | CHEQUE
  // ==========================================================================
  Future<PaymentBreakup> _fetchPaymentBreakup(
      DateTime start, DateTime end) async {
    try {
      final saleBills = await (_db.select(_db.bills)
            ..where((b) =>
                b.status
                    .isIn(const ['ACTIVE', 'PARTIALLY_RETURNED', 'RETURNED']) &
                b.billDate.isBiggerOrEqualValue(start) &
                b.billDate.isSmallerThanValue(end)))
          .get();
      final saleBreakups = await _fetchSalePaymentBreakupsForBills(
        saleBills,
        start,
        end,
      );
      final dueBreakups = await _fetchLedgerPaymentBreakups(
        start,
        end,
        cashCategories: const {'DUE_COLLECTION'},
        bankCategories: const {'DUE_COLLECTION'},
      );
      var total = const PaymentBreakup();
      for (final row in saleBreakups.values) {
        total += row;
      }
      for (final row in dueBreakups.values) {
        total += row;
      }
      return total;
    } catch (e) {
      AppLogger.debug('❌ _fetchPaymentBreakup: $e');
      rethrow;
    }
  }
}
