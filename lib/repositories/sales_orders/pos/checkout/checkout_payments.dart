part of '../pos_checkout_repository.dart';

class _CheckoutPayments {
  _CheckoutPayments(this._db);
  final AppDatabase _db;
  late final _numbering = FinanceTransactionNumbering(_db);
  Future<void> _postSalePaymentLedgerEntries({
    required PosInvoiceModel invoice,
    required String billNumber,
  }) async {
    final customerName = invoice.customerName.trim().isEmpty
        ? 'Walk-in Customer'
        : invoice.customerName.trim();

    if (invoice.cashPaid > 0) {
      await _insertCashIncome(
        amount: invoice.cashPaid,
        paymentMode: cash_book.PaymentMode.cash,
        billNumber: billNumber,
        partyName: customerName,
        txnDate: invoice.invoiceDate,
      );
    }

    if (invoice.upiPaid > 0) {
      await _insertBankIncome(
        accountId: await _requireActiveBankAccount(invoice.upiBankAccountId),
        amount: invoice.upiPaid,
        paymentMode: bank_book.BankPaymentMode.upi,
        billNumber: billNumber,
        partyName: customerName,
        txnDate: invoice.invoiceDate,
      );
    }

    if (invoice.cardPaid > 0) {
      await _insertBankIncome(
        accountId: await _requireActiveBankAccount(invoice.cardBankAccountId),
        amount: invoice.cardPaid,
        paymentMode: bank_book.BankPaymentMode.card,
        billNumber: billNumber,
        partyName: customerName,
        txnDate: invoice.invoiceDate,
      );
    }
  }

  Future<void> _postCustomerRefundPayableEntry({
    required PosInvoiceModel invoice,
    required String billNumber,
    required int? customerId,
  }) async {
    final amount = _roundMoney(invoice.changeSettlementAmount);
    if (invoice.changeSettlementMethod != RefundMethod.refundPayable ||
        amount <= 0.005) {
      return;
    }
    if (customerId == null) {
      throw StateError(
        'Select a customer before adding excess payment to customer refund payable.',
      );
    }

    final customerName = invoice.customerName.trim().isEmpty
        ? 'Walk-in Customer'
        : invoice.customerName.trim();
    final sourceReference = _buildRefundPayableReferenceId(billNumber);
    final paymentMode = invoice.changeSettlementPaymentMode ?? PaymentMode.cash;

    await _db.into(_db.customerRefundPayables).insert(
          CustomerRefundPayablesCompanion.insert(
            customerId: customerId,
            entryType: 'CREDIT',
            sourceType: 'POS_REFUND_PAYABLE',
            sourceReference: Value(sourceReference),
            amount: Value(amount),
            paymentMode: Value(paymentMode.displayName),
            notes: Value(
              'Excess payment kept as customer refund payable against $billNumber',
            ),
            entryDate: Value(invoice.invoiceDate),
            isVoided: const Value(false),
          ),
        );

    await _postRefundPayableFinanceEntry(
      amount: amount,
      paymentMode: paymentMode,
      billNumber: billNumber,
      sourceReference: sourceReference,
      partyName: customerName,
      txnDate: invoice.invoiceDate,
      accountId: switch (paymentMode) {
        PaymentMode.upi => invoice.upiBankAccountId,
        PaymentMode.card => invoice.cardBankAccountId,
        _ => null,
      },
    );
  }

  Future<void> _postRefundPayableFinanceEntry({
    required double amount,
    required PaymentMode paymentMode,
    required String billNumber,
    required String sourceReference,
    required String partyName,
    required DateTime txnDate,
    int? accountId,
  }) async {
    switch (paymentMode) {
      case PaymentMode.cash:
        await _insertCashIncome(
          amount: amount,
          paymentMode: cash_book.PaymentMode.cash,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: cash_book.IncomeCategory.advanceBooking,
          description: 'Customer refund payable against $billNumber',
          referenceId: '$sourceReference#CASH',
          referenceType: 'CUSTOMER_REFUND_PAYABLE',
        );
        break;
      case PaymentMode.upi:
        await _insertBankIncome(
          accountId: await _requireActiveBankAccount(accountId),
          amount: amount,
          paymentMode: bank_book.BankPaymentMode.upi,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: bank_book.BankCreditCategory.advanceReceived,
          description: 'Customer refund payable against $billNumber',
          referenceId: '$sourceReference#UPI',
          referenceType: 'CUSTOMER_REFUND_PAYABLE',
        );
        break;
      case PaymentMode.card:
        await _insertBankIncome(
          accountId: await _requireActiveBankAccount(accountId),
          amount: amount,
          paymentMode: bank_book.BankPaymentMode.card,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: bank_book.BankCreditCategory.advanceReceived,
          description: 'Customer refund payable against $billNumber',
          referenceId: '$sourceReference#CARD',
          referenceType: 'CUSTOMER_REFUND_PAYABLE',
        );
        break;
      case PaymentMode.advance:
        break;
    }
  }

  Future<void> _postCustomerChangeReturnFinanceEntries({
    required PosInvoiceModel invoice,
    required String billNumber,
  }) async {
    final amount = _roundMoney(invoice.changeSettlementAmount);
    final returnMethod = invoice.changeSettlementMethod;
    if (returnMethod == null ||
        returnMethod == RefundMethod.refundPayable ||
        amount <= 0.005) {
      return;
    }

    final returnPaymentMode = switch (returnMethod) {
      RefundMethod.cash => PaymentMode.cash,
      RefundMethod.upi => PaymentMode.upi,
      RefundMethod.refundPayable => PaymentMode.cash,
    };
    final sourcePaymentMode =
        invoice.changeSettlementPaymentMode ?? returnPaymentMode;

    if (sourcePaymentMode == returnPaymentMode) {
      return;
    }

    final customerName = invoice.customerName.trim().isEmpty
        ? 'Walk-in Customer'
        : invoice.customerName.trim();
    final sourceReference = _buildCustomerChangeReferenceId(billNumber);

    await _postChangeSourceInflow(
      amount: amount,
      paymentMode: sourcePaymentMode,
      billNumber: billNumber,
      sourceReference: sourceReference,
      partyName: customerName,
      txnDate: invoice.invoiceDate,
      accountId: switch (sourcePaymentMode) {
        PaymentMode.upi => invoice.upiBankAccountId,
        PaymentMode.card => invoice.cardBankAccountId,
        _ => null,
      },
    );
    await _postChangeReturnOutflow(
      amount: amount,
      paymentMode: returnPaymentMode,
      billNumber: billNumber,
      sourceReference: sourceReference,
      partyName: customerName,
      txnDate: invoice.invoiceDate,
      accountId: invoice.refundBankAccountId,
    );
  }

  Future<void> _postChangeSourceInflow({
    required double amount,
    required PaymentMode paymentMode,
    required String billNumber,
    required String sourceReference,
    required String partyName,
    required DateTime txnDate,
    int? accountId,
  }) async {
    switch (paymentMode) {
      case PaymentMode.cash:
        await _insertCashIncome(
          amount: amount,
          paymentMode: cash_book.PaymentMode.cash,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: cash_book.IncomeCategory.miscIncome,
          description: 'Excess cash received before change return',
          referenceId: '$sourceReference#SOURCE_CASH',
          referenceType: 'CUSTOMER_CHANGE',
        );
        break;
      case PaymentMode.upi:
        await _insertBankIncome(
          accountId: await _requireActiveBankAccount(accountId),
          amount: amount,
          paymentMode: bank_book.BankPaymentMode.upi,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: bank_book.BankCreditCategory.miscCredit,
          description: 'Excess UPI received before change return',
          referenceId: '$sourceReference#SOURCE_UPI',
          referenceType: 'CUSTOMER_CHANGE',
        );
        break;
      case PaymentMode.card:
        await _insertBankIncome(
          accountId: await _requireActiveBankAccount(accountId),
          amount: amount,
          paymentMode: bank_book.BankPaymentMode.card,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: bank_book.BankCreditCategory.miscCredit,
          description: 'Excess card payment received before change return',
          referenceId: '$sourceReference#SOURCE_CARD',
          referenceType: 'CUSTOMER_CHANGE',
        );
        break;
      case PaymentMode.advance:
        break;
    }
  }

  Future<void> _postChangeReturnOutflow({
    required double amount,
    required PaymentMode paymentMode,
    required String billNumber,
    required String sourceReference,
    required String partyName,
    required DateTime txnDate,
    int? accountId,
  }) async {
    switch (paymentMode) {
      case PaymentMode.cash:
        await _insertCashExpense(
          amount: amount,
          paymentMode: cash_book.PaymentMode.cash,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: cash_book.ExpenseCategory.miscExpense,
          description: 'Change returned to customer in cash',
          referenceId: '$sourceReference#RETURN_CASH',
          referenceType: 'CUSTOMER_CHANGE',
        );
        break;
      case PaymentMode.upi:
        await _insertBankDebit(
          accountId: await _requireActiveBankAccount(accountId),
          amount: amount,
          paymentMode: bank_book.BankPaymentMode.upi,
          billNumber: billNumber,
          partyName: partyName,
          txnDate: txnDate,
          category: bank_book.BankDebitCategory.miscDebit,
          description: 'Change returned to customer through UPI',
          referenceId: '$sourceReference#RETURN_UPI',
          referenceType: 'CUSTOMER_CHANGE',
        );
        break;
      case PaymentMode.card:
      case PaymentMode.advance:
        break;
    }
  }
}
