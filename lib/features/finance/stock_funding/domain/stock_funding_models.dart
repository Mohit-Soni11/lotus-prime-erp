import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';

class StockFundingAccount {
  const StockFundingAccount({
    required this.id,
    required this.name,
    required this.available,
  });

  final int id;
  final String name;
  final double available;
}

class StockFundingBalance {
  const StockFundingBalance({
    required this.total,
    required this.cash,
    required this.accounts,
  });

  final double total;
  final double cash;
  final List<StockFundingAccount> accounts;

  double availableFor(PaymentMode mode, int? accountId) {
    if (mode == PaymentMode.cash) return cash;
    for (final account in accounts) {
      if (account.id == accountId) return account.available;
    }
    return 0;
  }
}

class StockFundingBatch {
  const StockFundingBatch({
    required this.code,
    required this.supplierName,
    required this.metal,
    required this.createdAt,
  });

  final String code;
  final String supplierName;
  final PurchaseMetalType metal;
  final DateTime createdAt;
}

class StockFundingRequest {
  const StockFundingRequest({
    required this.metal,
    required this.amount,
    required this.paymentMode,
    required this.date,
    required this.supplierName,
    this.bankAccountId,
    this.batchCode,
    this.chequeNumber,
    this.note,
  });

  final PurchaseMetalType metal;
  final double amount;
  final PaymentMode paymentMode;
  final DateTime date;
  final String supplierName;
  final int? bankAccountId;
  final String? batchCode;
  final String? chequeNumber;
  final String? note;
}

class StockFundingResult {
  const StockFundingResult.success(this.transactionId) : error = null;
  const StockFundingResult.failure(this.error) : transactionId = null;

  final String? transactionId;
  final String? error;
  bool get isSuccess => transactionId != null;
}
