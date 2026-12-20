part of 'market_refill_report_repository.dart';

extension _MarketRefillReportStockQueries on MarketRefillReportRepository {
  Future<List<drift.QueryRow>> _loadSoldRows(
    MarketRefillDateRange range,
  ) {
    return _db.customSelect(
      '''
      SELECT
        $_refillMetalExpression AS metal,
        $_refillGradeExpression AS grade_label,
        $_refillCompanyExpression AS company_name,
        COALESCE(
          NULLIF(TRIM(u.item_type), ''),
          NULLIF(TRIM(s.sub_category), ''),
          NULLIF(TRIM(m.item_name_snapshot), ''),
          'General'
        ) AS item_type,
        COALESCE(NULLIF(TRIM(COALESCE(s.quantity_mode, '')), ''), 'PIECES') AS quantity_mode,
        GROUP_CONCAT(DISTINCT NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), '')) AS company_names,
        GROUP_CONCAT(DISTINCT NULLIF(TRIM(COALESCE(u.item_name, s.item_name, m.item_name_snapshot, '')), '')) AS item_names,
        COALESCE(SUM(
          CASE
            WHEN m.movement_type = 'SALE' AND LOWER(COALESCE(s.quantity_mode, '')) = 'pair'
              THEN ABS(m.quantity_delta) * 1.0 / COALESCE(NULLIF(s.pieces_per_packet, 0), 2)
            WHEN m.movement_type = 'SALE' THEN ABS(m.quantity_delta)
            WHEN m.movement_type = 'SALE_RESTORE' AND LOWER(COALESCE(s.quantity_mode, '')) = 'pair'
              THEN -ABS(m.quantity_delta) * 1.0 / COALESCE(NULLIF(s.pieces_per_packet, 0), 2)
            WHEN m.movement_type = 'SALE_RESTORE' THEN -ABS(m.quantity_delta)
            ELSE 0
          END
        ), 0) AS sold_quantity,
        COALESCE(SUM(
          CASE
            WHEN m.movement_type = 'SALE' THEN ABS(m.net_weight_delta)
            WHEN m.movement_type = 'SALE_RESTORE' THEN -ABS(m.net_weight_delta)
            ELSE 0
          END
        ), 0.0) AS sold_weight,
        COUNT(DISTINCT NULLIF(TRIM(COALESCE(m.source_number, '')), '')) AS bill_count,
        COALESCE(
          (
            SELECT sm.source_number
            FROM stock_movements sm
            WHERE sm.stock_item_id = m.stock_item_id
              AND sm.movement_type = 'SALE'
              AND sm.occurred_at >= ? AND sm.occurred_at < ?
            ORDER BY sm.occurred_at DESC, sm.id DESC
            LIMIT 1
          ),
          ''
        ) AS latest_invoice,
        MAX(m.occurred_at) AS last_sold_at
      FROM stock_movements m
      LEFT JOIN stock_items s ON s.id = m.stock_item_id
      LEFT JOIN stock_item_units u ON u.id = (
        SELECT MIN(first_unit.id)
        FROM stock_item_units first_unit
        WHERE first_unit.stock_item_id = m.stock_item_id
      )
      WHERE m.movement_type IN ('SALE', 'SALE_RESTORE')
        AND m.occurred_at >= ? AND m.occurred_at < ?
      GROUP BY
        1,
        2,
        3,
        LOWER(COALESCE(NULLIF(TRIM(u.item_type), ''), NULLIF(TRIM(s.sub_category), ''), NULLIF(TRIM(m.item_name_snapshot), ''), 'general')),
        LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), 'pieces'))
      HAVING sold_quantity > 0 OR sold_weight > 0.001
      ORDER BY metal ASC, sold_quantity DESC, sold_weight DESC, item_type ASC
      ''',
      variables: [
        drift.Variable<int>(range.start.millisecondsSinceEpoch),
        drift.Variable<int>(range.end.millisecondsSinceEpoch),
        drift.Variable<int>(range.start.millisecondsSinceEpoch),
        drift.Variable<int>(range.end.millisecondsSinceEpoch),
      ],
    ).get();
  }

  Future<List<drift.QueryRow>> _loadAvailableRows() {
    return _db.customSelect('''
      SELECT
        $_refillUnitMetalExpression AS metal,
        $_refillUnitGradeExpression AS grade_label,
        $_refillUnitCompanyExpression AS company_name,
        COALESCE(
          NULLIF(TRIM(u.item_type), ''),
          NULLIF(TRIM(s.sub_category), ''),
          NULLIF(TRIM(u.item_name), ''),
          'General'
        ) AS item_type,
        COALESCE(NULLIF(TRIM(COALESCE(s.quantity_mode, '')), ''), 'PIECES') AS quantity_mode,
        COALESCE(SUM($_refillAvailableQuantityExpression), 0) AS available_quantity,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS available_weight
      FROM stock_item_units u
      LEFT JOIN stock_items s ON s.id = u.stock_item_id
      GROUP BY
        1,
        2,
        3,
        LOWER(COALESCE(NULLIF(TRIM(u.item_type), ''), NULLIF(TRIM(s.sub_category), ''), NULLIF(TRIM(u.item_name), ''), 'general')),
        LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), 'pieces'))
      HAVING available_quantity > 0 OR available_weight > 0.001
    ''').get();
  }

  Future<Map<String, MarketRefillLineProgress>> _loadLineProgress(
    int progressScope,
  ) async {
    final rows = await _db.customSelect(
      '''
      SELECT row_key, bought_quantity, is_checked
      FROM market_refill_line_progress
      WHERE progress_scope = ?
      ''',
      variables: [drift.Variable<int>(progressScope)],
    ).get();
    return {
      for (final row in rows)
        _readString(row, 'row_key'): MarketRefillLineProgress(
          rowKey: _readString(row, 'row_key'),
          boughtQuantity: _positiveInt(_readInt(row, 'bought_quantity')),
          purchaseDone: _readInt(row, 'is_checked') == 1,
        ),
    };
  }

  MarketRefillSummary _buildSummary(List<MarketRefillItemRow> rows) {
    return MarketRefillSummary(
      soldQuantity: rows.fold(0, (sum, row) => sum + row.soldQuantity),
      availableQuantity:
          rows.fold(0, (sum, row) => sum + row.availableQuantity),
      refillQuantity: rows.fold(0, (sum, row) => sum + row.refillQuantity),
      itemGroups: rows.length,
      metalGroups: rows.map((row) => row.metal.toLowerCase()).toSet().length,
      soldNetWeight: rows.fold(0, (sum, row) => sum + row.soldNetWeight),
      availableNetWeight:
          rows.fold(0, (sum, row) => sum + row.availableNetWeight),
    );
  }

  List<MarketRefillMetalSummary> _buildMetalSummary(
    List<MarketRefillItemRow> rows,
  ) {
    final groups = <String, List<MarketRefillItemRow>>{};
    for (final row in rows) {
      groups.putIfAbsent(row.metal, () => []).add(row);
    }
    return groups.entries.map((entry) {
      final metalRows = entry.value;
      return MarketRefillMetalSummary(
        metal: entry.key,
        soldQuantity: metalRows.fold(0, (sum, row) => sum + row.soldQuantity),
        availableQuantity:
            metalRows.fold(0, (sum, row) => sum + row.availableQuantity),
        refillQuantity:
            metalRows.fold(0, (sum, row) => sum + row.refillQuantity),
        itemGroups: metalRows.length,
        soldNetWeight: metalRows.fold(0, (sum, row) => sum + row.soldNetWeight),
        availableNetWeight:
            metalRows.fold(0, (sum, row) => sum + row.availableNetWeight),
      );
    }).toList(growable: false)
      ..sort((a, b) => a.metal.compareTo(b.metal));
  }
}
