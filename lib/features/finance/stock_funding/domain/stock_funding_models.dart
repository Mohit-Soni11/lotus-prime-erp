import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';

class StockFundingBalance {
  const StockFundingBalance({
    required this.total,
    required this.cash,
  });

  final double total;
  final double cash;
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
    this.bankAccountId,
    required this.date,
    required this.supplierName,
    this.batchCode,
    this.chequeNumber,
    this.note,
  });

  final PurchaseMetalType metal;
  final double amount;
  final PaymentMode paymentMode;
  final int? bankAccountId;
  final DateTime date;
  final String supplierName;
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
