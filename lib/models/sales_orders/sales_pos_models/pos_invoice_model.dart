import 'package:lotus_erp/core/domain/rupee_precision.dart';
// ==========================================
// FILE: pos_invoice_model.dart
// TYPE: Data Model
// DESCRIPTION: Complete snapshot of a finalized invoice.
// ==========================================

import 'package:flutter/material.dart';

import '../../../core/formatting/invoice_address_formatter.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';

enum PrintFormat {
  a4,
  thermal3inch,
  thermal2inch,
}

extension PrintFormatExt on PrintFormat {
  String get label {
    switch (this) {
      case PrintFormat.a4:
        return "A4 Tax Invoice";
      case PrintFormat.thermal3inch:
        return "80 mm Thermal Receipt";
      case PrintFormat.thermal2inch:
        return "57 mm Compact Receipt";
    }
  }

  String get subtitle {
    switch (this) {
      case PrintFormat.a4:
        return "210 x 297 mm - Full-detail statutory invoice";
      case PrintFormat.thermal3inch:
        return "80 mm roll - Standard counter printer";
      case PrintFormat.thermal2inch:
        return "57 mm roll - Compact receipt printer";
    }
  }

  IconData get icon {
    switch (this) {
      case PrintFormat.a4:
        return Icons.description_outlined;
      case PrintFormat.thermal3inch:
        return Icons.receipt_long_outlined;
      case PrintFormat.thermal2inch:
        return Icons.receipt_outlined;
    }
  }

  double get previewWidth {
    switch (this) {
      case PrintFormat.a4:
        return 420;
      case PrintFormat.thermal3inch:
        return 240;
      case PrintFormat.thermal2inch:
        return 180;
    }
  }
}

enum PaymentStatus { paid, due, credit }

extension PaymentStatusExt on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.paid:
        return "PAID";
      case PaymentStatus.due:
        return "DUE";
      case PaymentStatus.credit:
        return "CREDIT";
    }
  }
}

class PosInvoiceMetalPaymentAllocation {
  final MetalType metal;
  final double grossAmount;
  final double netPayable;
  final double discountAmount;
  final double gstAmount;
  final double cashPaid;
  final double upiPaid;
  final double cardPaid;
  final double advancePaid;
  final bool settleFirst;

  const PosInvoiceMetalPaymentAllocation({
    required this.metal,
    this.grossAmount = 0,
    required this.netPayable,
    this.discountAmount = 0,
    this.gstAmount = 0,
    this.cashPaid = 0,
    this.upiPaid = 0,
    this.cardPaid = 0,
    this.advancePaid = 0,
    this.settleFirst = false,
  });

  double get totalPaid => cashPaid + upiPaid + cardPaid + advancePaid;

  double get balanceDue {
    final due = netPayable - totalPaid;
    return due.abs() <= 0.005 ? 0 : due;
  }

  bool get isFullySettled => balanceDue <= 0.005;
}

class PosInvoiceModel {
  static const Object _notProvided = Object();

  final String invoiceNumber;
  final DateTime invoiceDate;
  final BillType billType;
  final GstPricingMode gstPricingMode;
  final SalesDocumentType documentType;
  final BillingMode billingMode;

  final String shopName;
  final String shopAddress;
  final String shopPhone;
  final String shopGstin;
  final String shopStateCode;
  final String shopLogoPath;
  final String shopLogoShape;
  final List<ShopPrintDocumentField> shopPrintFields;
  final bool shopPrintProfileApplied;
  final String shopSignaturePath;
  final String shopSignatureShape;

  final String customerName;
  final String customerMobile;
  final String customerCity;
  final bool recipientDetailsRequested;
  final String customerPan;
  final String customerAadhaar;
  final String customerGstin;
  final String customerStateCode;
  final String placeOfSupply;
  final TradeInAdjustMode tradeInMode;
  final CustomerMetalSettlementType customerMetalSettlementType;

  final List<SaleItemModel> saleItems;
  final List<TradeInItemModel> tradeInItems;

  final double grossAmount;
  final double discountAmount;
  final double taxableAmount;
  // A metal-specific printout still belongs to the original taxable supply.
  final double? originalTaxableAmount;
  final double cgst;
  final double sgst;
  final double totalGst;
  final double totalTradeInDeduction;
  final double crossMetalAdjustmentDeduction;
  final double grandTotal;
  final double roundOffAmount;

  final double cashPaid;
  final double upiPaid;
  final double cardPaid;
  final int? upiBankAccountId;
  final int? cardBankAccountId;
  final int? refundBankAccountId;
  final double advancePaid;
  final double dueCollectionPaid;
  final DateTime? lastDuePaymentAt;
  final double balanceDue;
  final RefundMethod? changeSettlementMethod;
  final double changeSettlementAmount;
  final PaymentMode? changeSettlementPaymentMode;

  final DateTime? promiseDate;
  final double totalMakingCharge;
  final bool isMetalScopedCopy;
  final List<PosInvoiceMetalPaymentAllocation> metalPaymentAllocations;

  double get totalPaid =>
      cashPaid + upiPaid + cardPaid + advancePaid + dueCollectionPaid;
  double get igst {
    final amount = totalGst - cgst - sgst;
    if (amount.abs() <= 0.005) return 0;
    return (amount * 100).round() / 100;
  }

  bool get hasIgstBreakup => igst.abs() > 0.005;

  String get printShopName {
    final configured = shopPrintValue('shop_name');
    if (configured.isNotEmpty) return configured;
    return shopPrintProfileApplied ? '' : shopName;
  }

  String get printShopAddress {
    final businessAddress = shopPrintValue('business_address');
    if (businessAddress.isNotEmpty) return businessAddress;
    final address = [
      shopPrintValue('address_line'),
      shopPrintValue('city_state_pin'),
    ].where((value) => value.trim().isNotEmpty).join(', ');
    if (address.isNotEmpty) {
      return InvoiceAddressFormatter.withoutCountry(address);
    }
    return shopPrintProfileApplied
        ? ''
        : InvoiceAddressFormatter.withoutCountry(shopAddress);
  }

  String get printCustomerAddress =>
      InvoiceAddressFormatter.withoutCountry(customerCity);

  String get printShopPhone {
    final mobile = shopPrintValue('mobile_number');
    if (mobile.isNotEmpty) return mobile;
    final whatsapp = shopPrintValue('whatsapp_number');
    if (whatsapp.isNotEmpty) return whatsapp;
    return shopPrintProfileApplied ? '' : shopPhone;
  }

  String get printShopGstin {
    if (!shouldPrintTaxRegistrationDetails) return '';
    final value = shopPrintValue('gstin');
    if (value.isNotEmpty) return value;
    return shopPrintProfileApplied ? '' : shopGstin;
  }

  bool get shouldPrintTaxRegistrationDetails => billType == BillType.gst;

  List<String> get shopPrintHeaderLines {
    if (shopPrintProfileApplied) {
      return shopPrintFields
          .where(_shouldPrintShopHeaderField)
          .map((field) => field.displayText)
          .where((value) => value.trim().isNotEmpty)
          .toList(growable: false);
    }

    if (shopPrintFields.isEmpty) {
      return [
        if (printShopAddress.isNotEmpty) printShopAddress,
        if (shopPhone.trim().isNotEmpty) 'Mobile: ${shopPhone.trim()}',
        if (shouldPrintTaxRegistrationDetails &&
            shopGstin.trim().isNotEmpty &&
            shopGstin != 'Not Registered')
          'GSTIN: ${shopGstin.trim()}',
      ];
    }

    return shopPrintFields
        .where(_shouldPrintShopHeaderField)
        .map((field) => field.displayText)
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
  }

  bool _shouldPrintShopHeaderField(ShopPrintDocumentField field) {
    if (field.id == 'shop_name') return false;
    if (shouldPrintTaxRegistrationDetails) return true;
    return field.id != 'gstin';
  }

  bool get shouldPrintBrandMark =>
      !shopPrintProfileApplied || shopLogoPath.trim().isNotEmpty;

  String shopPrintValue(String id) {
    for (final field in shopPrintFields) {
      if (field.id == id) {
        return field.group == ShopPrintFieldGroup.address
            ? InvoiceAddressFormatter.withoutCountry(field.value)
            : field.value;
      }
    }
    return '';
  }

  double get netPayable => billingMode == BillingMode.wholesale
      ? grandTotal + roundOffAmount
      : grandTotal -
          totalTradeInDeduction -
          crossMetalAdjustmentDeduction +
          roundOffAmount;

  PaymentStatus get paymentStatus {
    if (netPayable < 0) return PaymentStatus.credit;
    if (balanceDue > RupeePrecision.tolerance) return PaymentStatus.due;
    return PaymentStatus.paid;
  }

  const PosInvoiceModel({
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.billType,
    this.gstPricingMode = GstPricingMode.exclusive,
    this.documentType = SalesDocumentType.taxInvoice,
    required this.billingMode,
    required this.shopName,
    required this.shopAddress,
    required this.shopPhone,
    required this.shopGstin,
    this.shopStateCode = '',
    this.shopLogoPath = '',
    this.shopLogoShape = 'square',
    this.shopPrintFields = const <ShopPrintDocumentField>[],
    this.shopPrintProfileApplied = false,
    this.shopSignaturePath = '',
    this.shopSignatureShape = 'square',
    required this.customerName,
    required this.customerMobile,
    required this.customerCity,
    this.recipientDetailsRequested = false,
    required this.customerPan,
    this.customerAadhaar = '',
    required this.customerGstin,
    this.customerStateCode = '',
    this.placeOfSupply = '',
    required this.tradeInMode,
    this.customerMetalSettlementType =
        CustomerMetalSettlementType.exchangeAdjustment,
    required this.saleItems,
    required this.tradeInItems,
    required this.grossAmount,
    required this.discountAmount,
    required this.taxableAmount,
    this.originalTaxableAmount,
    required this.cgst,
    required this.sgst,
    required this.totalGst,
    required this.totalTradeInDeduction,
    this.crossMetalAdjustmentDeduction = 0.0,
    required this.grandTotal,
    this.roundOffAmount = 0.0,
    required this.cashPaid,
    required this.upiPaid,
    required this.cardPaid,
    this.upiBankAccountId,
    this.cardBankAccountId,
    this.refundBankAccountId,
    required this.advancePaid,
    this.dueCollectionPaid = 0,
    this.lastDuePaymentAt,
    required this.balanceDue,
    required this.totalMakingCharge,
    this.changeSettlementMethod,
    this.changeSettlementAmount = 0.0,
    this.changeSettlementPaymentMode,
    this.promiseDate,
    this.isMetalScopedCopy = false,
    this.metalPaymentAllocations = const <PosInvoiceMetalPaymentAllocation>[],
  });

  PosInvoiceModel copyWith({
    String? invoiceNumber,
    DateTime? invoiceDate,
    BillType? billType,
    GstPricingMode? gstPricingMode,
    SalesDocumentType? documentType,
    BillingMode? billingMode,
    String? shopName,
    String? shopAddress,
    String? shopPhone,
    String? shopGstin,
    String? shopStateCode,
    String? shopLogoPath,
    String? shopLogoShape,
    List<ShopPrintDocumentField>? shopPrintFields,
    bool? shopPrintProfileApplied,
    String? shopSignaturePath,
    String? shopSignatureShape,
    String? customerName,
    String? customerMobile,
    String? customerCity,
    bool? recipientDetailsRequested,
    String? customerPan,
    String? customerAadhaar,
    String? customerGstin,
    String? customerStateCode,
    String? placeOfSupply,
    TradeInAdjustMode? tradeInMode,
    CustomerMetalSettlementType? customerMetalSettlementType,
    List<SaleItemModel>? saleItems,
    List<TradeInItemModel>? tradeInItems,
    double? grossAmount,
    double? discountAmount,
    double? taxableAmount,
    double? originalTaxableAmount,
    double? cgst,
    double? sgst,
    double? totalGst,
    double? totalTradeInDeduction,
    double? crossMetalAdjustmentDeduction,
    double? grandTotal,
    double? roundOffAmount,
    double? cashPaid,
    double? upiPaid,
    double? cardPaid,
    Object? upiBankAccountId = _notProvided,
    Object? cardBankAccountId = _notProvided,
    Object? refundBankAccountId = _notProvided,
    double? advancePaid,
    double? dueCollectionPaid,
    Object? lastDuePaymentAt = _notProvided,
    double? balanceDue,
    Object? changeSettlementMethod = _notProvided,
    double? changeSettlementAmount,
    Object? changeSettlementPaymentMode = _notProvided,
    Object? promiseDate = _notProvided,
    double? totalMakingCharge,
    bool? isMetalScopedCopy,
    List<PosInvoiceMetalPaymentAllocation>? metalPaymentAllocations,
  }) {
    return PosInvoiceModel(
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      billType: billType ?? this.billType,
      gstPricingMode: gstPricingMode ?? this.gstPricingMode,
      documentType: documentType ?? this.documentType,
      billingMode: billingMode ?? this.billingMode,
      shopName: shopName ?? this.shopName,
      shopAddress: shopAddress ?? this.shopAddress,
      shopPhone: shopPhone ?? this.shopPhone,
      shopGstin: shopGstin ?? this.shopGstin,
      shopStateCode: shopStateCode ?? this.shopStateCode,
      shopLogoPath: shopLogoPath ?? this.shopLogoPath,
      shopLogoShape: shopLogoShape ?? this.shopLogoShape,
      shopPrintFields: shopPrintFields ?? this.shopPrintFields,
      shopPrintProfileApplied:
          shopPrintProfileApplied ?? this.shopPrintProfileApplied,
      shopSignaturePath: shopSignaturePath ?? this.shopSignaturePath,
      shopSignatureShape: shopSignatureShape ?? this.shopSignatureShape,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      customerCity: customerCity ?? this.customerCity,
      recipientDetailsRequested:
          recipientDetailsRequested ?? this.recipientDetailsRequested,
      customerPan: customerPan ?? this.customerPan,
      customerAadhaar: customerAadhaar ?? this.customerAadhaar,
      customerGstin: customerGstin ?? this.customerGstin,
      customerStateCode: customerStateCode ?? this.customerStateCode,
      placeOfSupply: placeOfSupply ?? this.placeOfSupply,
      tradeInMode: tradeInMode ?? this.tradeInMode,
      customerMetalSettlementType:
          customerMetalSettlementType ?? this.customerMetalSettlementType,
      saleItems: saleItems ?? this.saleItems,
      tradeInItems: tradeInItems ?? this.tradeInItems,
      grossAmount: grossAmount ?? this.grossAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      taxableAmount: taxableAmount ?? this.taxableAmount,
      originalTaxableAmount:
          originalTaxableAmount ?? this.originalTaxableAmount,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      totalGst: totalGst ?? this.totalGst,
      totalTradeInDeduction:
          totalTradeInDeduction ?? this.totalTradeInDeduction,
      crossMetalAdjustmentDeduction:
          crossMetalAdjustmentDeduction ?? this.crossMetalAdjustmentDeduction,
      grandTotal: grandTotal ?? this.grandTotal,
      roundOffAmount: roundOffAmount ?? this.roundOffAmount,
      cashPaid: cashPaid ?? this.cashPaid,
      upiPaid: upiPaid ?? this.upiPaid,
      cardPaid: cardPaid ?? this.cardPaid,
      upiBankAccountId: identical(upiBankAccountId, _notProvided)
          ? this.upiBankAccountId
          : upiBankAccountId as int?,
      cardBankAccountId: identical(cardBankAccountId, _notProvided)
          ? this.cardBankAccountId
          : cardBankAccountId as int?,
      refundBankAccountId: identical(refundBankAccountId, _notProvided)
          ? this.refundBankAccountId
          : refundBankAccountId as int?,
      advancePaid: advancePaid ?? this.advancePaid,
      dueCollectionPaid: dueCollectionPaid ?? this.dueCollectionPaid,
      lastDuePaymentAt: identical(lastDuePaymentAt, _notProvided)
          ? this.lastDuePaymentAt
          : lastDuePaymentAt as DateTime?,
      balanceDue: balanceDue ?? this.balanceDue,
      changeSettlementMethod: identical(
        changeSettlementMethod,
        _notProvided,
      )
          ? this.changeSettlementMethod
          : changeSettlementMethod as RefundMethod?,
      changeSettlementAmount:
          changeSettlementAmount ?? this.changeSettlementAmount,
      changeSettlementPaymentMode: identical(
        changeSettlementPaymentMode,
        _notProvided,
      )
          ? this.changeSettlementPaymentMode
          : changeSettlementPaymentMode as PaymentMode?,
      promiseDate: identical(promiseDate, _notProvided)
          ? this.promiseDate
          : promiseDate as DateTime?,
      totalMakingCharge: totalMakingCharge ?? this.totalMakingCharge,
      isMetalScopedCopy: isMetalScopedCopy ?? this.isMetalScopedCopy,
      metalPaymentAllocations:
          metalPaymentAllocations ?? this.metalPaymentAllocations,
    );
  }
}
