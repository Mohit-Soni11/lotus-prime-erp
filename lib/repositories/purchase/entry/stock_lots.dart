part of '../purchase_entry_repository.dart';

extension _StockLots on PurchaseEntryRepository {
  Future<void> _insertStockLotUnit({
    required int voucherId,
    required String voucherNo,
    required int purchaseVoucherItemId,
    required int stockItemId,
    required int lineNo,
    required String sku,
    required PurchaseVoucherItemDraft item,
    required int? supplierId,
    required String? supplierName,
    required String stockStatus,
    required int createdAtMs,
  }) async {
    final valuationFine = item.valuationFineWeight > 0
        ? item.valuationFineWeight
        : item.fineWeight + item.wastageFineWeight;
    await _db.customStatement(
      '''
      INSERT INTO stock_item_units (
        stock_item_id,
        purchase_voucher_id,
        purchase_voucher_item_id,
        batch_code,
        unit_code,
        piece_no,
        metal_type,
        item_type,
        company_name,
        segment,
        item_name,
        huid,
        gross_weight,
        less_weight,
        net_weight,
        purity_percent,
        actual_fine_weight,
        wastage_percent,
        wastage_fine_weight,
        valuation_fine_weight,
        rate_per_gram,
        making_amount,
        unit_cost,
        supplier_id,
        supplier_name,
        status,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        stockItemId,
        voucherId,
        purchaseVoucherItemId,
        voucherNo,
        '$sku-LOT001',
        lineNo,
        item.metal.displayName,
        item.subCategory,
        item.companyLabel.trim(),
        item.segmentLabel.trim(),
        item.description.isNotEmpty
            ? item.description
            : '${item.subCategory} Purchase Item',
        null,
        item.grossWeight,
        item.lessWeight,
        item.netWeight,
        item.purity,
        item.fineWeight,
        item.wastagePercent,
        item.wastageFineWeight,
        valuationFine,
        item.effectiveRatePerGram > 0 ? item.effectiveRatePerGram : item.rate,
        item.labourCharge,
        item.lineAmount,
        supplierId,
        supplierName,
        stockStatus,
        createdAtMs,
        createdAtMs,
      ],
    );
  }

  double _divideForStockUnit(double value, int quantity) {
    if (quantity <= 1) {
      return value;
    }
    return double.parse((value / quantity).toStringAsFixed(3));
  }
}
