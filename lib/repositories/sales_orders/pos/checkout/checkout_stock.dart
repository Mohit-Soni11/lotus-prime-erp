part of '../pos_checkout_repository.dart';

class _CheckoutStock {
  _CheckoutStock(this._db);
  final AppDatabase _db;

  Future<void> _consumeLinkedStock(
    List<SaleItemModel> saleItems, {
    required String sourceId,
    required String sourceNumber,
  }) async {
    for (var index = 0; index < saleItems.length; index++) {
      final item = saleItems[index];
      final stockItemId = item.linkedStockItemId;
      if (stockItemId == null) {
        continue;
      }

      await _deductStock(
        stockItemId: stockItemId,
        stockUnitId: item.linkedStockUnitId,
        stockUnitCode: item.linkedStockSku,
        quantityToSell: await _unitsForItem(item),
        saleGrossWeight: _parseSafeNumber(item.grossCtrl.text),
        saleLessWeight: _parseSafeNumber(item.lessCtrl.text),
        saleNetWeight: item.netWt,
        saleFineWeight: item.fineWt,
        saleLineAmount: item.totalValue,
        saleMakingAmount: item.makingAmt,
        sourceId: sourceId,
        sourceNumber: sourceNumber,
        sourceLineNo: index + 1,
      );
    }
  }

  Future<void> _restoreLinkedStock(
    List<BillItem> billItems, {
    required String sourceId,
    required String sourceNumber,
  }) async {
    for (final item in billItems) {
      final stockItemId = item.linkedStockItemId;
      if (stockItemId == null) {
        continue;
      }

      await _restoreStock(
        stockItemId: stockItemId,
        stockUnitId: item.linkedStockUnitId,
        stockUnitCode: item.linkedStockSku,
        quantityToRestore: await _unitsForBillItem(item),
        sourceId: sourceId,
        sourceNumber: sourceNumber,
        sourceLineNo: item.lineNo,
      );
    }
  }

  Future<int> _unitsForItem(SaleItemModel item) async {
    final stockItemId = item.linkedStockItemId;
    if (stockItemId != null && await _isLotStockItem(stockItemId)) {
      return _unitsForQuantity(item.pcs);
    }
    return _unitsForQuantity(item.pcs);
  }

  Future<double> _stockUnitCostForSaleItem(SaleItemModel item) async {
    final stockItemId = item.linkedStockItemId;
    if (stockItemId == null) {
      return 0.0;
    }
    if (!await _isLotStockItem(stockItemId)) {
      return item.linkedStockUnitCost;
    }

    final lotUnit = await _lotStockUnit(stockItemId);
    if (lotUnit == null) {
      return item.linkedStockUnitCost;
    }

    final allocatedOriginalCost = await _originalLotCostForSaleItem(
      item: item,
      lotUnit: lotUnit,
    );
    if (allocatedOriginalCost > 0) {
      return allocatedOriginalCost;
    }

    final currentNet = lotUnit.read<double>('net_weight');
    final currentCost = lotUnit.read<double>('unit_cost');
    if (currentNet <= 0 || currentCost <= 0 || item.netWt <= 0) {
      return 0.0;
    }
    final factor = (item.netWt / currentNet).clamp(0.0, 1.0);
    return currentCost * factor;
  }

  Future<double> _originalLotCostForSaleItem({
    required SaleItemModel item,
    required QueryRow lotUnit,
  }) async {
    final purchaseItemId =
        lotUnit.readNullable<int>('purchase_voucher_item_id');
    if (purchaseItemId == null) return 0.0;

    final row = await _db.customSelect(
      '''
      SELECT
        net_weight,
        valuation_fine_weight,
        fine_weight,
        wastage_fine_weight,
        rate,
        quantity,
        line_amount
      FROM purchase_voucher_items
      WHERE id = ?
      LIMIT 1
      ''',
      variables: [Variable<int>(purchaseItemId)],
    ).getSingleOrNull();
    if (row == null) return 0.0;

    final originalNetWeight = row.readNullable<double>('net_weight') ?? 0.0;
    final originalValuationFine =
        (row.readNullable<double>('valuation_fine_weight') ?? 0.0) > 0
            ? row.read<double>('valuation_fine_weight')
            : (row.readNullable<double>('fine_weight') ?? 0.0) +
                (row.readNullable<double>('wastage_fine_weight') ?? 0.0);
    final rate = (row.readNullable<double>('rate') ?? 0.0) > 0
        ? row.read<double>('rate')
        : lotUnit.read<double>('rate_per_gram');
    final originalQuantity = row.readNullable<int>('quantity') ?? 0;
    final lineAmount = row.readNullable<double>('line_amount') ?? 0.0;

    if (originalNetWeight <= 0 || originalValuationFine <= 0 || rate <= 0) {
      return 0.0;
    }

    final soldValuationFine =
        item.netWt * (originalValuationFine / originalNetWeight);
    final metalCost = soldValuationFine * rate;
    final originalMaking = _nonNegative(
      lineAmount - (originalValuationFine * rate),
    );
    final soldQuantity = item.pcs < 1 ? 1 : item.pcs;
    final makingCost = originalQuantity <= 0
        ? 0.0
        : originalMaking * soldQuantity / originalQuantity;

    return metalCost + makingCost;
  }

  Future<int> _unitsForBillItem(BillItem item) async {
    final stockItemId = item.linkedStockItemId;
    if (stockItemId != null && await _isLotStockItem(stockItemId)) {
      return _unitsForQuantity(item.quantity);
    }
    return _unitsForQuantity(item.quantity);
  }

  int _unitsForQuantity(int quantity) {
    return quantity < 1 ? 1 : quantity;
  }
}

const String _stockUnitSaleColumns = '''
id,
stock_item_id,
purchase_voucher_item_id,
status,
gross_weight,
less_weight,
net_weight,
actual_fine_weight,
wastage_fine_weight,
valuation_fine_weight,
rate_per_gram,
unit_cost,
making_amount
''';
