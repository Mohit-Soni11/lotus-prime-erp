part of 'stock_summary_controller.dart';

extension _StockSummaryBalances on StockSummaryController {
  Future<_CurrentSnapshot> _loadCurrentSnapshot() async {
    final row = await _db.customSelect('''
      SELECT
        COALESCE(SUM($_availableQuantityExpression), 0) AS available_units,
        COALESCE(SUM($_soldQuantityExpression), 0) AS sold_units,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS available_weight,
        COALESCE(SUM($_soldWeightExpression), 0.0) AS sold_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.actual_fine_weight ELSE 0 END), 0.0) AS available_fine
      FROM stock_item_units u
      LEFT JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      $_soldWeightJoin
    ''').getSingle();

    return _CurrentSnapshot(
      availableUnits: _readInt(row, 'available_units'),
      soldUnits: _readInt(row, 'sold_units'),
      availableWeight: _readDouble(row, 'available_weight'),
      soldWeight: _readDouble(row, 'sold_weight'),
      availableFine: _readDouble(row, 'available_fine'),
    );
  }

  Future<_TodayMovement> _loadTodayMovement(
    DateTime startOfDay,
    DateTime endOfDay,
  ) async {
    final row = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN movement_type = 'IN' THEN ABS(quantity_delta) ELSE 0 END), 0) AS inward_units,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE' THEN ABS(quantity_delta) ELSE 0 END), 0) AS outward_units,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE_RESTORE' THEN ABS(quantity_delta) ELSE 0 END), 0) AS restored_units,
        COALESCE(SUM(CASE WHEN movement_type = 'IN' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS inward_weight,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS outward_weight,
        COALESCE(SUM(CASE WHEN movement_type = 'SALE_RESTORE' THEN ABS(net_weight_delta) ELSE 0 END), 0.0) AS restored_weight
      FROM stock_movements
      WHERE occurred_at >= ? AND occurred_at < ?
      ''',
      variables: [
        drift.Variable<int>(startOfDay.millisecondsSinceEpoch),
        drift.Variable<int>(endOfDay.millisecondsSinceEpoch),
      ],
    ).getSingle();

    return _TodayMovement(
      inwardUnits: _readInt(row, 'inward_units'),
      outwardUnits: _readInt(row, 'outward_units'),
      restoredUnits: _readInt(row, 'restored_units'),
      inwardWeight: _readDouble(row, 'inward_weight'),
      outwardWeight: _readDouble(row, 'outward_weight'),
      restoredWeight: _readDouble(row, 'restored_weight'),
    );
  }

  Future<List<StockSummaryMetal>> _loadMetalSummary(
    Map<String, _PeriodMovement> periodMovement,
  ) async {
    final rows = await _db.customSelect('''
      SELECT
        $_metalLabelExpression AS metal,
        COALESCE(SUM($_availableQuantityExpression), 0) AS available_units,
        COALESCE(SUM($_soldQuantityExpression), 0) AS sold_units,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.gross_weight ELSE 0 END), 0.0) AS gross_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS net_weight,
        COALESCE(SUM($_soldWeightExpression), 0.0) AS sold_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.actual_fine_weight ELSE 0 END), 0.0) AS actual_fine
      FROM stock_item_units u
      LEFT JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      $_soldWeightJoin
      GROUP BY LOWER(u.metal_type)
      ORDER BY available_units DESC, metal ASC
    ''').get();

    return rows
        .map(
          (row) {
            final metal = _readString(row, 'metal');
            final closingUnits = _readInt(row, 'available_units');
            final closingWeight = _readDouble(row, 'net_weight');
            final movement =
                periodMovement[_key(metal)] ?? const _PeriodMovement.empty();
            return StockSummaryMetal(
              metal: metal,
              openingUnits: _positiveInt(
                closingUnits -
                    movement.inwardUnits -
                    movement.restoredUnits +
                    movement.outwardUnits,
              ),
              inwardUnits: movement.inwardUnits,
              outwardUnits: movement.outwardUnits,
              restoredUnits: movement.restoredUnits,
              closingUnits: closingUnits,
              availableUnits: closingUnits,
              soldUnits: _readInt(row, 'sold_units'),
              openingWeight: _positiveDouble(
                closingWeight -
                    movement.inwardWeight -
                    movement.restoredWeight +
                    movement.outwardWeight,
              ),
              inwardWeight: movement.inwardWeight,
              outwardWeight: movement.outwardWeight,
              restoredWeight: movement.restoredWeight,
              closingWeight: closingWeight,
              grossWeight: _readDouble(row, 'gross_weight'),
              netWeight: closingWeight,
              soldWeight: _readDouble(row, 'sold_weight'),
              totalWeight: closingWeight + _readDouble(row, 'sold_weight'),
              actualFine: _readDouble(row, 'actual_fine'),
            );
          },
        )
        .where((item) => item.availableUnits > 0 || item.soldUnits > 0)
        .toList(growable: false);
  }

  Future<List<StockSummaryGrade>> _loadGradeSummary(
    Map<String, _PeriodMovement> periodMovement,
  ) async {
    final rows = await _db.customSelect('''
      SELECT
        $_metalLabelExpression AS metal,
        $_gradeLabelExpression AS grade_label,
        COALESCE(SUM($_availableQuantityExpression), 0) AS available_units,
        COALESCE(SUM($_soldQuantityExpression), 0) AS sold_units,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS net_weight,
        COALESCE(SUM($_soldWeightExpression), 0.0) AS sold_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.actual_fine_weight ELSE 0 END), 0.0) AS actual_fine
      FROM stock_item_units u
      LEFT JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      $_soldWeightJoin
      GROUP BY 1, 2
      ORDER BY LOWER(u.metal_type), MAX(u.purity_percent) DESC
      LIMIT 24
    ''').get();

    return rows
        .map(
          (row) {
            final metal = _readString(row, 'metal');
            final gradeLabel = _readString(row, 'grade_label');
            final closingUnits = _readInt(row, 'available_units');
            final closingWeight = _readDouble(row, 'net_weight');
            final movement = periodMovement[_key('$metal|$gradeLabel')] ??
                const _PeriodMovement.empty();
            return StockSummaryGrade(
              metal: metal,
              gradeLabel: gradeLabel,
              openingUnits: _positiveInt(
                closingUnits -
                    movement.inwardUnits -
                    movement.restoredUnits +
                    movement.outwardUnits,
              ),
              inwardUnits: movement.inwardUnits,
              outwardUnits: movement.outwardUnits,
              restoredUnits: movement.restoredUnits,
              closingUnits: closingUnits,
              availableUnits: closingUnits,
              soldUnits: _readInt(row, 'sold_units'),
              openingWeight: _positiveDouble(
                closingWeight -
                    movement.inwardWeight -
                    movement.restoredWeight +
                    movement.outwardWeight,
              ),
              inwardWeight: movement.inwardWeight,
              outwardWeight: movement.outwardWeight,
              restoredWeight: movement.restoredWeight,
              closingWeight: closingWeight,
              netWeight: closingWeight,
              soldWeight: _readDouble(row, 'sold_weight'),
              totalWeight: closingWeight + _readDouble(row, 'sold_weight'),
              actualFine: _readDouble(row, 'actual_fine'),
            );
          },
        )
        .where((item) => item.availableUnits > 0 || item.soldUnits > 0)
        .toList(growable: false);
  }

  Future<List<StockSummaryItem>> _loadItemSummary() async {
    final rows = await _db.customSelect('''
      SELECT
        $_metalLabelExpression AS metal,
        $_gradeLabelExpression AS grade_label,
        COALESCE(
          NULLIF(TRIM(u.item_type), ''),
          NULLIF(TRIM(s.sub_category), ''),
          NULLIF(TRIM(u.item_name), ''),
          'Unnamed Stock'
        ) AS item_name,
        COALESCE(
          NULLIF(TRIM(u.item_type), ''),
          NULLIF(TRIM(s.sub_category), ''),
          'General'
        ) AS item_type,
        COALESCE(NULLIF(TRIM(u.segment), ''), 'General') AS segment,
        COUNT(*) AS total_units,
        COALESCE(SUM($_availableQuantityExpression), 0) AS available_units,
        COALESCE(SUM($_soldQuantityExpression), 0) AS sold_units,
        COALESCE(SUM(
          CASE
            WHEN $_isLotUnitExpression THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1)
            ELSE 1
          END
        ), 0) AS total_pieces,
        COALESCE(SUM($_availableQuantityExpression), 0) AS available_pieces,
        COALESCE(SUM($_soldQuantityExpression), 0) AS sold_pieces,
        COUNT(DISTINCT NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), '')) AS company_count,
        GROUP_CONCAT(DISTINCT NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), '')) AS company_names,
        COUNT(DISTINCT CASE WHEN COALESCE(u.purity_percent, 0.0) > 0 THEN printf('%.2f', u.purity_percent) ELSE NULL END) AS purity_group_count,
        COALESCE(SUM(CASE WHEN LOWER(COALESCE(s.quantity_mode, '')) IN ('packet', 'pack') THEN COALESCE(NULLIF(s.packet_count, 0), 0) ELSE 0 END), 0) AS total_sets,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' AND LOWER(COALESCE(s.quantity_mode, '')) IN ('packet', 'pack') THEN COALESCE(NULLIF(s.packet_count, 0), 0) ELSE 0 END), 0) AS available_sets,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.gross_weight ELSE 0 END), 0.0) AS gross_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS available_weight,
        COALESCE(SUM($_soldWeightExpression), 0.0) AS sold_weight,
        COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.actual_fine_weight ELSE 0 END), 0.0) AS actual_fine
      FROM stock_item_units u
      LEFT JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      $_soldWeightJoin
      GROUP BY
        1,
        2,
        LOWER(COALESCE(NULLIF(TRIM(u.item_type), ''), NULLIF(TRIM(s.sub_category), ''), NULLIF(TRIM(u.item_name), ''), 'unnamed stock')),
        LOWER(COALESCE(NULLIF(TRIM(u.segment), ''), 'general'))
      HAVING total_pieces > 0 OR sold_pieces > 0 OR total_units > 0
      ORDER BY metal ASC, grade_label ASC, available_pieces DESC, total_pieces DESC, item_name ASC
    ''').get();

    return rows
        .map(
          (row) {
            final availableWeight = _readDouble(row, 'available_weight');
            final soldWeight = _readDouble(row, 'sold_weight');
            return StockSummaryItem(
              metal: _readString(row, 'metal'),
              gradeLabel: _readString(row, 'grade_label'),
              itemName: _readString(row, 'item_name'),
              itemType: _readString(row, 'item_type'),
              segment: _readString(row, 'segment'),
              totalUnits: _readInt(row, 'total_units'),
              availableUnits: _readInt(row, 'available_units'),
              soldUnits: _readInt(row, 'sold_units'),
              totalPieces: _readInt(row, 'total_pieces'),
              availablePieces: _readInt(row, 'available_pieces'),
              soldPieces: _readInt(row, 'sold_pieces'),
              companyCount: _readInt(row, 'company_count'),
              companyNames: _readCsv(row, 'company_names'),
              purityGroupCount: _readInt(row, 'purity_group_count'),
              totalSets: _readInt(row, 'total_sets'),
              availableSets: _readInt(row, 'available_sets'),
              grossWeight: _readDouble(row, 'gross_weight'),
              availableWeight: availableWeight,
              soldWeight: soldWeight,
              totalWeight: availableWeight + soldWeight,
              actualFine: _readDouble(row, 'actual_fine'),
            );
          },
        )
        .where((item) => item.totalPieces > 0 || item.totalUnits > 0)
        .toList(growable: false);
  }
}
