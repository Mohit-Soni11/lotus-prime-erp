part of '../purchase_entry_repository.dart';

class PurchaseVoucherUnitDraft {
  final String? huid;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double fineWeight;
  final double wastageFineWeight;
  final double valuationFineWeight;
  final double lineAmount;
  final double labourCharge;

  const PurchaseVoucherUnitDraft({
    this.huid,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.fineWeight,
    this.wastageFineWeight = 0.0,
    this.valuationFineWeight = 0.0,
    required this.lineAmount,
    this.labourCharge = 0.0,
  });
}

class PurchaseVoucherPartyDraft {
  final int? customerId;
  final int? supplierId;
  final String name;
  final String? contactName;
  final String? mobile;
  final String? city;
  final String? panNumber;
  final String? gstNumber;

  const PurchaseVoucherPartyDraft({
    this.customerId,
    this.supplierId,
    required this.name,
    this.contactName,
    this.mobile,
    this.city,
    this.panNumber,
    this.gstNumber,
  });
}

class PurchaseVoucherItemDraft {
  final PurchaseMetalType metal;
  final String description;
  final String companyLabel;
  final String segmentLabel;
  final int quantity;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purity;
  final double fineWeight;
  final double wastagePercent;
  final double wastageFineWeight;
  final double valuationFineWeight;
  final double rate;
  final double? makingTotal;
  final double lineAmount;
  final String subCategory;
  final String? huid;
  final List<String> huids;
  final String? hsnCode;
  final double labourCharge;
  final MakingChargesType labourType;
  final String purityLabel;
  final double effectiveRatePerGram;
  final double gstRate;
  final String quantityMode;
  final int packetCount;
  final int piecesPerPacket;
  final PurchaseStockTrackingMode stockTrackingMode;
  final bool weightsAreLineTotals;
  final List<PurchaseVoucherUnitDraft> unitLines;

  const PurchaseVoucherItemDraft({
    required this.metal,
    required this.description,
    this.companyLabel = '',
    this.segmentLabel = '',
    this.quantity = 1,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purity,
    required this.fineWeight,
    this.wastagePercent = 0.0,
    this.wastageFineWeight = 0.0,
    this.valuationFineWeight = 0.0,
    required this.rate,
    this.makingTotal,
    required this.lineAmount,
    this.subCategory = 'Purchase Inward',
    this.huid,
    this.huids = const [],
    this.hsnCode,
    this.labourCharge = 0.0,
    this.labourType = MakingChargesType.perGram,
    this.purityLabel = '',
    this.effectiveRatePerGram = 0.0,
    this.gstRate = 0.0,
    this.quantityMode = 'PIECES',
    this.packetCount = 0,
    this.piecesPerPacket = 1,
    this.stockTrackingMode = PurchaseStockTrackingMode.unit,
    this.weightsAreLineTotals = false,
    this.unitLines = const [],
  });
}

class PurchaseVoucherDraft {
  final int sequenceNo;
  final String voucherNo;
  final String? supplierInvoiceNo;
  final PurchaseSource source;
  final PurchaseVoucherOrigin? entryOrigin;
  final PurchaseTaxType taxType;
  final PurchaseDiscountType discountType;
  final double discountValue;
  final double discountAmount;
  final double grossAmount;
  final double taxableAmount;
  final double gstAmount;
  final double cgstAmount;
  final double sgstAmount;
  final double grandTotal;
  final double cashPaid;
  final double upiPaid;
  final int? upiBankAccountId;
  final double bankPaid;
  final int? bankAccountId;
  final double cardPaid;
  final int? cardBankAccountId;
  final double totalPaid;
  final double balanceDue;
  final double ratePerKg;
  final double metalPaidGrossWeight;
  final double metalPaidPurity;
  final double metalPaidFine;
  final double metalPaidValue;
  final String? dueMode;
  final String? excessMode;
  final DateTime? promiseDate;
  final String? paymentMeta;
  final String? sellerPhotoPath;
  final PurchaseVoucherPartyDraft party;
  final List<PurchaseVoucherItemDraft> items;

  const PurchaseVoucherDraft({
    required this.sequenceNo,
    required this.voucherNo,
    this.supplierInvoiceNo,
    required this.source,
    this.entryOrigin,
    required this.taxType,
    required this.discountType,
    required this.discountValue,
    required this.discountAmount,
    required this.grossAmount,
    required this.taxableAmount,
    required this.gstAmount,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.grandTotal,
    required this.cashPaid,
    this.upiPaid = 0.0,
    this.upiBankAccountId,
    required this.bankPaid,
    this.bankAccountId,
    required this.cardPaid,
    this.cardBankAccountId,
    required this.totalPaid,
    required this.balanceDue,
    this.ratePerKg = 0.0,
    this.metalPaidGrossWeight = 0.0,
    this.metalPaidPurity = 0.0,
    this.metalPaidFine = 0.0,
    this.metalPaidValue = 0.0,
    this.dueMode,
    this.excessMode,
    this.promiseDate,
    this.paymentMeta,
    this.sellerPhotoPath,
    required this.party,
    required this.items,
  });
}

class PurchaseSaveResult {
  final int voucherId;
  final String voucherNo;
  final int stockEntryCount;
  final int stockUnitCount;
  final int huidCount;

  const PurchaseSaveResult({
    required this.voucherId,
    required this.voucherNo,
    required this.stockEntryCount,
    this.stockUnitCount = 0,
    this.huidCount = 0,
  });
}

class PurchasePostingException implements Exception {
  final String message;

  const PurchasePostingException(this.message);

  @override
  String toString() => message;
}

class _PostingVerificationResult {
  final int stockUnitCount;
  final int huidCount;

  const _PostingVerificationResult({
    required this.stockUnitCount,
    required this.huidCount,
  });
}
