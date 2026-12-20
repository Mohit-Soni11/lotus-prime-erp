part of '../pos_checkout_repository.dart';

extension _StockUnitMovements on _CheckoutStock {
  Future<void> _restoreStock({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
    required int quantityToRestore,
    required String sourceId,
    required String sourceNumber,
    required int sourceLineNo,
  }) async {
    final stockRow = await (_db.select(_db.stockItems)
          ..where((tbl) => tbl.id.equals(stockItemId)))
        .getSingleOrNull();

    if (stockRow == null) {
      throw StateError(
        'Linked stock item #$stockItemId no longer exists; sale edit cannot safely restore inventory.',
      );
    }

    final restoredQty = stockRow.quantity + quantityToRestore;
    final isLotStock = await _isLotStockItem(stockItemId);
    if (isLotStock) {
      await _restoreLotStock(
        stockRow: stockRow,
        quantityToRestore: quantityToRestore,
        sourceId: sourceId,
        sourceNumber: sourceNumber,
        sourceLineNo: sourceLineNo,
      );
      return;
    }

    await (_db.update(_db.stockItems)
          ..where((tbl) => tbl.id.equals(stockItemId)))
        .write(
      StockItemsCompanion(
        quantity: Value(restoredQty),
        isActive: const Value(true),
        status: Value(stock.StockStatus.available.label),
        updatedAt: Value(DateTime.now()),
      ),
    );
    final now = DateTime.now();
    final restoredUnits = await _markStockUnitsAvailable(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
      quantityToRestore: quantityToRestore,
      restoredAt: now,
    );
    final delta = _deltaFromRows(restoredUnits, quantityToRestore, 1);
    await _insertStockMovement(
      stockRow: stockRow,
      movementType: 'SALE_RESTORE',
      sourceType: 'SALE',
      sourceId: sourceId,
      sourceNumber: sourceNumber,
      sourceLineNo: sourceLineNo,
      quantityDelta: quantityToRestore,
      grossWeightDelta: delta.grossWeight,
      netWeightDelta: delta.netWeight,
      fineWeightDelta: delta.fineWeight,
      reason: 'Sale edit stock restore',
      occurredAt: now,
    );
  }

  Future<void> _deductStock({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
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
    final stockRow = await (_db.select(_db.stockItems)
          ..where((tbl) => tbl.id.equals(stockItemId)))
        .getSingleOrNull();

    if (stockRow == null) {
      throw StateError(
        'Selected stock item #$stockItemId no longer exists.',
      );
    }

    final isAvailable = stockRow.isActive &&
        stockRow.status == stock.StockStatus.available.label;
    if (!isAvailable) {
      throw StateError(
        'Stock item ${stockRow.sku} is no longer available for sale.',
      );
    }

    if (stockRow.quantity < quantityToSell) {
      throw StateError(
        'Only ${stockRow.quantity} unit(s) left for ${stockRow.sku}.',
      );
    }

    final normalizedStockRow = await _normalizeUntrackedLotStock(
      stockRow,
      currentSourceId: sourceId,
    );
    final isLotStock = await _isLotStockItem(stockItemId);
    if (isLotStock) {
      await _deductLotStock(
        stockRow: normalizedStockRow,
        quantityToSell: quantityToSell,
        saleGrossWeight: saleGrossWeight,
        saleLessWeight: saleLessWeight,
        saleNetWeight: saleNetWeight,
        saleFineWeight: saleFineWeight,
        saleLineAmount: saleLineAmount,
        saleMakingAmount: saleMakingAmount,
        sourceId: sourceId,
        sourceNumber: sourceNumber,
        sourceLineNo: sourceLineNo,
      );
      return;
    }

    final soldAt = DateTime.now();
    final soldUnits = await _markStockUnitsSold(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
      quantityToSell: quantityToSell,
      soldAt: soldAt,
    );
    if (soldUnits.length < quantityToSell) {
      throw StateError(
        'Only ${soldUnits.length} stock unit(s) could be reserved for ${stockRow.sku}.',
      );
    }

    final delta = _deltaFromRows(soldUnits, quantityToSell, -1);
    if ((saleNetWeight + delta.netWeight).abs() > 0.0005) {
      throw StateError('Sale net weight must match the selected stock units.');
    }
    if (quantityToSell > 1) {
      for (final unit in soldUnits) {
        await _db.customStatement("""
          INSERT INTO stock_unit_status_events
            (stock_unit_id,stock_item_id,unit_code,huid,batch_code,previous_status,new_status,reason,source_type,source_number,created_at)
          SELECT id,stock_item_id,unit_code,huid,batch_code,'Available','Sold','POS sale','SALE_LINE',?,?
          FROM stock_item_units WHERE id = ?
        """, [
          '$sourceId/$sourceLineNo',
          soldAt.millisecondsSinceEpoch,
          unit.read<int>('id')
        ]);
      }
    }
    final remainingQty = stockRow.quantity - quantityToSell;
    await (_db.update(_db.stockItems)
          ..where((tbl) => tbl.id.equals(stockItemId)))
        .write(
      StockItemsCompanion(
        quantity: Value(remainingQty),
        isActive: Value(remainingQty > 0),
        status: Value(
          remainingQty > 0
              ? stock.StockStatus.available.label
              : stock.StockStatus.sold.label,
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
    final now = soldAt;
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

  Future<List<QueryRow>> _markStockUnitsSold({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
    required int quantityToSell,
    required DateTime soldAt,
  }) async {
    final unitsToSell = await _stockUnitsForSale(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
      quantityToSell: quantityToSell,
    );
    if (unitsToSell.length < quantityToSell) {
      return unitsToSell;
    }

    for (final unit in unitsToSell) {
      final status = unit.read<String>('status');
      if (status != stock.StockStatus.available.label) {
        throw StateError(
            'Selected stock unit is no longer available for sale.');
      }
    }

    final ids = unitsToSell.map((row) => row.read<int>('id')).toList();
    final placeholders = List.filled(ids.length, '?').join(', ');
    await _db.customStatement(
      '''
      UPDATE stock_item_units
      SET status = ?, sold_at = ?, updated_at = ?
      WHERE id IN ($placeholders)
      ''',
      [
        stock.StockStatus.sold.label,
        soldAt.millisecondsSinceEpoch,
        soldAt.millisecondsSinceEpoch,
        ...ids,
      ],
    );
    return unitsToSell;
  }

  Future<List<QueryRow>> _stockUnitsForSale({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
    required int quantityToSell,
  }) async {
    final selected = await _selectedStockUnit(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
    );
    final selectedId = selected?.read<int>('id');
    final units = <QueryRow>[
      if (selected != null) selected,
    ];

    final remaining = quantityToSell - units.length;
    if (remaining > 0) {
      final rows = selectedId == null
          ? await _db.customSelect(
              '''
              SELECT $_stockUnitSaleColumns
              FROM stock_item_units
              WHERE stock_item_id = ?
                AND status = ?
              ORDER BY piece_no ASC, id ASC
              LIMIT ?
              ''',
              variables: [
                Variable<int>(stockItemId),
                Variable<String>(stock.StockStatus.available.label),
                Variable<int>(remaining),
              ],
            ).get()
          : await _db.customSelect(
              '''
              SELECT $_stockUnitSaleColumns
              FROM stock_item_units
              WHERE stock_item_id = ?
                AND status = ?
                AND id <> ?
              ORDER BY piece_no ASC, id ASC
              LIMIT ?
              ''',
              variables: [
                Variable<int>(stockItemId),
                Variable<String>(stock.StockStatus.available.label),
                Variable<int>(selectedId),
                Variable<int>(remaining),
              ],
            ).get();
      units.addAll(rows);
    }

    return units;
  }

  Future<QueryRow?> _selectedStockUnit({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
  }) async {
    final whereClause = _stockUnitWhereClause(
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
    );
    if (whereClause == null) {
      return null;
    }
    final variables = _stockUnitWhereVariables(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
    );
    return _db.customSelect(
      '''
      SELECT $_stockUnitSaleColumns
      FROM stock_item_units
      WHERE $whereClause
      LIMIT 1
      ''',
      variables: variables,
    ).getSingleOrNull();
  }

  Future<List<QueryRow>> _markStockUnitsAvailable({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
    required int quantityToRestore,
    required DateTime restoredAt,
  }) async {
    final selected = await _selectedStockUnit(
      stockItemId: stockItemId,
      stockUnitId: stockUnitId,
      stockUnitCode: stockUnitCode,
    );
    final selectedId = selected?.read<int>('id');
    final units = <QueryRow>[
      if (selected != null) selected,
    ];

    final remaining = quantityToRestore - units.length;
    if (remaining > 0) {
      final rows = selectedId == null
          ? await _db.customSelect(
              '''
              SELECT $_stockUnitSaleColumns
              FROM stock_item_units
              WHERE stock_item_id = ?
                AND status = ?
              ORDER BY sold_at DESC, id DESC
              LIMIT ?
              ''',
              variables: [
                Variable<int>(stockItemId),
                Variable<String>(stock.StockStatus.sold.label),
                Variable<int>(remaining),
              ],
            ).get()
          : await _db.customSelect(
              '''
              SELECT $_stockUnitSaleColumns
              FROM stock_item_units
              WHERE stock_item_id = ?
                AND status = ?
                AND id <> ?
              ORDER BY sold_at DESC, id DESC
              LIMIT ?
              ''',
              variables: [
                Variable<int>(stockItemId),
                Variable<String>(stock.StockStatus.sold.label),
                Variable<int>(selectedId),
                Variable<int>(remaining),
              ],
            ).get();
      units.addAll(rows);
    }

    if (units.isEmpty) {
      return const [];
    }

    final ids = units.map((row) => row.read<int>('id')).toList();
    final placeholders = List.filled(ids.length, '?').join(', ');
    await _db.customStatement(
      '''
      UPDATE stock_item_units
      SET status = ?, sold_at = NULL, updated_at = ?
      WHERE id IN ($placeholders)
      ''',
      [
        stock.StockStatus.available.label,
        restoredAt.millisecondsSinceEpoch,
        ...ids,
      ],
    );
    return units;
  }
}
