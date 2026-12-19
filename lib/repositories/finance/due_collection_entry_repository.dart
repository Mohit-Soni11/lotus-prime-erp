import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:drift/drift.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/due_management/domain/services/bill_due_policy.dart';
import 'package:lotus_erp/features/finance/transactions/domain/services/finance_transaction_numbering.dart';
import 'package:lotus_erp/features/sales_pos/application/documents/sales_invoice_payment_revision_service.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import '../../models/finance/due_collection_entry/due_collection_entry_model.dart';
import '../setting/shop_setup/shop_session_manager.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
import '../../features/customer/category/data/customer_due_evidence_store.dart';

class DueCollectionEntryRepository {
  final AppDatabase _db;
  late final FinanceTransactionNumbering _numbering;
  late final SalesInvoicePaymentRevisionService _paymentRevisionService;
  final ShopDatabaseHelper _shopDbHelper = ShopDatabaseHelper();
  static const String _legacyAutoCollectionAccountNumber =
      'LOTUS-DUE-COLLECTION-LEDGER';

  DueCollectionEntryRepository({
    AppDatabase? db,
    IssuedInvoiceArchive issuedInvoiceArchive = const IssuedInvoiceArchive(),
  }) : _db = db ?? AppDatabase() {
    _numbering = FinanceTransactionNumbering(_db);
    _paymentRevisionService = SalesInvoicePaymentRevisionService(
      database: _db,
      archive: issuedInvoiceArchive,
    );
  }

  Future<List<DueCollectionBillModel>> fetchDueBills() async {
    try {
      final rows = await _baseDueQuery().get();
      return _mapDueRows(rows);
    } catch (e) {
      AppLogger.debug('DueCollectionEntryRepository.fetchDueBills error: $e');
      return [];
    }
  }

  Stream<List<DueCollectionBillModel>> watchDueBills() {
    return _baseDueQuery().watch().map<List<DueCollectionBillModel>>(
          (rows) => _mapDueRows(rows.cast<TypedResult>()),
        );
  }

  Future<List<DueCollectionBankAccountModel>> fetchBankAccounts() async {
    try {
      final rows = await (_db.select(_db.bankAccounts)
            ..where((tbl) => tbl.isActive.equals(true))
            ..orderBy([
              (tbl) => OrderingTerm.desc(tbl.isPrimary),
              (tbl) => OrderingTerm.asc(tbl.accountName),
            ]))
          .get();
      return rows
          .where(_isRealPaymentAccount)
          .map(
            (row) => DueCollectionBankAccountModel(
              id: row.id,
              accountName: row.accountName,
              bankName: row.bankName,
              holderName: row.holderName,
              accountNumber: row.accountNumber,
              upiId: row.upiId,
              isPrimary: row.isPrimary,
            ),
          )
          .toList();
    } catch (e) {
      AppLogger.debug(
          'DueCollectionEntryRepository.fetchBankAccounts error: $e');
      return [];
    }
  }

  Future<int?> createPaymentAccount({
    required String accountName,
    required String bankName,
    required String accountNumber,
    String? holderName,
    String? ifscCode,
    String? branchName,
    String? upiId,
    bool isPrimary = false,
  }) async {
    final cleanAccountNumber = accountNumber.trim();
    if (cleanAccountNumber.isEmpty) return null;

    try {
      late final int accountId;
      await _db.transaction(() async {
        if (isPrimary) {
          await (_db.update(_db.bankAccounts))
              .write(const BankAccountsCompanion(isPrimary: Value(false)));
        }

        final existing = await (_db.select(_db.bankAccounts)
              ..where((tbl) => tbl.accountNumber.equals(cleanAccountNumber))
              ..limit(1))
            .getSingleOrNull();

        final companion = BankAccountsCompanion(
          accountName: Value(accountName.trim().isEmpty
              ? 'Collection Account'
              : accountName.trim()),
          bankName: Value(bankName.trim().isEmpty ? 'Bank' : bankName.trim()),
          holderName: Value(_nullable(holderName)),
          accountNumber: Value(cleanAccountNumber),
          ifscCode: Value(_nullable(ifscCode)?.toUpperCase()),
          branchName: Value(_nullable(branchName)),
          upiId: Value(_nullable(upiId)),
          accountType: const Value('CURRENT'),
          openingBalance:
              existing == null ? const Value(0) : const Value.absent(),
          isActive: const Value(true),
          isPrimary: Value(isPrimary || existing?.isPrimary == true),
          colorHex: const Value('#D4AF37'),
          activeSince:
              existing == null ? Value(DateTime.now()) : const Value.absent(),
        );

        if (existing != null) {
          await (_db.update(_db.bankAccounts)
                ..where((tbl) => tbl.id.equals(existing.id)))
              .write(companion);
          accountId = existing.id;
        } else {
          accountId = await _db.into(_db.bankAccounts).insert(companion);
        }
      });

      await _syncPaymentAccountToShopProfile(
        financeAccountId: accountId,
        accountName: accountName,
        bankName: bankName,
        accountNumber: cleanAccountNumber,
        holderName: holderName,
        ifscCode: ifscCode,
        branchName: branchName,
        upiId: upiId,
        isPrimary: isPrimary,
      );
      return accountId;
    } catch (e) {
      AppLogger.debug(
          'DueCollectionEntryRepository.createPaymentAccount error: $e');
      return null;
    }
  }

  Future<bool> updatePaymentAccountUpi({
    required int accountId,
    required String upiId,
  }) async {
    final cleanUpi = upiId.trim();
    if (cleanUpi.isEmpty) return false;

    try {
      final account = await (_db.select(_db.bankAccounts)
            ..where((tbl) => tbl.id.equals(accountId))
            ..limit(1))
          .getSingleOrNull();
      if (account == null) return false;

      await (_db.update(_db.bankAccounts)
            ..where((tbl) => tbl.id.equals(accountId)))
          .write(BankAccountsCompanion(upiId: Value(cleanUpi)));

      await _syncPaymentAccountToShopProfile(
        financeAccountId: account.id,
        accountName: account.accountName,
        bankName: account.bankName,
        accountNumber: account.accountNumber,
        holderName: account.holderName,
        ifscCode: account.ifscCode,
        branchName: account.branchName,
        upiId: cleanUpi,
        isPrimary: account.isPrimary,
      );
      return true;
    } catch (e) {
      AppLogger.debug(
          'DueCollectionEntryRepository.updatePaymentAccountUpi error: $e');
      return false;
    }
  }

  Future<DueCollectionSaveResult> saveCollection({
    required int billId,
    required double amount,
    required double discountAmount,
    required DueCollectionPaymentMode mode,
    required int? bankAccountId,
    required DateTime? nextPromiseDate,
    required String notes,
  }) async {
    if (!amount.isFinite ||
        !discountAmount.isFinite ||
        !RupeePrecision.canRepresent(amount) ||
        !RupeePrecision.canRepresent(discountAmount) ||
        (RupeePrecision.round(amount) - amount).abs() > 1e-7 ||
        (RupeePrecision.round(discountAmount) - discountAmount).abs() > 1e-7) {
      return const DueCollectionSaveResult(
          success: false,
          message: 'Enter valid amounts with at most two decimal places.');
    }
    if (amount <= 0 || RupeePrecision.paise(amount) == 0) {
      return const DueCollectionSaveResult(
        success: false,
        message: 'Enter collection amount.',
      );
    }
    if (discountAmount < 0) {
      return const DueCollectionSaveResult(
        success: false,
        message: 'Discount cannot be negative.',
      );
    }

    try {
      final dueEvidence = CustomerDueEvidenceStore(_db);
      await dueEvidence.ensureSchema();
      final result = await _db.transaction(() async {
        final bill = await (_db.select(_db.bills)
              ..where((b) => b.id.equals(billId)))
            .getSingleOrNull();
        if (bill == null) {
          return const DueCollectionSaveResult(
            success: false,
            message: 'Selected bill was not found.',
          );
        }

        final currentDue = BillDuePolicy.financeDue(bill);
        final discount = RupeePrecision.round(discountAmount);
        final settlement =
            RupeePrecision.paise(amount) + RupeePrecision.paise(discount);
        if (currentDue <= RupeePrecision.tolerance) {
          return const DueCollectionSaveResult(
            success: false,
            message: 'This bill is already clear.',
          );
        }
        if (settlement > RupeePrecision.paise(currentDue)) {
          return DueCollectionSaveResult(
            success: false,
            message:
                'Amount + discount cannot be more than due Rs ${currentDue.toStringAsFixed(2)}.',
          );
        }

        final resolvedBankAccountId = bankAccountId;
        if (mode.usesBankLedger) {
          if (resolvedBankAccountId == null) {
            return const DueCollectionSaveResult(
              success: false,
              message: 'Please set your bank/UPI details first.',
            );
          }
          final selected = await (_db.select(_db.bankAccounts)
                ..where((row) =>
                    row.id.equals(resolvedBankAccountId) &
                    row.isActive.equals(true)))
              .getSingleOrNull();
          if (selected == null) {
            return const DueCollectionSaveResult(
              success: false,
              message: 'Select an active bank account in Shop Profile.',
            );
          }
        }

        final newDue = (RupeePrecision.paise(currentDue) - settlement) / 100;
        final newPaid = RupeePrecision.round(bill.paidAmount + amount);
        final newDiscount = RupeePrecision.round(bill.discount + discount);
        final newFinal = RupeePrecision.round(newPaid + newDue);
        final newStatus =
            newDue <= RupeePrecision.tolerance ? 'PAID' : 'PARTIAL';
        final now = DateTime.now();
        final partyName = _firstText([bill.customerName, 'Walk-in Customer']);
        final narration = _buildNarration(
          bill.billNo,
          notes,
          discount,
          newDue <= RupeePrecision.tolerance ? null : nextPromiseDate,
        );

        await (_db.update(_db.bills)..where((b) => b.id.equals(bill.id))).write(
          BillsCompanion(
            discount: Value(newDiscount),
            finalAmount: Value(newFinal),
            paidAmount: Value(newPaid),
            dueAmount: Value(newDue),
            paymentStatus: Value(newStatus),
            promiseDate: Value(
                newDue <= RupeePrecision.tolerance ? null : nextPromiseDate),
            updatedAt: Value(now),
          ),
        );
        await dueEvidence.recordCollection(
          billId: bill.id,
          customerId: bill.customerId,
          originalPromise: bill.promiseDate,
          collectedAt: now,
          settled: newDue <= RupeePrecision.tolerance,
        );

        final receiptNo = mode == DueCollectionPaymentMode.cash
            ? await _insertCashReceipt(
                amount: amount,
                mode: mode,
                billNo: bill.billNo,
                partyName: partyName,
                txnDate: now,
                narration: narration,
              )
            : await _insertBankReceipt(
                accountId: resolvedBankAccountId!,
                amount: amount,
                mode: mode,
                billNo: bill.billNo,
                partyName: partyName,
                txnDate: now,
                narration: narration,
              );

        final discountText = discount > RupeePrecision.tolerance
            ? ' Discount Rs ${discount.toStringAsFixed(2)} applied.'
            : '';
        return DueCollectionSaveResult(
          success: true,
          receiptNo: receiptNo,
          message: newDue <= RupeePrecision.tolerance
              ? 'Due cleared for ${bill.billNo}. Receipt $receiptNo saved.$discountText'
              : 'Partial due collected for ${bill.billNo}. Balance Rs ${newDue.toStringAsFixed(2)}.$discountText',
        );
      });
      if (!result.success) return result;

      try {
        final bill = await (_db.select(_db.bills)
              ..where((row) => row.id.equals(billId)))
            .getSingleOrNull();
        if (bill == null) return result;
        await _paymentRevisionService.synchronize(bill.id, bill.billNo);
        return result;
      } catch (error, stackTrace) {
        AppLogger.error(
          'Due collection saved but sales PDF revision failed.',
          error: error,
          stackTrace: stackTrace,
        );
        return DueCollectionSaveResult(
          success: true,
          receiptNo: result.receiptNo,
          message:
              '${result.message} Invoice PDF update is pending and will retry when opened.',
        );
      }
    } catch (e) {
      AppLogger.debug('DueCollectionEntryRepository.saveCollection error: $e');
      return const DueCollectionSaveResult(
        success: false,
        message: 'Could not save due collection.',
      );
    }
  }

  _baseDueQuery() {
    final query = _db.select(_db.bills).join([
      leftOuterJoin(
        _db.customers,
        _db.customers.id.equalsExp(_db.bills.customerId),
      ),
    ])
      ..where(_db.bills.status.isIn(BillDuePolicy.eligibleBillStatuses))
      ..orderBy([
        OrderingTerm.desc(_db.bills.billDate),
        OrderingTerm.desc(_db.bills.id),
      ]);
    return query;
  }

  List<DueCollectionBillModel> _mapDueRows(List<TypedResult> rows) {
    final bills = <DueCollectionBillModel>[];
    for (final row in rows) {
      final bill = row.readTable(_db.bills);
      final customer = row.readTableOrNull(_db.customers);
      final due = BillDuePolicy.financeDue(bill);
      if (due <= BillDuePolicy.financeVisibilityTolerance) continue;

      final city = _firstText([customer?.city, '']);
      bills.add(
        DueCollectionBillModel(
          id: bill.id,
          billNo: bill.billNo,
          customerId: bill.customerId,
          customerName: _firstText(
              [customer?.name, bill.customerName, 'Walk-in Customer']),
          mobile: _firstText([customer?.mobile, bill.mobile, '-']),
          city: city,
          address: _addressFor(customer, city),
          billDate: bill.billDate,
          promiseDate: bill.promiseDate,
          finalAmount: bill.finalAmount,
          discountAmount: bill.discount,
          paidAmount: bill.paidAmount,
          dueAmount: due,
          paymentStatus: bill.paymentStatus,
          billingMode: bill.billingMode,
          billType: bill.billType,
        ),
      );
    }

    bills.sort((a, b) {
      final dateCompare = b.billDate.compareTo(a.billDate);
      if (dateCompare != 0) return dateCompare;
      return b.id.compareTo(a.id);
    });
    return bills;
  }

  Future<String> _insertCashReceipt({
    required double amount,
    required DueCollectionPaymentMode mode,
    required String billNo,
    required String partyName,
    required DateTime txnDate,
    required String narration,
  }) async {
    return _retryTransactionInsert((attempt) async {
      final txnId = await _numbering.nextCashTransactionId(offset: attempt);
      await _db.into(_db.cashTransactions).insert(
            CashTransactionsCompanion.insert(
              txnId: txnId,
              txnDate: txnDate,
              type: 'INCOME',
              category: 'DUE_COLLECTION',
              amount: Value(amount),
              paymentMode: Value(mode.dbValue),
              description: Value(narration),
              referenceId: Value(_buildReferenceId(billNo, mode.dbValue)),
              referenceType: const Value('BILL'),
              partyName: Value(partyName),
              isAutoGenerated: const Value(true),
              isVoided: const Value(false),
            ),
          );
      return txnId;
    });
  }

  Future<String> _insertBankReceipt({
    required int accountId,
    required double amount,
    required DueCollectionPaymentMode mode,
    required String billNo,
    required String partyName,
    required DateTime txnDate,
    required String narration,
  }) async {
    return _retryTransactionInsert((attempt) async {
      final txnId = await _numbering.nextBankTransactionId(offset: attempt);
      await _db.into(_db.bankTransactions).insert(
            BankTransactionsCompanion.insert(
              txnId: txnId,
              accountId: Value(accountId),
              txnDate: txnDate,
              type: 'CREDIT',
              category: 'DUE_COLLECTION',
              amount: Value(amount),
              paymentMode: Value(_bankPaymentMode(mode)),
              description: Value(narration),
              referenceId: Value(_buildReferenceId(billNo, mode.dbValue)),
              referenceType: const Value('BILL'),
              partyName: Value(partyName),
              isAutoGenerated: const Value(true),
              isVoided: const Value(false),
            ),
          );
      return txnId;
    });
  }

  Future<String> _retryTransactionInsert(
    Future<String> Function(int attempt) insert,
  ) async {
    Object? lastError;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        return await insert(attempt);
      } catch (error) {
        lastError = error;
      }
    }
    throw StateError('Could not allocate a unique finance transaction ID: '
        '$lastError');
  }

  String _buildReferenceId(String billNo, String paymentMode) =>
      '$billNo#DUE#$paymentMode';

  Future<void> _syncPaymentAccountToShopProfile({
    required int financeAccountId,
    required String accountName,
    required String bankName,
    required String accountNumber,
    required String? holderName,
    required String? ifscCode,
    required String? branchName,
    required String? upiId,
    required bool isPrimary,
  }) async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final db = await _shopDbHelper.database;
      final existingRows = await db.query(
        'shop_bank_accounts',
        where: 'tenant_id = ? AND acc = ?',
        whereArgs: [tenantId, accountNumber],
        limit: 1,
      );
      final existing = existingRows.isEmpty ? null : existingRows.first;
      final rowId = isPrimary
          ? 'primary_1'
          : existing?['id']?.toString() ?? 'finance_$financeAccountId';
      final title = isPrimary
          ? 'Primary Operating Account'
          : (accountName.trim().isEmpty
              ? 'Additional Account'
              : accountName.trim());

      await db.insert(
        'shop_bank_accounts',
        {
          'id': rowId,
          'tenant_id': tenantId,
          'title': title,
          'holder': _nullable(holderName) ?? '',
          'bank': bankName.trim(),
          'type': 'Current',
          'acc': accountNumber,
          'ifsc': _nullable(ifscCode) ?? '',
          'branch': _nullable(branchName) ?? '',
          'upi': _nullable(upiId) ?? '',
          'qr_image_path': existing?['qr_image_path'],
          'is_active': 1,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );

      if (isPrimary) {
        final existingProfile =
            await (_db.select(_db.shopProfiles)..limit(1)).getSingleOrNull();
        final companion = ShopProfilesCompanion(
          bankHolderName: Value(_nullable(holderName)),
          bankName: Value(bankName.trim()),
          bankAccNo: Value(accountNumber),
          bankIfsc: Value(_nullable(ifscCode)),
          upiId: Value(_nullable(upiId)),
        );
        if (existingProfile != null) {
          await (_db.update(_db.shopProfiles)
                ..where((tbl) => tbl.id.equals(existingProfile.id)))
              .write(companion);
        }
      }
    } catch (e) {
      AppLogger.debug(
          'DueCollectionEntryRepository._syncPaymentAccountToShopProfile error: $e');
    }
  }

  bool _isRealPaymentAccount(BankAccount account) {
    return account.accountNumber != _legacyAutoCollectionAccountNumber &&
        account.accountName.trim().toLowerCase() != 'counter collection';
  }

  String _buildNarration(
    String billNo,
    String notes,
    double discountAmount,
    DateTime? nextPromiseDate,
  ) {
    final parts = <String>['Due collection against $billNo'];
    if (discountAmount > RupeePrecision.tolerance) {
      parts.add('Discount Rs ${discountAmount.toStringAsFixed(2)}');
    }
    if (nextPromiseDate != null) {
      parts.add('Next promise ${_formatDate(nextPromiseDate)}');
    }
    final cleanNotes = notes.trim();
    if (cleanNotes.isNotEmpty) parts.add(cleanNotes);
    return parts.join(' - ');
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _bankPaymentMode(DueCollectionPaymentMode mode) {
    switch (mode) {
      case DueCollectionPaymentMode.upi:
        return 'UPI';
      case DueCollectionPaymentMode.card:
        return 'CARD';
      case DueCollectionPaymentMode.cheque:
        return 'CHEQUE';
      case DueCollectionPaymentMode.bank:
        return 'NEFT';
      case DueCollectionPaymentMode.cash:
        return 'CASH_DEPOSIT';
    }
  }

  String _addressFor(Customer? customer, String city) {
    if (customer == null) return city;
    final parts = [
      customer.addressLine1,
      customer.addressLine2,
      customer.city,
      customer.state,
      customer.pincode,
    ]
        .where((part) => part != null && part.trim().isNotEmpty)
        .map((part) => part!.trim())
        .toList();
    return parts.isEmpty ? city : parts.join(', ');
  }

  String _firstText(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return '-';
  }

  String? _nullable(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
