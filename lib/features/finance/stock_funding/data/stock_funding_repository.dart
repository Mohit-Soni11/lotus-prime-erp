import 'package:drift/drift.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../database/db/app_database.dart';
import '../../../../models/finance/bank_book/bank_book_enums.dart' as bank;
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/purchase/purchase_enums/purchase_enums.dart';
import '../../../../repositories/finance/bank_book_repository.dart';
import '../../../../repositories/reports/day_book_money_repository.dart';
import '../../transactions/domain/services/finance_transaction_numbering.dart';
import '../domain/stock_funding_models.dart';

class StockFundingRepository {
  StockFundingRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  final AppDatabase _db;

  Future<StockFundingBalance> loadBalance(DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = _balanceEnd(date);
    final dayBook = DayBookMoneyRepository(_db);
    final openingCash = await dayBook.fetchOpeningCash(start);
    final exclusiveEnd = DateTime.fromMillisecondsSinceEpoch(
        (end.millisecondsSinceEpoch ~/ 1000 + 1) * 1000);
    final flow = await dayBook.fetchRange(start, exclusiveEnd, openingCash);
    final accounts = await (_db.select(_db.bankAccounts)
          ..where((account) => account.isActive.equals(true))
          ..orderBy([(account) => OrderingTerm.desc(account.isPrimary)]))
        .get();
    final bankRepository = BankBookRepository(db: _db);
    final balances = <StockFundingAccount>[];
    for (final account in accounts) {
      final summary = await bankRepository.computeSummary(
        accountId: account.id,
        from: start,
        to: end,
      );
      balances.add(StockFundingAccount(
        id: account.id,
        name: account.accountName,
        available: summary.closingBalance,
      ));
    }
    return StockFundingBalance(
      total: flow.closingTotal,
      cash: flow.closingCash,
      accounts: List.unmodifiable(balances),
    );
  }

  Future<List<StockFundingBatch>> findBatches({
    required DateTime date,
    required PurchaseMetalType metal,
    required String supplierName,
  }) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final supplier = supplierName.trim();
    if (supplier.isEmpty) return const [];
    final rows = await _db.customSelect('''
      SELECT pv.voucher_no, pv.party_name, pv.created_at
      FROM purchase_vouchers pv
      WHERE pv.entry_origin = 'ADD_STOCK'
        AND pv.status = 'SAVED'
        AND pv.created_at >= ? AND pv.created_at < ?
        AND LOWER(TRIM(pv.party_name)) = LOWER(?)
        AND EXISTS (
          SELECT 1 FROM purchase_voucher_items item
          WHERE item.purchase_voucher_id = pv.id AND item.metal_type = ?
        )
      ORDER BY pv.created_at DESC
    ''', variables: [
      Variable.withInt(dayStart.millisecondsSinceEpoch),
      Variable.withInt(dayEnd.millisecondsSinceEpoch),
      Variable.withString(supplier),
      Variable.withString(metal.displayName),
    ]).get();
    return List.unmodifiable(rows.map((row) => StockFundingBatch(
          code: row.read<String>('voucher_no'),
          supplierName: row.read<String>('party_name'),
          metal: metal,
          createdAt:
              DateTime.fromMillisecondsSinceEpoch(row.read<int>('created_at')),
        )));
  }

  Future<StockFundingResult> save(StockFundingRequest request) async {
    final supplier = request.supplierName.trim();
    final batchCode = request.batchCode?.trim().toUpperCase();
    final chequeNumber = request.chequeNumber?.trim().toUpperCase();
    if (!request.amount.isFinite ||
        request.amount <= 0 ||
        (request.amount * 100 - (request.amount * 100).round()).abs() >
            0.000001) {
      return const StockFundingResult.failure('Enter a valid amount.');
    }
    if (supplier.isEmpty) {
      return const StockFundingResult.failure('Enter the supplier name.');
    }
    if (request.date.isAfter(DateTime.now())) {
      return const StockFundingResult.failure(
          'Future payments are not allowed.');
    }
    if (request.paymentMode != PaymentMode.cash &&
        request.bankAccountId == null) {
      return const StockFundingResult.failure('Select a bank account.');
    }
    if (request.paymentMode == PaymentMode.cheque &&
        (chequeNumber == null || chequeNumber.isEmpty)) {
      return const StockFundingResult.failure('Enter the cheque number.');
    }

    try {
      final transactionId = await _db.transaction(() async {
        if (batchCode != null && batchCode.isNotEmpty) {
          await _validateBatch(
            code: batchCode,
            supplier: supplier,
            metal: request.metal,
          );
        }
        if (request.paymentMode != PaymentMode.cash) {
          final account = await (_db.select(_db.bankAccounts)
                ..where((row) =>
                    row.id.equals(request.bankAccountId!) &
                    row.isActive.equals(true)))
              .getSingleOrNull();
          if (account == null) {
            throw StateError('Selected bank account is unavailable.');
          }
          final activeDay = DateTime(account.activeSince.year,
              account.activeSince.month, account.activeSince.day);
          final paymentDay =
              DateTime(request.date.year, request.date.month, request.date.day);
          if (paymentDay.isBefore(activeDay)) {
            throw StateError('Bank account was not active on this date.');
          }
        }
        final balance = await loadBalance(request.date);
        final available =
            balance.availableFor(request.paymentMode, request.bankAccountId);
        final now = DateTime.now();
        final sameDay = request.date.year == now.year &&
            request.date.month == now.month &&
            request.date.day == now.day;
        final currentAvailable = sameDay
            ? available
            : (await loadBalance(now))
                .availableFor(request.paymentMode, request.bankAccountId);
        if (request.amount > available + 0.005 ||
            request.amount > currentAvailable + 0.005) {
          throw StateError('Payment exceeds the selected source balance.');
        }

        final numbering = FinanceTransactionNumbering(_db);
        final expenseId = await numbering.nextExpenseTransactionId();
        final timestamp = _postingDate(request.date);
        final note = request.note?.trim();
        final description = '${request.metal.displayName} stock purchase'
            '${note == null || note.isEmpty ? '' : ' · $note'}';
        final cashId = await _db.into(_db.cashTransactions).insert(
              CashTransactionsCompanion.insert(
                txnId: expenseId,
                txnDate: timestamp,
                type: CashTransactionType.expense.dbValue,
                category: ExpenseCategory.purchasePayment.dbValue,
                amount: Value(request.amount),
                paymentMode: Value(request.paymentMode.dbValue),
                description: Value(description),
                partyName: Value(supplier),
                referenceId: Value(batchCode == null || batchCode.isEmpty
                    ? expenseId
                    : batchCode),
                referenceType: const Value('STOCK_FUNDING'),
                isAutoGenerated: const Value(false),
                isVoided: const Value(false),
              ),
            );

        int? bankId;
        if (request.paymentMode != PaymentMode.cash) {
          bankId = await _db.into(_db.bankTransactions).insert(
                BankTransactionsCompanion.insert(
                  txnId: await numbering.nextBankTransactionId(),
                  accountId: Value(request.bankAccountId),
                  txnDate: timestamp,
                  type: bank.BankTransactionType.debit.dbValue,
                  category: bank.BankDebitCategory.purchasePayment.dbValue,
                  amount: Value(request.amount),
                  paymentMode: Value(_bankMode(request.paymentMode).dbValue),
                  description: Value(description),
                  partyName: Value(supplier),
                  referenceId: Value(expenseId),
                  referenceType: const Value('STOCK_FUNDING'),
                  chequeNumber: Value(request.paymentMode == PaymentMode.cheque
                      ? chequeNumber
                      : null),
                  chequeStatus: Value(request.paymentMode == PaymentMode.cheque
                      ? bank.ChequeStatus.issued.dbValue
                      : null),
                  chequeDate: Value(request.paymentMode == PaymentMode.cheque
                      ? timestamp
                      : null),
                  isAutoGenerated: const Value(true),
                ),
              );
        }
        await _db.customStatement('''
          INSERT INTO stock_funding_entries
            (cash_transaction_id, bank_transaction_id, metal_type,
             supplier_name, batch_code, created_at)
          VALUES (?, ?, ?, ?, ?, ?)
        ''', [
          cashId,
          bankId,
          request.metal.displayName,
          supplier,
          batchCode == null || batchCode.isEmpty ? null : batchCode,
          DateTime.now().millisecondsSinceEpoch,
        ]);
        return expenseId;
      });
      return StockFundingResult.success(transactionId);
    } on StateError catch (error) {
      return StockFundingResult.failure(error.message);
    } catch (error, stackTrace) {
      AppLogger.error('Stock funding could not be saved.',
          error: error, stackTrace: stackTrace);
      return const StockFundingResult.failure(
          'Stock payment could not be saved. Please try again.');
    }
  }

  Future<void> _validateBatch({
    required String code,
    required String supplier,
    required PurchaseMetalType metal,
  }) async {
    final rows = await _db.customSelect('''
      SELECT pv.entry_origin, pv.party_name, pv.total_paid,
        EXISTS (
          SELECT 1 FROM purchase_voucher_items item
          WHERE item.purchase_voucher_id = pv.id AND item.metal_type = ?
        ) AS matches_metal
      FROM purchase_vouchers pv
      WHERE UPPER(pv.voucher_no) = ? AND pv.status = 'SAVED'
      LIMIT 1
    ''', variables: [
      Variable.withString(metal.displayName),
      Variable.withString(code),
    ]).get();
    if (rows.isEmpty) return; // A later Add Stock batch can use this code.
    final row = rows.single;
    if (row.read<String>('entry_origin') != 'ADD_STOCK') {
      throw StateError(
          'Use Purchase Entry for payments against this purchase voucher.');
    }
    if (row.read<int>('matches_metal') != 1 ||
        row.read<String>('party_name').trim().toLowerCase() !=
            supplier.toLowerCase()) {
      throw StateError('Batch metal or supplier does not match.');
    }
    if (row.read<double>('total_paid') > 0.005) {
      throw StateError('This batch already has a purchase payment.');
    }
  }

  static DateTime _balanceEnd(DateTime date) {
    final nextDay = DateTime(date.year, date.month, date.day + 1);
    final now = DateTime.now();
    return nextDay.isAfter(now)
        ? now
        : nextDay.subtract(const Duration(milliseconds: 1));
  }

  static DateTime _postingDate(DateTime date) {
    final now = DateTime.now();
    return DateTime(
        date.year, date.month, date.day, now.hour, now.minute, now.second);
  }

  static bank.BankPaymentMode _bankMode(PaymentMode mode) => switch (mode) {
        PaymentMode.upi => bank.BankPaymentMode.upi,
        PaymentMode.card => bank.BankPaymentMode.card,
        PaymentMode.bank => bank.BankPaymentMode.neft,
        PaymentMode.cheque => bank.BankPaymentMode.cheque,
        PaymentMode.cash =>
          throw ArgumentError('Cash has no bank payment mode.'),
      };
}
