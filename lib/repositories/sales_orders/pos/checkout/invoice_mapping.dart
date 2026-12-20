part of '../pos_checkout_repository.dart';

String _dbBillingMode(BillingMode mode) {
  return mode == BillingMode.retail ? 'RETAIL' : 'WHOLESALE';
}

String _dbBillType(BillType type) {
  return SalesInvoiceTaxPolicy.billTypeStorage(type);
}

String _dbTaxTreatment(BillType type) {
  return SalesInvoiceTaxPolicy.taxTreatmentStorage(type);
}

String _dbTradeInMode(TradeInAdjustMode mode) {
  return mode == TradeInAdjustMode.cashAdjust ? 'CASH_ADJUST' : 'METAL_ADJUST';
}

String _dbMakingChargeType(MakingChargeType type) {
  switch (type) {
    case MakingChargeType.percentage:
      return 'PERCENTAGE';
    case MakingChargeType.perGram:
      return 'PER_GRAM';
    case MakingChargeType.perKg:
      return 'PER_KG';
    case MakingChargeType.perPiece:
      return 'PER_PIECE';
  }
}

SaleItemModel _saleItemFromBillItem(BillItem row) {
  final item = SaleItemModel(
    metal: _metalFromDb(row.metalType),
    makingChargeType: _makingChargeTypeFromDb(row.makingChargeType),
    isLessPerPiece: row.lessWeightPerPiece,
  );
  final unitProfile = PosItemUnitProfile.fromStorageValue(
    row.quantityUnitCode,
  );
  if (unitProfile != null) {
    item.setStoredUnitProfile(unitProfile);
  }
  item.setInvoiceUnitLabel(row.quantityUnitDisplayName);
  item.descCtrl.text = row.itemName;
  item.setInvoiceHsnCode(row.hsnCode);
  item.pcsCtrl.text = row.quantity.toString();
  item.setHuidText(row.huid ?? '');
  item.purityCtrl.text = row.purity;
  item.grossCtrl.text = _formatPersistedWeight(row.grossWeight);
  item.lessCtrl.text = _formatPersistedWeight(row.lessWeight);
  item.rateCtrl.text = _formatPersistedNumber(row.rate);
  item.makingCtrl.text = _formatPersistedNumber(row.makingChargeInput);
  if (row.linkedStockItemId != null && row.linkedStockSku != null) {
    item.attachStockReference(
      stockItemId: row.linkedStockItemId!,
      stockUnitId: row.linkedStockUnitId,
      stockUnitCost: row.stockUnitCost,
      stockSnapshotNetWeight: row.netWeight,
      sku: row.linkedStockSku!,
    );
  }
  return item;
}

SaleItemModel _saleItemFromReturnVoucherLine(QueryRow row) {
  final netWeight = row.readNullable<double>('sold_net_weight') ?? 0.0;
  final rate = row.readNullable<double>('rate') ?? 0.0;
  final makingAmount = row.readNullable<double>('available_making_amount') ??
      row.readNullable<double>('making_returned_amount') ??
      0.0;
  final makingPerGram = netWeight <= 0.005 ? 0.0 : makingAmount / netWeight;
  final item = SaleItemModel(
    metal: _metalFromDb(row.readNullable<String>('metal_type') ?? ''),
    makingChargeType: MakingChargeType.perGram,
  );
  final unitProfile = PosItemUnitProfile.fromStorageValue(
    row.readNullable<String>('quantity_unit_code') ?? '',
  );
  if (unitProfile != null) {
    item.setUnitProfile(unitProfile);
  }
  item.descCtrl.text =
      row.readNullable<String>('item_description') ?? 'Recovered item';
  item.pcsCtrl.text = (row.readNullable<int>('quantity') ?? 1).toString();
  item.setHuidText(row.readNullable<String>('huid') ?? '');
  item.purityCtrl.text = row.readNullable<String>('purity') ?? '-';
  item.grossCtrl.text = _formatPersistedWeight(netWeight);
  item.lessCtrl.text = '0';
  item.rateCtrl.text = _formatPersistedNumber(rate);
  item.makingCtrl.text = _formatPersistedNumber(makingPerGram);
  return item;
}

MetalType _metalFromDb(String value) {
  return switch (value.trim().toUpperCase()) {
    'SILVER' => MetalType.silver,
    'PLATINUM' => MetalType.platinum,
    'DIAMOND' => MetalType.diamond,
    _ => MetalType.gold,
  };
}

MakingChargeType _makingChargeTypeFromDb(String value) {
  return switch (value.trim().toUpperCase()) {
    'PERCENTAGE' => MakingChargeType.percentage,
    'PER_KG' => MakingChargeType.perKg,
    'PER_PIECE' => MakingChargeType.perPiece,
    _ => MakingChargeType.perGram,
  };
}

String _formatPersistedNumber(double value) {
  return PosNumberFormatter.compact(value);
}

String _formatPersistedWeight(double value) {
  return PosNumberFormatter.weight(value);
}

String? _nullable(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}
