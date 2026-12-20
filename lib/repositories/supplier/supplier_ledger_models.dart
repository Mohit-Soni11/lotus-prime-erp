part of 'supplier_repository.dart';

class SupplierLedgerSnapshot {
  final int supplierId;
  final String supplierName;
  final double openingBalance;
  final double voucherDueTotal;
  final double oldDueAdjustedTotal;
  final double outstandingDue;
  final List<SupplierPurchaseHistoryItem> history;

  const SupplierLedgerSnapshot({
    required this.supplierId,
    required this.supplierName,
    required this.openingBalance,
    required this.voucherDueTotal,
    required this.oldDueAdjustedTotal,
    required this.outstandingDue,
    required this.history,
  });

  bool get hasOutstandingDue => outstandingDue > 0.005;
}

class SupplierPurchaseHistoryItem {
  final int voucherId;
  final String voucherNo;
  final String? supplierInvoiceNo;
  final String taxType;
  final String purchaseCategory;
  final String inputCreditStatus;
  final String partyName;
  final double grossAmount;
  final double grandTotal;
  final double totalPaid;
  final double balanceDue;
  final double ratePerKg;
  final double metalPaidGrossWeight;
  final double metalPaidPurity;
  final double metalPaidFine;
  final double metalPaidValue;
  final double metalFineDue;
  final double metalFineDueValue;
  final double metalFineCredit;
  final double metalFineCreditValue;
  final String? dueMode;
  final String? excessMode;
  final DateTime? promiseDate;
  final String paymentStatus;
  final int stockEntryCount;
  final DateTime createdAt;
  final String? billPhotoPath;
  final double oldDueBefore;
  final double oldDueAdjustedAmount;
  final int metalLineCount;

  const SupplierPurchaseHistoryItem({
    required this.voucherId,
    required this.voucherNo,
    this.supplierInvoiceNo,
    required this.taxType,
    required this.purchaseCategory,
    required this.inputCreditStatus,
    required this.partyName,
    required this.grossAmount,
    required this.grandTotal,
    required this.totalPaid,
    required this.balanceDue,
    required this.ratePerKg,
    required this.metalPaidGrossWeight,
    required this.metalPaidPurity,
    required this.metalPaidFine,
    required this.metalPaidValue,
    this.metalFineDue = 0.0,
    this.metalFineDueValue = 0.0,
    this.metalFineCredit = 0.0,
    this.metalFineCreditValue = 0.0,
    this.dueMode,
    this.excessMode,
    this.promiseDate,
    required this.paymentStatus,
    required this.stockEntryCount,
    required this.createdAt,
    this.billPhotoPath,
    this.oldDueBefore = 0.0,
    this.oldDueAdjustedAmount = 0.0,
    this.metalLineCount = 0,
  });

  bool get hasBillPhoto => billPhotoPath != null && billPhotoPath!.isNotEmpty;
  bool get isGstPurchase =>
      purchaseCategory.trim().toUpperCase() == 'GST_PURCHASE' ||
      taxType.trim().toUpperCase() == 'GST';
  bool get isInputCreditEligible =>
      inputCreditStatus.trim().toUpperCase() == 'ITC_ELIGIBLE';
}
