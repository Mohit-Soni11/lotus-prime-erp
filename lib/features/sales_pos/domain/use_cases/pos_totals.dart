part of 'calculate_pos_totals.dart';

class PosTotalsInput {
  const PosTotalsInput({
    required this.saleItems,
    required this.tradeInItems,
    required this.billingMode,
    required this.billType,
    this.gstPricingMode = GstPricingMode.exclusive,
    required this.tradeInMode,
    required this.discountType,
    required this.discountInput,
    this.metalDiscounts = const {},
    required this.cashInput,
    required this.upiInput,
    required this.cardInput,
    required this.advanceInput,
    this.laterReceipts = 0,
    required this.goldBhawInput,
    required this.silverBhawInput,
    required this.platinumBhawInput,
    required this.diamondBhawInput,
    required this.metalGstRates,
    required this.defaultJewelleryGstRate,
    required this.makingGstRate,
    required this.roundOffGstAmount,
    this.amountTolerance = 0.005,
  });

  final List<SaleItemModel> saleItems;
  final List<TradeInItemModel> tradeInItems;
  final BillingMode billingMode;
  final BillType billType;
  final GstPricingMode gstPricingMode;
  final TradeInAdjustMode tradeInMode;
  final DiscountType discountType;
  final double discountInput;
  final Map<MetalType, double> metalDiscounts;
  final double cashInput;
  final double upiInput;
  final double cardInput;
  final double advanceInput;
  final double laterReceipts;
  final double goldBhawInput;
  final double silverBhawInput;
  final double platinumBhawInput;
  final double diamondBhawInput;
  final Map<MetalType, double> metalGstRates;
  final double defaultJewelleryGstRate;
  final double makingGstRate;
  final bool roundOffGstAmount;
  final double amountTolerance;
}

class PosTotals {
  const PosTotals({
    required this.totalGoldWt,
    required this.totalSilverWt,
    required this.totalPlatinumWt,
    required this.totalDiamondWt,
    required this.totalGoldAmount,
    required this.totalSilverAmount,
    required this.totalPlatinumAmount,
    required this.totalDiamondAmount,
    required this.totalTradeInAmount,
    required this.tradeInCashDeduction,
    required this.pureGoldAmount,
    required this.pureSilverAmount,
    required this.purePlatinumAmount,
    required this.pureDiamondAmount,
    required this.goldSoldFine,
    required this.silverSoldFine,
    required this.platinumSoldFine,
    required this.diamondSoldFine,
    required this.goldJamaFine,
    required this.silverJamaFine,
    required this.platinumJamaFine,
    required this.diamondJamaFine,
    required this.goldNetFine,
    required this.silverNetFine,
    required this.platinumNetFine,
    required this.diamondNetFine,
    required this.goldBhawAmount,
    required this.silverBhawAmount,
    required this.platinumBhawAmount,
    required this.diamondBhawAmount,
    required this.goldMakingCharge,
    required this.silverMakingCharge,
    required this.platinumMakingCharge,
    required this.diamondMakingCharge,
    required this.totalMakingCharge,
    required this.grossAmount,
    required this.discountAmount,
    required this.taxableAmount,
    required this.goldGst,
    required this.silverGst,
    required this.platinumGst,
    required this.diamondGst,
    required this.metalTaxBreakdowns,
    required this.totalGst,
    required this.cgst,
    required this.sgst,
    required this.grandTotal,
    required this.roundOffAmount,
    required this.finalPayableAmount,
    required this.cashPaidAmount,
    required this.upiPaidAmount,
    required this.cardPaidAmount,
    required this.advancePaidAmount,
    required this.totalPaid,
    required this.balanceDue,
    required this.changeReturnAmount,
    required this.invoiceTotalPaid,
    required this.invoiceBalanceDue,
    required this.changeCreditSourcePaymentMode,
  });

  final double totalGoldWt;
  final double totalSilverWt;
  final double totalPlatinumWt;
  final double totalDiamondWt;
  final double totalGoldAmount;
  final double totalSilverAmount;
  final double totalPlatinumAmount;
  final double totalDiamondAmount;
  final double totalTradeInAmount;
  final double tradeInCashDeduction;
  final double pureGoldAmount;
  final double pureSilverAmount;
  final double purePlatinumAmount;
  final double pureDiamondAmount;
  final double goldSoldFine;
  final double silverSoldFine;
  final double platinumSoldFine;
  final double diamondSoldFine;
  final double goldJamaFine;
  final double silverJamaFine;
  final double platinumJamaFine;
  final double diamondJamaFine;
  final double goldNetFine;
  final double silverNetFine;
  final double platinumNetFine;
  final double diamondNetFine;
  final double goldBhawAmount;
  final double silverBhawAmount;
  final double platinumBhawAmount;
  final double diamondBhawAmount;
  final double goldMakingCharge;
  final double silverMakingCharge;
  final double platinumMakingCharge;
  final double diamondMakingCharge;
  final double totalMakingCharge;
  final double grossAmount;
  final double discountAmount;
  final double taxableAmount;
  final double goldGst;
  final double silverGst;
  final double platinumGst;
  final double diamondGst;
  final Map<MetalType, PosMetalTaxBreakdown> metalTaxBreakdowns;
  final double totalGst;
  final double cgst;
  final double sgst;
  final double grandTotal;
  final double roundOffAmount;
  final double finalPayableAmount;
  final double cashPaidAmount;
  final double upiPaidAmount;
  final double cardPaidAmount;
  final double advancePaidAmount;
  final double totalPaid;
  final double balanceDue;
  final double changeReturnAmount;
  final double invoiceTotalPaid;
  final double invoiceBalanceDue;
  final PaymentMode? changeCreditSourcePaymentMode;
}
