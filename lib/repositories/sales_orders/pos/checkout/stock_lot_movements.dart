part of '../pos_checkout_repository.dart';

extension _StockLotMovements on _CheckoutStock {
  Future<void> _deductLotStock({
    required StockItem stockRow,
    required int quantityToSell,
    required double saleGrossWeight,
    required double saleLessWeight,
    required double saleNetWeight,
    required double saleFineWeight,
    required double saleLineAmount,
    required double saleMakingAmount,
    required String sourceId,
    required String sourceNumber,
    required int sourceLineNo,
  }) async {
    final lotUnit = await _lotStockUnit(stockRow.id);
    if (lotUnit == null) {
      throw StateError('Stock lot ${stockRow.sku} is not available.');
    }
    final status = lotUnit.read<String>('status');
    if (status != stock.StockStatus.available.label) {
      throw StateError('Selected stock lot is no longer available for sale.');
    }

    final remainingQty = stockRow.quantity - quantityToSell;
    final now = DateTime.now();
    final isFullLotSale = quantityToSell >= stockRow.quantity;
    // Never silently clamp an invoice to a different physical stock movement.
    const tolerance = 0.0005;
    final availableNet = lotUnit.read<double>('net_weight');
    final availableGross = lotUnit.read<double>('gross_weight');
    final availableLess = lotUnit.read<double>('less_weight');
    final remainingNet = availableNet - saleNetWeight;
    if (saleNetWeight <= 0 ||
        remainingNet < -tolerance ||
        saleGrossWeight > availableGross + tolerance ||
        saleLessWeight > availableLess + tolerance ||
        (isFullLotSale && remainingNet.abs() > tolerance) ||
        (!isFullLotSale && remainingNet <= tolerance)) {
      throw StateError(
          'Check lot quantity and weight. Available: ${stockRow.quantity} units, ${availableNet.toStringAsFixed(3)} g net.');
    }
    final delta = isFullLotSale
        ? _lotDelta(
            stockRow: stockRow,
            unitRow: lotUnit,
            quantity: quantityToSell,
            sign: -1,
          )
        : _lotSaleDelta(
            stockRow: stockRow,
            unitRow: lotUnit,
            quantity: quantityToSell,
            saleGrossWeight: saleGrossWeight,
            saleLessWeight: saleLessWeight,
            saleNetWeight: saleNetWeight,
            saleFineWeight: saleFineWeight,
            saleLineAmount: saleLineAmount,
            saleMakingAmount: saleMakingAmount,
          );

    await _writeLotBalance(
      stockRow: stockRow,
      lotUnit: lotUnit,
      quantity: remainingQty,
      delta: delta,
      status: remainingQty > 0
          ? stock.StockStatus.available.label
          : stock.StockStatus.sold.label,
      soldAt: remainingQty > 0 ? null : now,
      updatedAt: now,
    );

    await _insertStockMovement(
      stockRow: stockRow,
      movementType: 'SALE',
      sourceType: 'SALE',
      sourceId: sourceId,
      sourceNumber: sourceNumber,
      sourceLineNo: sourceLineNo,
      quantityDelta: -quantityToSell,
      grossWeightDelta: delta.grossWeight,
      netWeightDelta: delta.netWeight,
      fineWeightDelta: delta.fineWeight,
      reason: 'POS sale stock deduction',
      occurredAt: now,
    );
  }

  Future<void> _restoreLotStock({
    required StockItem stockRow,
    required int quantityToRestore,
    String? returnVoucher,
    required String sourceId,
    required String sourceNumber,
    required int sourceLineNo,
  }) async {
    final lotUnit = await _lotStockUnit(stockRow.id);
    if (lotUnit == null) {
      throw StateError('Linked stock lot ${stockRow.sku} no longer exists.');
    }

    if (lotUnit.read<String>('status') == stock.StockStatus.transferred.label) {
      throw StateError(
          'This stock lot is in transit. Receive or cancel its transfer before editing the sale or returning items to stock.');
    }

    final now = DateTime.now();
    final restoredQty = stockRow.quantity + quantityToRestore;
    final delta = await _saleRestoreDelta(
          stockItemId: stockRow.id,
          stockRow: stockRow,
          sourceId: sourceId,
          sourceLineNo: sourceLineNo,
        ) ??
        _lotDelta(
          stockRow: stockRow,
          unitRow: lotUnit,
          quantity: quantityToRestore,
          sign: 1,
        );

    await _writeLotBalance(
      stockRow: stockRow,
      lotUnit: lotUnit,
      quantity: restoredQty,
      delta: delta,
      status: stock.StockStatus.available.label,
      soldAt: null,
      updatedAt: now,
    );

    await _insertStockMovement(
      stockRow: stockRow,
      movementType: 'SALE_RESTORE',
      sourceType: returnVoucher == null ? 'SALE' : 'SALES_RETURN',
      sourceId: returnVoucher ?? sourceId,
      sourceNumber: returnVoucher ?? sourceNumber,
      sourceLineNo: sourceLineNo,
      quantityDelta: quantityToRestore,
      grossWeightDelta: delta.grossWeight,
      netWeightDelta: delta.netWeight,
      fineWeightDelta: delta.fineWeight,
      reason: returnVoucher == null
          ? 'Sale edit stock restore'
          : 'Sales return stock restore',
      occurredAt: now,
    );
  }

  Future<_StockLotDelta?> _saleRestoreDelta({
    required int stockItemId,
    required StockItem stockRow,
    required String sourceId,
    required int sourceLineNo,
  }) async {
    final row = await _db.customSelect(
      '''
      SELECT
        m.quantity_delta,
        m.gross_weight_delta,
        m.net_weight_delta,
        m.fine_weight_delta,
        COALESCE(i.stock_unit_cost, 0.0) AS bill_stock_unit_cost,
        COALESCE(i.making_charge, 0.0) AS bill_making_charge,
        COALESCE(i.net_weight, 0.0) AS bill_net_weight,
        u.purchase_voucher_item_id AS purchase_voucher_item_id
      FROM stock_movements m
      LEFT JOIN bill_items i ON CAST(i.bill_id AS TEXT) = m.source_id
          AND i.line_no = m.source_line_no
          AND i.linked_stock_item_id = m.stock_item_id
      LEFT JOIN stock_item_units u ON u.stock_item_id = m.stock_item_id
      WHERE m.stock_item_id = ?
        AND m.source_type = 'SALE'
        AND m.source_id = ?
        AND m.source_line_no = ?
        AND m.movement_type = 'SALE'
      ORDER BY m.id DESC
      LIMIT 1
      ''',
      variables: [
        Variable<int>(stockItemId),
        Variable<String>(sourceId),
        Variable<int>(sourceLineNo),
      ],
    ).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final gross = -row.read<double>('gross_weight_delta');
    final net = -row.read<double>('net_weight_delta');
    final fine = -row.read<double>('fine_weight_delta');
    final quantity = row.read<int>('quantity_delta').abs();
    final billStockUnitCost =
        row.readNullable<double>('bill_stock_unit_cost') ?? 0.0;
    final billMakingCharge =
        row.readNullable<double>('bill_making_charge') ?? 0.0;
    final purchaseSnapshot = await _purchaseRatioRestoreSnapshot(
      purchaseVoucherItemId: row.readNullable<int>('purchase_voucher_item_id'),
      soldNetWeight: row.readNullable<double>('bill_net_weight') ?? net,
    );
    return _StockLotDelta(
      grossWeight: gross,
      lessWeight: gross - net,
      netWeight: net,
      fineWeight: fine,
      wastageFineWeight: purchaseSnapshot.wastageFineWeight,
      valuationFineWeight: purchaseSnapshot.valuationFineWeight > 0
          ? purchaseSnapshot.valuationFineWeight
          : fine,
      unitCost: billStockUnitCost > 0
          ? billStockUnitCost
          : stockRow.purchasePrice * quantity,
      makingAmount: billMakingCharge,
    );
  }

  Future<_LotPurchaseRestoreSnapshot> _purchaseRatioRestoreSnapshot({
    required int? purchaseVoucherItemId,
    required double soldNetWeight,
  }) async {
    if (purchaseVoucherItemId == null || soldNetWeight <= 0) {
      return const _LotPurchaseRestoreSnapshot.zero();
    }
    final row = await _db.customSelect(
      '''
      SELECT
        net_weight,
        wastage_fine_weight,
        valuation_fine_weight,
        fine_weight
      FROM purchase_voucher_items
      WHERE id = ?
      LIMIT 1
      ''',
      variables: [Variable<int>(purchaseVoucherItemId)],
    ).getSingleOrNull();
    if (row == null) {
      return const _LotPurchaseRestoreSnapshot.zero();
    }

    final originalNetWeight = row.readNullable<double>('net_weight') ?? 0.0;
    if (originalNetWeight <= 0) {
      return const _LotPurchaseRestoreSnapshot.zero();
    }
    final factor = (soldNetWeight / originalNetWeight).clamp(0.0, 1.0);
    final originalWastage =
        row.readNullable<double>('wastage_fine_weight') ?? 0.0;
    final originalValuation =
        (row.readNullable<double>('valuation_fine_weight') ?? 0.0) > 0
            ? row.read<double>('valuation_fine_weight')
            : (row.readNullable<double>('fine_weight') ?? 0.0) +
                originalWastage;
    return _LotPurchaseRestoreSnapshot(
      wastageFineWeight: originalWastage * factor,
      valuationFineWeight: originalValuation * factor,
    );
  }

  Future<void> _writeLotBalance({
    required StockItem stockRow,
    required QueryRow lotUnit,
    required int quantity,
    required _StockLotDelta delta,
    required String status,
    required DateTime? soldAt,
    required DateTime updatedAt,
  }) async {
    final nextGross = _nonNegative(stockRow.grossWeight + delta.grossWeight);
    final nextLess = _nonNegative(stockRow.stoneWeight + delta.lessWeight);
    final nextNet = _nonNegative(stockRow.netWeight + delta.netWeight);
    await (_db.update(_db.stockItems)
          ..where((tbl) => tbl.id.equals(stockRow.id)))
        .write(
      StockItemsCompanion(
        quantity: Value(quantity),
        grossWeight: Value(nextGross),
        stoneWeight: Value(nextLess),
        netWeight: Value(nextNet),
        isActive: Value(quantity > 0),
        status: Value(status),
        updatedAt: Value(updatedAt),
      ),
    );

    await _db.customStatement(
      '''
      UPDATE stock_item_units
      SET gross_weight = ?,
          less_weight = ?,
          net_weight = ?,
          actual_fine_weight = ?,
          wastage_fine_weight = ?,
          valuation_fine_weight = ?,
          unit_cost = ?,
          making_amount = ?,
          status = ?,
          sold_at = ?,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        _nonNegative(lotUnit.read<double>('gross_weight') + delta.grossWeight),
        _nonNegative(lotUnit.read<double>('less_weight') + delta.lessWeight),
        _nonNegative(lotUnit.read<double>('net_weight') + delta.netWeight),
        _nonNegative(
          lotUnit.read<double>('actual_fine_weight') + delta.fineWeight,
        ),
        _nonNegative(
          lotUnit.read<double>('wastage_fine_weight') + delta.wastageFineWeight,
        ),
        _nonNegative(
          lotUnit.read<double>('valuation_fine_weight') +
              delta.valuationFineWeight,
        ),
        _nonNegative(lotUnit.read<double>('unit_cost') + delta.unitCost),
        _nonNegative(
            lotUnit.read<double>('making_amount') + delta.makingAmount),
        status,
        soldAt?.millisecondsSinceEpoch,
        updatedAt.millisecondsSinceEpoch,
        lotUnit.read<int>('id'),
      ],
    );
  }
}
