part of '../pos_checkout_repository.dart';

extension SaleLotRestoration on PosCheckoutRepository {
  /// Called inside the return voucher transaction. Restore the original
  /// movement, including fine metal when the invoice did not show purity.
  Future<bool> restoreReturnedLot(
      {required int stockId,
      required int billId,
      required int line,
      required int quantity,
      required double net,
      required String voucher}) async {
    if (!await _stock._isLotStockItem(stockId)) return false;
    final movement = await _db.customSelect("""
      SELECT quantity_delta, net_weight_delta FROM stock_movements
      WHERE stock_item_id=? AND source_type='SALE' AND source_id=?
      AND source_line_no=? AND movement_type='SALE' ORDER BY id DESC LIMIT 1
    """, variables: [
      Variable.withInt(stockId),
      Variable.withString(billId.toString()),
      Variable.withInt(line)
    ]).getSingleOrNull();
    if (movement == null) {
      throw StateError('Missing original sale movement for this stock lot.');
    }
    if (movement.read<int>('quantity_delta') != -quantity ||
        (movement.read<double>('net_weight_delta') + net).abs() > 0.0005) {
      throw StateError(
          'Verify the full lot line weight and quantity before restocking.');
    }
    final stockRow = await (_db.select(_db.stockItems)
          ..where((s) => s.id.equals(stockId)))
        .getSingle();
    await _stock._restoreLotStock(
        stockRow: stockRow,
        quantityToRestore: quantity,
        sourceId: billId.toString(),
        sourceNumber: voucher,
        sourceLineNo: line,
        returnVoucher: voucher);
    return true;
  }
}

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
        quantityToSell: _unitsForQuantity(item.pcs),
        saleGrossWeight: _parseSafeNumber(item.grossCtrl.text),
        saleLessWeight: item.totalLessWt,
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
        quantityToRestore: _unitsForQuantity(item.quantity),
        sourceId: sourceId,
        sourceNumber: sourceNumber,
        sourceLineNo: item.lineNo,
      );
    }
  }

  /// Save the same lot used by stock deduction. A retail silver line may
  /// omit purity, but its linked stock still has a measurable fine weight.
  Future<({int? unitId, double cost, double fine})> _saleValuation(
      SaleItemModel item) async {
    final stockId = item.linkedStockItemId;
    final original = (
      unitId: item.linkedStockUnitId,
      cost: stockId == null ? 0.0 : item.linkedStockUnitCost,
      fine: item.fineWt
    );
    if (stockId == null) return original;
    final lot = await _isLotStockItem(stockId);
    final unitId = item.linkedStockUnitId;
    final unit = lot
        ? await _lotStockUnit(stockId)
        : unitId == null
            ? null
            : await _db.customSelect(
                'SELECT $_stockUnitSaleColumns FROM stock_item_units WHERE stock_item_id=? AND id=?',
                variables: [
                    Variable.withInt(stockId),
                    Variable.withInt(unitId)
                  ]).getSingleOrNull();
    if (unit == null) return original;
    final net = unit.read<double>('net_weight');
    final stockFine = unit.read<double>('actual_fine_weight');
    final fine = original.fine > 0 || net <= 0 || stockFine <= 0
        ? original.fine
        : item.netWt * stockFine / net;
    final cost = lot ? await _lotSaleCost(item, unit) : original.cost;
    return (unitId: unit.read<int>('id'), cost: cost, fine: fine);
  }

  Future<double> _lotSaleCost(SaleItemModel item, QueryRow lotUnit) async {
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
