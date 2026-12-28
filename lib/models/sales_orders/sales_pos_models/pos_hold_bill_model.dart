// ==========================================
// FILE: pos_hold_bill_model.dart
// TYPE: Data Model
// AUTHOR: Senior System Architect
// DESCRIPTION: Serializable blueprint for saving and restoring a parked POS
//              invoice snapshot across screen exits and app restarts.
// ==========================================

import '../../../features/sales_pos/domain/services/sales_invoice_tax_policy.dart';
import '../../../features/sales_pos/domain/services/pos_item_unit_profile.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';

class PosHoldBillModel {
  final String holdId;
  final DateTime holdTime;
  final int? selectedCustomerId;
  final String customerName;
  final String customerMobile;
  final String customerCity;
  final bool recipientDetailsRequested;
  final String customerPan;
  final String customerGst;
  final String placeOfSupplyStateCode;
  final String placeOfSupply;
  final BillingMode billingMode;
  final BillType billType;
  final GstPricingMode gstPricingMode;
  final TradeInAdjustMode tradeInMode;
  final CustomerMetalSettlementType customerMetalSettlementType;
  final DiscountType discountType;
  final DateTime? promiseDate;
  final String discountInput;
  final Map<MetalType, double> metalDiscounts;
  final MetalType? settleFirstMetal;
  final Map<MetalType, double> manualPaidByMetal;
  final String cashInput;
  final String upiInput;
  final String cardInput;
  final String advanceInput;
  final String goldBhawInput;
  final String silverBhawInput;
  final String platinumBhawInput;
  final String diamondBhawInput;
  final double grandTotal;
  final List<PosHoldSaleItemSnapshot> savedSaleItems;
  final List<PosHoldTradeInSnapshot> savedTradeInItems;

  const PosHoldBillModel({
    required this.holdId,
    required this.holdTime,
    required this.selectedCustomerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerCity,
    this.recipientDetailsRequested = false,
    required this.customerPan,
    required this.customerGst,
    this.placeOfSupplyStateCode = '',
    this.placeOfSupply = '',
    required this.billingMode,
    required this.billType,
    required this.gstPricingMode,
    required this.tradeInMode,
    required this.customerMetalSettlementType,
    required this.discountType,
    required this.promiseDate,
    required this.discountInput,
    this.metalDiscounts = const {},
    this.settleFirstMetal,
    this.manualPaidByMetal = const {},
    required this.cashInput,
    required this.upiInput,
    required this.cardInput,
    required this.advanceInput,
    required this.goldBhawInput,
    required this.silverBhawInput,
    required this.platinumBhawInput,
    required this.diamondBhawInput,
    required this.grandTotal,
    required this.savedSaleItems,
    required this.savedTradeInItems,
  });

  int get totalItems => savedSaleItems.length + savedTradeInItems.length;

  Map<String, dynamic> toJson() {
    return {
      'holdId': holdId,
      'holdTime': holdTime.toIso8601String(),
      'selectedCustomerId': selectedCustomerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'customerCity': customerCity,
      'recipientDetailsRequested': recipientDetailsRequested,
      'customerPan': customerPan,
      'customerGst': customerGst,
      'placeOfSupplyStateCode': placeOfSupplyStateCode,
      'placeOfSupply': placeOfSupply,
      'billingMode': billingMode.name,
      'billType': billType.name,
      'gstPricingMode': gstPricingMode.name,
      'oldGoldMode': tradeInMode.name,
      'customerMetalSettlementType': customerMetalSettlementType.name,
      'discountType': discountType.name,
      'promiseDate': promiseDate?.toIso8601String(),
      'discountInput': discountInput,
      'metalDiscounts': {
        for (final entry in metalDiscounts.entries) entry.key.name: entry.value,
      },
      'settleFirstMetal': settleFirstMetal?.name,
      'manualPaidByMetal': {
        for (final entry in manualPaidByMetal.entries)
          entry.key.name: entry.value,
      },
      'cashInput': cashInput,
      'upiInput': upiInput,
      'cardInput': cardInput,
      'advanceInput': advanceInput,
      'goldBhawInput': goldBhawInput,
      'silverBhawInput': silverBhawInput,
      'platinumBhawInput': platinumBhawInput,
      'diamondBhawInput': diamondBhawInput,
      'grandTotal': grandTotal,
      'savedSaleItems': savedSaleItems.map((item) => item.toJson()).toList(),
      'savedOldMetalItems':
          savedTradeInItems.map((item) => item.toJson()).toList(),
    };
  }

  factory PosHoldBillModel.fromJson(Map<String, dynamic> json) {
    final rawSaleItems = (json['savedSaleItems'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>();
    final rawOldMetalItems =
        (json['savedOldMetalItems'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>();

    return PosHoldBillModel(
      holdId: (json['holdId'] ?? '').toString(),
      holdTime: DateTime.tryParse((json['holdTime'] ?? '').toString()) ??
          DateTime.now(),
      selectedCustomerId: json['selectedCustomerId'] as int?,
      customerName: (json['customerName'] ?? '').toString(),
      customerMobile: (json['customerMobile'] ?? '').toString(),
      customerCity: (json['customerCity'] ?? '').toString(),
      recipientDetailsRequested: json['recipientDetailsRequested'] == true,
      customerPan: (json['customerPan'] ?? '').toString(),
      customerGst: (json['customerGst'] ?? '').toString(),
      placeOfSupplyStateCode: (json['placeOfSupplyStateCode'] ?? '').toString(),
      placeOfSupply: (json['placeOfSupply'] ?? '').toString(),
      billingMode: _billingModeFromName((json['billingMode'] ?? '').toString()),
      billType: _billTypeFromName((json['billType'] ?? '').toString()),
      gstPricingMode: _gstPricingModeFromName(
        (json['gstPricingMode'] ?? '').toString(),
      ),
      tradeInMode: _tradeInModeFromName((json['oldGoldMode'] ?? '').toString()),
      customerMetalSettlementType: _customerMetalSettlementTypeFromName(
        (json['customerMetalSettlementType'] ?? '').toString(),
      ),
      discountType:
          _discountTypeFromName((json['discountType'] ?? '').toString()),
      promiseDate: DateTime.tryParse((json['promiseDate'] ?? '').toString()),
      discountInput: (json['discountInput'] ?? '').toString(),
      metalDiscounts: _metalAmountsFromJson(json['metalDiscounts']),
      settleFirstMetal: MetalType.values
          .where(
            (metal) => metal.name == json['settleFirstMetal'],
          )
          .firstOrNull,
      manualPaidByMetal: _metalAmountsFromJson(json['manualPaidByMetal']),
      cashInput: (json['cashInput'] ?? '').toString(),
      upiInput: (json['upiInput'] ?? '').toString(),
      cardInput: (json['cardInput'] ?? '').toString(),
      advanceInput: (json['advanceInput'] ?? '').toString(),
      goldBhawInput: (json['goldBhawInput'] ?? '').toString(),
      silverBhawInput: (json['silverBhawInput'] ?? '').toString(),
      platinumBhawInput: (json['platinumBhawInput'] ?? '').toString(),
      diamondBhawInput: (json['diamondBhawInput'] ?? '').toString(),
      grandTotal: (json['grandTotal'] as num?)?.toDouble() ?? 0.0,
      savedSaleItems: rawSaleItems
          .map(PosHoldSaleItemSnapshot.fromJson)
          .toList(growable: false),
      savedTradeInItems: rawOldMetalItems
          .map(PosHoldTradeInSnapshot.fromJson)
          .toList(growable: false),
    );
  }

  static Map<MetalType, double> _metalAmountsFromJson(Object? value) {
    if (value is! Map) return const {};
    return {
      for (final metal in MetalType.values)
        if (value[metal.name] is num)
          metal: (value[metal.name] as num).toDouble(),
    };
  }

  static BillingMode _billingModeFromName(String name) {
    return BillingMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => BillingMode.retail,
    );
  }

  static BillType _billTypeFromName(String name) {
    return BillType.values.firstWhere(
      (type) => type.name == name,
      orElse: () => SalesInvoiceTaxPolicy.billTypeFromStorage(name),
    );
  }

  static GstPricingMode _gstPricingModeFromName(String name) {
    return GstPricingMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => GstPricingMode.exclusive,
    );
  }

  static TradeInAdjustMode _tradeInModeFromName(String name) {
    return TradeInAdjustMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => TradeInAdjustMode.cashAdjust,
    );
  }

  static CustomerMetalSettlementType _customerMetalSettlementTypeFromName(
    String name,
  ) {
    return CustomerMetalSettlementType.values.firstWhere(
      (type) => type.name == name,
      orElse: () => CustomerMetalSettlementType.exchangeAdjustment,
    );
  }

  static DiscountType _discountTypeFromName(String name) {
    return DiscountType.values.firstWhere(
      (type) => type.name == name,
      orElse: () => DiscountType.percentage,
    );
  }
}

class PosHoldSaleItemSnapshot {
  final MetalType metal;
  final MakingChargeType makingChargeType;
  final bool isLessPerPiece;
  final int? stockItemId;
  final int? stockUnitId;
  final String stockSku;
  final double stockUnitCost;
  final double stockSnapshotNetWeight;
  final String description;
  final String unitCode;
  final String unitDisplayName;
  final String pcsInput;
  final String huid;
  final String purity;
  final String grossInput;
  final String lessInput;
  final String rateInput;
  final String makingInput;

  const PosHoldSaleItemSnapshot({
    required this.metal,
    required this.makingChargeType,
    required this.isLessPerPiece,
    required this.stockItemId,
    required this.stockUnitId,
    required this.stockSku,
    required this.stockUnitCost,
    required this.stockSnapshotNetWeight,
    required this.description,
    required this.unitCode,
    required this.unitDisplayName,
    required this.pcsInput,
    required this.huid,
    required this.purity,
    required this.grossInput,
    required this.lessInput,
    required this.rateInput,
    required this.makingInput,
  });

  factory PosHoldSaleItemSnapshot.capture(SaleItemModel item) {
    return PosHoldSaleItemSnapshot(
      metal: item.metal,
      makingChargeType: item.makingChargeType,
      isLessPerPiece: item.isLessPerPiece,
      stockItemId: item.linkedStockItemId,
      stockUnitId: item.linkedStockUnitId,
      stockSku: item.linkedStockSku ?? '',
      stockUnitCost: item.linkedStockUnitCost,
      stockSnapshotNetWeight: item.linkedStockSnapshotNetWeight,
      description: item.descCtrl.text,
      unitCode: item.unitShortName,
      unitDisplayName: item.invoiceUnitLabelOverride ?? '',
      pcsInput: item.pcsCtrl.text,
      huid: item.huidText,
      purity: item.purityCtrl.text,
      grossInput: item.grossCtrl.text,
      lessInput: item.lessCtrl.text,
      rateInput: item.rateCtrl.text,
      makingInput: item.makingCtrl.text,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'metal': metal.name,
      'makingChargeType': makingChargeType.name,
      'isLessPerPiece': isLessPerPiece,
      'stockItemId': stockItemId,
      'stockUnitId': stockUnitId,
      'stockSku': stockSku,
      'stockUnitCost': stockUnitCost,
      'stockSnapshotNetWeight': stockSnapshotNetWeight,
      'description': description,
      'unitCode': unitCode,
      'unitDisplayName': unitDisplayName,
      'pcsInput': pcsInput,
      'huid': huid,
      'purity': purity,
      'grossInput': grossInput,
      'lessInput': lessInput,
      'rateInput': rateInput,
      'makingInput': makingInput,
    };
  }

  factory PosHoldSaleItemSnapshot.fromJson(Map<String, dynamic> json) {
    return PosHoldSaleItemSnapshot(
      metal: MetalType.values.firstWhere(
        (value) => value.name == (json['metal'] ?? '').toString(),
        orElse: () => MetalType.gold,
      ),
      makingChargeType: MakingChargeType.values.firstWhere(
        (value) => value.name == (json['makingChargeType'] ?? '').toString(),
        orElse: () => MakingChargeType.perGram,
      ),
      isLessPerPiece: json['isLessPerPiece'] == true,
      stockItemId: (json['stockItemId'] as num?)?.toInt(),
      stockUnitId: (json['stockUnitId'] as num?)?.toInt(),
      stockSku: (json['stockSku'] ?? '').toString(),
      stockUnitCost: (json['stockUnitCost'] as num?)?.toDouble() ?? 0.0,
      stockSnapshotNetWeight:
          (json['stockSnapshotNetWeight'] as num?)?.toDouble() ?? 0.0,
      description: (json['description'] ?? '').toString(),
      unitCode: (json['unitCode'] ?? '').toString(),
      unitDisplayName: (json['unitDisplayName'] ?? '').toString(),
      pcsInput: (json['pcsInput'] ?? '1').toString(),
      huid: (json['huid'] ?? '').toString(),
      purity: (json['purity'] ?? '').toString(),
      grossInput: (json['grossInput'] ?? '').toString(),
      lessInput: (json['lessInput'] ?? '').toString(),
      rateInput: (json['rateInput'] ?? '').toString(),
      makingInput: (json['makingInput'] ?? '').toString(),
    );
  }

  SaleItemModel restore() {
    final item = SaleItemModel(
      metal: metal,
      makingChargeType: makingChargeType,
      isLessPerPiece: isLessPerPiece,
    );
    final savedUnit = PosItemUnitProfile.fromStorageValue(unitCode);
    if (savedUnit != null) item.setStoredUnitProfile(savedUnit);
    item.descCtrl.text = description;
    item.setInvoiceUnitLabel(unitDisplayName);
    item.pcsCtrl.text = pcsInput.isEmpty ? '1' : pcsInput;
    item.setHuidText(huid);
    item.purityCtrl.text = purity;
    item.grossCtrl.text = grossInput;
    item.lessCtrl.text = lessInput;
    item.rateCtrl.text = rateInput;
    item.makingCtrl.text = makingInput;
    if (stockItemId != null && stockSku.trim().isNotEmpty) {
      item.attachStockReference(
        stockItemId: stockItemId!,
        stockUnitId: stockUnitId,
        stockUnitCost: stockUnitCost,
        stockSnapshotNetWeight: stockSnapshotNetWeight,
        sku: stockSku,
      );
    }
    return item;
  }
}

class PosHoldTradeInSnapshot {
  final MetalType metal;
  final String description;
  final String grossInput;
  final String lessInput;
  final String purityInput;
  final String rateInput;

  const PosHoldTradeInSnapshot({
    required this.metal,
    required this.description,
    required this.grossInput,
    required this.lessInput,
    required this.purityInput,
    required this.rateInput,
  });

  factory PosHoldTradeInSnapshot.capture(TradeInItemModel item) {
    return PosHoldTradeInSnapshot(
      metal: item.metal,
      description: item.descCtrl.text,
      grossInput: item.grossCtrl.text,
      lessInput: item.lessCtrl.text,
      purityInput: item.purityCtrl.text,
      rateInput: item.rateCtrl.text,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'metal': metal.name,
      'description': description,
      'grossInput': grossInput,
      'lessInput': lessInput,
      'purityInput': purityInput,
      'rateInput': rateInput,
    };
  }

  factory PosHoldTradeInSnapshot.fromJson(Map<String, dynamic> json) {
    return PosHoldTradeInSnapshot(
      metal: MetalType.values.firstWhere(
        (value) => value.name == (json['metal'] ?? '').toString(),
        orElse: () => MetalType.gold,
      ),
      description: (json['description'] ?? '').toString(),
      grossInput: (json['grossInput'] ?? '').toString(),
      lessInput: (json['lessInput'] ?? '').toString(),
      purityInput: (json['purityInput'] ?? '').toString(),
      rateInput: (json['rateInput'] ?? '').toString(),
    );
  }

  TradeInItemModel restore() {
    final item = TradeInItemModel(metal: metal);
    item.descCtrl.text = description;
    item.grossCtrl.text = grossInput;
    item.lessCtrl.text = lessInput;
    item.purityCtrl.text = purityInput;
    item.rateCtrl.text = rateInput;
    return item;
  }
}
