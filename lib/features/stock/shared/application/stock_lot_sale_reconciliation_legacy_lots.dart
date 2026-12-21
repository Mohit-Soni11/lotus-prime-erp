part of 'stock_lot_sale_reconciliation_service.dart';

extension _StockLotSaleReconciliationLegacyLots
    on StockLotSaleReconciliationService {
  Future<void> _repairLegacyGoldBulkLineTotals() async {
    final rows = await _db.customSelect(
      '''
      SELECT
        s.id AS stock_item_id,
        u.id AS unit_id,
        pvi.id AS purchase_voucher_item_id,
        pvi.quantity AS original_quantity,
        pvi.gross_weight AS original_gross_weight,
        pvi.less_weight AS original_less_weight,
        pvi.net_weight AS original_net_weight,
        pvi.fine_weight AS original_fine_weight,
        pvi.wastage_fine_weight AS original_wastage_fine_weight,
        pvi.valuation_fine_weight AS original_valuation_fine_weight,
        pvi.line_amount AS line_amount,
        pvi.rate AS rate_per_gram
      FROM stock_items s
      INNER JOIN stock_item_units u ON u.stock_item_id = s.id
      INNER JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      LEFT JOIN (
        SELECT linked_stock_item_id AS stock_item_id, COUNT(*) AS sale_count
        FROM bill_items
        WHERE linked_stock_item_id IS NOT NULL
        GROUP BY linked_stock_item_id
      ) sold ON sold.stock_item_id = s.id
      WHERE lower(u.status)='available' AND LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'gold'
        AND LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
        AND TRIM(COALESCE(u.huid, '')) = ''
        AND COALESCE(pvi.quantity, 0) > 1
        AND COALESCE(pvi.rate, 0.0) > 0
        AND COALESCE(pvi.valuation_fine_weight, 0.0) > 0
        AND COALESCE(sold.sale_count, 0) = 0
        AND (COALESCE(pvi.line_amount, 0.0) / COALESCE(pvi.rate, 1.0))
              > COALESCE(pvi.valuation_fine_weight, 0.0) * 1.75
        AND (COALESCE(pvi.line_amount, 0.0) / COALESCE(pvi.rate, 1.0))
              BETWEEN COALESCE(pvi.valuation_fine_weight, 0.0) * COALESCE(pvi.quantity, 1) * 0.70
              AND COALESCE(pvi.valuation_fine_weight, 0.0) * COALESCE(pvi.quantity, 1) * 1.30
      ''',
    ).get();

    if (rows.isEmpty) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    for (final row in rows) {
      final stockItemId = row.read<int>('stock_item_id');
      final unitId = row.read<int>('unit_id');
      final purchaseVoucherItemId = row.read<int>('purchase_voucher_item_id');
      final quantity = _positiveInt(row.read<int>('original_quantity'));
      if (quantity <= 1) {
        continue;
      }

      final grossWeight = _readDouble(row, 'original_gross_weight') * quantity;
      final lessWeight = _readDouble(row, 'original_less_weight') * quantity;
      final netWeight = _readDouble(row, 'original_net_weight') * quantity;
      final fineWeight = _readDouble(row, 'original_fine_weight') * quantity;
      final wastageFineWeight =
          _readDouble(row, 'original_wastage_fine_weight') * quantity;
      final valuationFineWeight =
          _readDouble(row, 'original_valuation_fine_weight') * quantity;

      await _db.customStatement(
        '''
        UPDATE purchase_voucher_items
        SET gross_weight = ?,
            less_weight = ?,
            net_weight = ?,
            fine_weight = ?,
            wastage_fine_weight = ?,
            valuation_fine_weight = ?
        WHERE id = ?
        ''',
        [
          grossWeight,
          lessWeight,
          netWeight,
          fineWeight,
          wastageFineWeight,
          valuationFineWeight,
          purchaseVoucherItemId,
        ],
      );

      await _db.customStatement(
        '''
        UPDATE stock_items
        SET gross_weight = ?,
            stone_weight = ?,
            net_weight = ?,
            updated_at = ?
        WHERE id = ?
        ''',
        [
          grossWeight,
          lessWeight,
          netWeight,
          now,
          stockItemId,
        ],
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
            updated_at = ?
        WHERE id = ?
        ''',
        [
          grossWeight,
          lessWeight,
          netWeight,
          fineWeight,
          wastageFineWeight,
          valuationFineWeight,
          now,
          unitId,
        ],
      );

      await _db.customStatement(
        '''
        UPDATE stock_movements
        SET gross_weight_delta = ?,
            net_weight_delta = ?,
            fine_weight_delta = ?,
            updated_at = ?
        WHERE stock_item_id = ?
          AND movement_type = 'IN'
          AND source_type = 'PURCHASE'
        ''',
        [
          grossWeight,
          netWeight,
          fineWeight,
          now,
          stockItemId,
        ],
      );
    }
  }

  Future<void> _normalizeUntrackedBulkLots() async {
    final stockRows = await _db.customSelect(
      '''
      SELECT
        s.id AS stock_item_id,
        s.sku AS sku,
        s.quantity AS current_quantity,
        COUNT(u.id) AS available_units,
        COALESCE(SUM(CASE WHEN LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%' THEN 1 ELSE 0 END), 0) AS lot_units
      FROM stock_items s
      INNER JOIN stock_item_units u ON u.stock_item_id = s.id
      WHERE u.status = ?
        AND NOT EXISTS (SELECT 1 FROM stock_item_units moved WHERE moved.stock_item_id=s.id AND lower(moved.status)='transferred')
        AND TRIM(COALESCE(u.huid, '')) = ''
        AND NOT EXISTS (
          SELECT 1
          FROM stock_item_units hu
          WHERE hu.stock_item_id = s.id
            AND TRIM(COALESCE(hu.huid, '')) <> ''
        )
      GROUP BY s.id
      HAVING available_units > 1 OR (lot_units = 0 AND
         (SELECT COUNT(*) FROM stock_item_units all_units WHERE all_units.stock_item_id=s.id)>1)
      ''',
      variables: [drift.Variable<String>(StockStatus.available.label)],
    ).get();

    for (final stockRow in stockRows) {
      await _normalizeStockRow(stockRow);
    }
  }

  Future<void> _normalizeStockRow(drift.QueryRow stockRow) async {
    final stockItemId = stockRow.read<int>('stock_item_id');
    final sku = stockRow.read<String>('sku');
    final availableRows = await _db.customSelect(
      '''
      SELECT id,
             purchase_voucher_item_id,
             gross_weight,
             less_weight,
             net_weight,
             actual_fine_weight,
             wastage_fine_weight,
             valuation_fine_weight,
             unit_cost,
             making_amount
      FROM stock_item_units
      WHERE stock_item_id = ?
        AND status = ?
        AND TRIM(COALESCE(huid, '')) = ''
      ORDER BY
        CASE WHEN LOWER(COALESCE(unit_code, '')) LIKE '%lot%' THEN 0 ELSE 1 END,
        id ASC
      ''',
      variables: [
        drift.Variable<int>(stockItemId),
        drift.Variable<String>(StockStatus.available.label),
      ],
    ).get();

    if (availableRows.isEmpty) {
      return;
    }

    final unitBalance = _unitBalanceFromRows(availableRows);
    final sourceBalance = await _sourceBalanceForStock(
      stockItemId: stockItemId,
      availableRows: availableRows,
    );
    final balance = sourceBalance ?? unitBalance;
    final keeper = availableRows.first;
    final keeperId = keeper.read<int>('id');
    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.customStatement(
      '''
      UPDATE stock_item_units
      SET unit_code = ?,
          piece_no = 1,
          gross_weight = ?,
          less_weight = ?,
          net_weight = ?,
          actual_fine_weight = ?,
          wastage_fine_weight = ?,
          valuation_fine_weight = ?,
          unit_cost = ?,
          making_amount = ?,
          status = ?,
          sold_at = NULL,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        '$sku-LOT',
        balance.grossWeight,
        balance.lessWeight,
        balance.netWeight,
        balance.fineWeight,
        balance.wastageFineWeight,
        balance.valuationFineWeight,
        balance.unitCost,
        unitBalance.makingAmount,
        StockStatus.available.label,
        now,
        keeperId,
      ],
    );

    final idsToDelete = availableRows
        .skip(1)
        .map((row) => row.read<int>('id'))
        .toList(growable: false);
    if (idsToDelete.isNotEmpty) {
      final placeholders = List.filled(idsToDelete.length, '?').join(', ');
      await _db.customStatement(
        '''
        DELETE FROM stock_item_units
        WHERE id IN ($placeholders)
        ''',
        idsToDelete,
      );
    }

    final currentQuantity = stockRow.read<int>('current_quantity');
    final quantity = currentQuantity > 0 ? currentQuantity : 1;
    await _db.customStatement(
      '''
      UPDATE stock_items
      SET quantity = ?,
          gross_weight = ?,
          stone_weight = ?,
          net_weight = ?,
          status = ?,
          is_active = 1,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        quantity,
        balance.grossWeight,
        balance.lessWeight,
        balance.netWeight,
        StockStatus.available.label,
        now,
        stockItemId,
      ],
    );
  }

  _StockLotBalance _unitBalanceFromRows(List<drift.QueryRow> rows) {
    double sum(String column) => rows.fold(
          0,
          (total, row) => total + _readDouble(row, column),
        );
    return _StockLotBalance(
      grossWeight: sum('gross_weight'),
      lessWeight: sum('less_weight'),
      netWeight: sum('net_weight'),
      fineWeight: sum('actual_fine_weight'),
      wastageFineWeight: sum('wastage_fine_weight'),
      valuationFineWeight: sum('valuation_fine_weight'),
      unitCost: sum('unit_cost'),
      makingAmount: sum('making_amount'),
    );
  }

  Future<_StockLotBalance?> _sourceBalanceForStock({
    required int stockItemId,
    required List<drift.QueryRow> availableRows,
  }) async {
    final purchaseItemIds = availableRows
        .map((row) => row.readNullable<int>('purchase_voucher_item_id'))
        .whereType<int>()
        .toSet();
    if (purchaseItemIds.length != 1) {
      return null;
    }

    final row = await _db.customSelect(
      '''
      SELECT
        pvi.gross_weight AS original_gross_weight,
        pvi.less_weight AS original_less_weight,
        pvi.net_weight AS original_net_weight,
        pvi.fine_weight AS original_fine_weight,
        pvi.wastage_fine_weight AS original_wastage_fine_weight,
        pvi.valuation_fine_weight AS original_valuation_fine_weight,
        pvi.line_amount AS original_line_amount,
        COALESCE(sales.sold_gross_weight, 0.0) AS sold_gross_weight,
        COALESCE(sales.sold_less_weight, 0.0) AS sold_less_weight,
        COALESCE(sales.sold_net_weight, 0.0) AS sold_net_weight,
        COALESCE(sales.sold_fine_weight, 0.0) AS sold_fine_weight,
        COALESCE(sales.sold_amount, 0.0) AS sold_amount
      FROM purchase_voucher_items pvi
      LEFT JOIN (
        SELECT
          bi.linked_stock_item_id AS stock_item_id,
          SUM(COALESCE(bi.gross_weight, 0.0)) AS sold_gross_weight,
          SUM(COALESCE(bi.less_weight, 0.0)) AS sold_less_weight,
          SUM(COALESCE(bi.net_weight, 0.0)) AS sold_net_weight,
          SUM(COALESCE(bi.fine_weight, 0.0)) AS sold_fine_weight,
          SUM(COALESCE(bi.item_total, 0.0)) AS sold_amount
        FROM bill_items bi
        INNER JOIN bills b ON b.id = bi.bill_id
        WHERE bi.linked_stock_item_id = ?
          AND UPPER(COALESCE(b.status, 'ACTIVE')) <> 'VOID'
        GROUP BY bi.linked_stock_item_id
      ) sales ON sales.stock_item_id = ?
      WHERE pvi.id = ?
      ''',
      variables: [
        drift.Variable<int>(stockItemId),
        drift.Variable<int>(stockItemId),
        drift.Variable<int>(purchaseItemIds.single),
      ],
    ).getSingleOrNull();
    if (row == null) {
      return null;
    }

    final originalNet = _readDouble(row, 'original_net_weight');
    final availableNet = _positiveDouble(
      _readDouble(row, 'original_net_weight') -
          _readDouble(row, 'sold_net_weight'),
    );
    final remainingFactor = originalNet <= 0 ? 0.0 : availableNet / originalNet;
    return _StockLotBalance(
      grossWeight: _positiveDouble(
        _readDouble(row, 'original_gross_weight') -
            _readDouble(row, 'sold_gross_weight'),
      ),
      lessWeight: _positiveDouble(
        _readDouble(row, 'original_less_weight') -
            _readDouble(row, 'sold_less_weight'),
      ),
      netWeight: availableNet,
      fineWeight: _positiveDouble(
        _readDouble(row, 'original_fine_weight') -
            _readDouble(row, 'sold_fine_weight'),
      ),
      wastageFineWeight: _positiveDouble(
        _readDouble(row, 'original_wastage_fine_weight') * remainingFactor,
      ),
      valuationFineWeight: _positiveDouble(
        _readDouble(row, 'original_valuation_fine_weight') * remainingFactor,
      ),
      unitCost: _positiveDouble(
        _readDouble(row, 'original_line_amount') -
            _readDouble(row, 'sold_amount'),
      ),
      makingAmount: 0,
    );
  }
}
