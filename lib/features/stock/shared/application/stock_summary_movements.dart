part of 'stock_summary_controller.dart';

extension _StockSummaryMovements on StockSummaryController {
  Future<Map<String, _PeriodMovement>> _loadMetalPeriodMovement(
    DateTime startOfDay,
    DateTime endOfDay,
  ) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        CASE
          WHEN LOWER(metal_type_snapshot) = 'gold' THEN 'Gold'
          WHEN LOWER(metal_type_snapshot) = 'silver' THEN 'Silver'
          WHEN LOWER(metal_type_snapshot) = 'diamond' THEN 'Diamond'
          WHEN LOWER(metal_type_snapshot) = 'platinum' THEN 'Platinum'
          ELSE COALESCE(NULLIF(TRIM(metal_type_snapshot), ''), 'Other')
        END AS metal,
        COALESCE(SUM(CASE WHEN movement_type = 'IN' THEN ABS(quantity_delta) ELSE 0 END), 0) AS inward_units,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE' THEN ABS(quantity_delta) ELSE 0 END), 0) AS outward_units,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE_RESTORE' THEN ABS(quantity_delta) ELSE 0 END), 0) AS restored_units,
        COALESCE(SUM(CASE WHEN movement_type = 'IN' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS inward_weight,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS outward_weight,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE_RESTORE' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS restored_weight
      FROM stock_movements
      WHERE occurred_at >= ? AND occurred_at < ?
      GROUP BY 1
      ''',
      variables: [
        drift.Variable<int>(startOfDay.millisecondsSinceEpoch),
        drift.Variable<int>(endOfDay.millisecondsSinceEpoch),
      ],
    ).get();

    return {
      for (final row in rows)
        _key(_readString(row, 'metal')): _PeriodMovement(
          inwardUnits: _readInt(row, 'inward_units'),
          outwardUnits: _readInt(row, 'outward_units'),
          restoredUnits: _readInt(row, 'restored_units'),
          inwardWeight: _readDouble(row, 'inward_weight'),
          outwardWeight: _readDouble(row, 'outward_weight'),
          restoredWeight: _readDouble(row, 'restored_weight'),
        ),
    };
  }

  Future<Map<String, _PeriodMovement>> _loadGradePeriodMovement(
    DateTime startOfDay,
    DateTime endOfDay,
  ) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        $_metalLabelExpression AS metal,
        $_gradeLabelExpression AS grade_label,
        COALESCE(SUM(CASE WHEN m.movement_type = 'IN' THEN ABS(m.quantity_delta) ELSE 0 END), 0) AS inward_units,
        COALESCE(SUM(CASE WHEN m.movement_type = 'SALE' THEN ABS(m.quantity_delta) ELSE 0 END), 0) AS outward_units,
        COALESCE(SUM(CASE WHEN m.movement_type = 'SALE_RESTORE' THEN ABS(m.quantity_delta) ELSE 0 END), 0) AS restored_units,
        COALESCE(SUM(CASE WHEN m.movement_type = 'IN' THEN ABS(m.net_weight_delta) ELSE 0 END), 0.0) AS inward_weight,
        COALESCE(SUM(CASE WHEN m.movement_type = 'SALE' THEN ABS(m.net_weight_delta) ELSE 0 END), 0.0) AS outward_weight,
        COALESCE(SUM(CASE WHEN m.movement_type = 'SALE_RESTORE' THEN ABS(m.net_weight_delta) ELSE 0 END), 0.0) AS restored_weight
      FROM stock_movements m
      LEFT JOIN stock_item_units u ON u.id = (
        SELECT MIN(first_unit.id)
        FROM stock_item_units first_unit
        WHERE first_unit.stock_item_id = m.stock_item_id
      )
      WHERE m.occurred_at >= ? AND m.occurred_at < ?
      GROUP BY 1, 2
      ''',
      variables: [
        drift.Variable<int>(startOfDay.millisecondsSinceEpoch),
        drift.Variable<int>(endOfDay.millisecondsSinceEpoch),
      ],
    ).get();

    return {
      for (final row in rows)
        _key('${_readString(row, 'metal')}|${_readString(row, 'grade_label')}'):
            _PeriodMovement(
          inwardUnits: _readInt(row, 'inward_units'),
          outwardUnits: _readInt(row, 'outward_units'),
          restoredUnits: _readInt(row, 'restored_units'),
          inwardWeight: _readDouble(row, 'inward_weight'),
          outwardWeight: _readDouble(row, 'outward_weight'),
          restoredWeight: _readDouble(row, 'restored_weight'),
        ),
    };
  }

  Future<List<StockSummaryMovement>> _loadRecentMovements() async {
    const limitPerType = 12;
    final rows = <drift.QueryRow>[
      ...await _loadRecentMovementRows('IN', limitPerType),
      ...await _loadRecentMovementRows('SALE', limitPerType),
      ...await _loadRecentMovementRows('SALE_RESTORE', limitPerType),
    ]..sort((a, b) {
        final leftDate = _readDate(a, 'occurred_at') ?? DateTime(0);
        final rightDate = _readDate(b, 'occurred_at') ?? DateTime(0);
        final dateCompare = rightDate.compareTo(leftDate);
        if (dateCompare != 0) return dateCompare;
        return _readInt(b, 'id').compareTo(_readInt(a, 'id'));
      });

    return rows
        .map(
          (row) => StockSummaryMovement(
            movementType: _readString(row, 'movement_type'),
            sourceNumber: _readString(row, 'source_number'),
            metal: _readString(row, 'metal'),
            itemName: _readString(row, 'item_name'),
            quantity: _readInt(row, 'quantity'),
            unitLabel: _readString(row, 'unit_label'),
            netWeight: _readDouble(row, 'net_weight'),
            occurredAt: _readDate(row, 'occurred_at'),
          ),
        )
        .toList(growable: false);
  }

  Future<List<drift.QueryRow>> _loadRecentMovementRows(
    String movementType,
    int limit,
  ) {
    return _db.customSelect(
      '''
      SELECT
        m.id,
        m.movement_type,
        COALESCE(m.source_number, '') AS source_number,
        COALESCE(m.metal_type_snapshot, '') AS metal,
        COALESCE(m.item_name_snapshot, '') AS item_name,
        ABS(m.quantity_delta) AS quantity,
        ABS(m.net_weight_delta) AS net_weight,
        COALESCE(
          NULLIF(TRIM(bi.quantity_unit_display_name), ''),
          CASE LOWER(COALESCE(s.quantity_mode, 'pieces'))
            WHEN 'pair' THEN 'PAIR'
            WHEN 'set' THEN 'SET'
            WHEN 'packet' THEN 'PACK'
            WHEN 'pack' THEN 'PACK'
            WHEN 'lot' THEN 'LOT'
            WHEN 'bulk' THEN 'LOT'
            ELSE 'PCS'
          END
        ) AS unit_label,
        m.occurred_at
      FROM stock_movements m
      LEFT JOIN stock_items s ON s.id = m.stock_item_id
      LEFT JOIN bill_items bi
        ON m.movement_type = 'SALE'
        AND m.source_type = 'SALE'
        AND bi.bill_id = CAST(m.source_id AS INTEGER)
        AND bi.line_no = m.source_line_no
      WHERE m.movement_type = ?
      ORDER BY m.occurred_at DESC, m.id DESC
      LIMIT ?
      ''',
      variables: [
        drift.Variable<String>(movementType),
        drift.Variable<int>(limit),
      ],
    ).get();
  }

  int _readInt(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toInt() : 0;
  }

  double _readDouble(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toDouble() : 0;
  }

  String _readString(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is String ? value.trim() : '';
  }

  List<String> _readCsv(drift.QueryRow row, String column) {
    final value = row.data[column];
    if (value is! String || value.trim().isEmpty) return const [];
    final seen = <String>{};
    final names = <String>[];
    for (final part in value.split(',')) {
      final name = part.trim();
      if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
      names.add(name);
    }
    return names;
  }

  String _key(String value) => value.trim().toLowerCase();

  DateTime? _readDate(drift.QueryRow row, String column) {
    final value = row.data[column];
    if (value is DateTime) return value;
    if (value is int && value > 0) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  int _positiveInt(int value) => value < 0 ? 0 : value;

  double _positiveDouble(double value) => value < 0 ? 0 : value;

  Future<void> _ensureSummarySchema() async {
    await _db.ensureStockInventorySchema();
  }
}
