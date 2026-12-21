part of 'inventory_grade_repository.dart';

const String _inventoryLotUnitExpression = '''
lower(COALESCE(u.unit_code, '')) LIKE '%lot%'
  AND TRIM(COALESCE(u.huid, '')) = ''
''';

const String _inventorySummaryRawQuantityExpression = '''
CASE
  WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1)
  ELSE 1
END
''';

const String _inventorySummaryAvailableRawQuantityExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(s.quantity, 0), 0)
      ELSE 1
    END
  ELSE 0
END
''';

const String _inventorySummarySoldRawQuantityExpression = '''
CASE
  WHEN $_inventoryLotUnitExpression THEN
    CASE
      WHEN lower(u.status) = 'transferred' THEN COALESCE(sm.sold_quantity,0)
      WHEN lower(u.status) = 'sold' THEN COALESCE(NULLIF(pvi.quantity, 0), 1)
      WHEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0) > 0
        THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0)
      ELSE 0
    END
  WHEN lower(u.status) = 'sold' THEN 1
  ELSE 0
END
''';

const String _inventorySummaryUnitLabelExpression = '''
CASE
  WHEN lower(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack') THEN 'packet'
  WHEN lower(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) = 'pair' THEN 'pair'
  WHEN lower(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) = 'set' THEN 'set'
  WHEN lower(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('lot', 'bulk') THEN 'lot'
  ELSE 'pcs'
END
''';

const String _inventorySummaryTotalDisplayQuantityExpression = '''
CASE
  WHEN $_inventorySummaryUnitLabelExpression = 'packet' THEN
    CASE
      WHEN COALESCE(NULLIF(s.packet_count, 0), 0) > 0 THEN COALESCE(NULLIF(s.packet_count, 0), 0)
      ELSE ($_inventorySummaryRawQuantityExpression * 1.0) / CASE WHEN COALESCE(NULLIF(s.pieces_per_packet, 0), 1) <= 0 THEN 1 ELSE COALESCE(NULLIF(s.pieces_per_packet, 0), 1) END
    END
  WHEN $_inventorySummaryUnitLabelExpression = 'pair' THEN $_inventorySummaryRawQuantityExpression * 1.0
  ELSE $_inventorySummaryRawQuantityExpression * 1.0
END
''';

const String _inventorySummaryAvailableDisplayQuantityExpression = '''
CASE
  WHEN lower(u.status) <> 'available' THEN 0
  WHEN $_inventorySummaryUnitLabelExpression = 'packet' THEN
    CASE
      WHEN COALESCE(NULLIF(s.packet_count, 0), 0) > 0 THEN MAX(COALESCE(NULLIF(s.packet_count, 0), 0) - COALESCE(sm.sold_quantity, 0), 0)
      ELSE ($_inventorySummaryAvailableRawQuantityExpression * 1.0) / CASE WHEN COALESCE(NULLIF(s.pieces_per_packet, 0), 1) <= 0 THEN 1 ELSE COALESCE(NULLIF(s.pieces_per_packet, 0), 1) END
    END
  WHEN $_inventorySummaryUnitLabelExpression = 'pair' THEN $_inventorySummaryAvailableRawQuantityExpression * 1.0
  ELSE $_inventorySummaryAvailableRawQuantityExpression * 1.0
END
''';

const String _inventorySummarySoldDisplayQuantityExpression = '''
CASE
  WHEN $_inventorySummaryUnitLabelExpression = 'packet' THEN
    CASE
      WHEN COALESCE(NULLIF(s.packet_count, 0), 0) > 0 THEN MIN(COALESCE(sm.sold_quantity, 0), COALESCE(NULLIF(s.packet_count, 0), 0))
      ELSE ($_inventorySummarySoldRawQuantityExpression * 1.0) / CASE WHEN COALESCE(NULLIF(s.pieces_per_packet, 0), 1) <= 0 THEN 1 ELSE COALESCE(NULLIF(s.pieces_per_packet, 0), 1) END
    END
  WHEN $_inventorySummaryUnitLabelExpression = 'pair' THEN $_inventorySummarySoldRawQuantityExpression * 1.0
  ELSE $_inventorySummarySoldRawQuantityExpression * 1.0
END
''';

const String _inventoryAvailableGrossWeightExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN
        COALESCE(s.gross_weight, u.gross_weight, 0.0)
      ELSE COALESCE(u.gross_weight, 0.0)
    END
  ELSE 0.0
END
''';

const String _inventoryAvailableNetWeightExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN
        COALESCE(s.net_weight, u.net_weight, 0.0)
      ELSE COALESCE(u.net_weight, 0.0)
    END
  ELSE 0.0
END
''';

const String _inventoryAvailableActualFineExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN
        COALESCE(u.actual_fine_weight, 0.0)
      ELSE COALESCE(u.actual_fine_weight, 0.0)
    END
  ELSE 0.0
END
''';

const String _inventoryAvailableValuationFineExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN
        COALESCE(u.valuation_fine_weight, 0.0)
      ELSE COALESCE(u.valuation_fine_weight, 0.0)
    END
  ELSE 0.0
END
''';

const String _inventoryAvailableStockValueExpression = '''
CASE
  WHEN lower(u.status) = 'available' THEN
    CASE
      WHEN $_inventoryLotUnitExpression THEN
        COALESCE(u.unit_cost, 0.0)
      ELSE COALESCE(u.unit_cost, 0.0)
    END
  ELSE 0.0
END
''';

const String _inventorySoldWeightExpression = '''
CASE
  WHEN u.id = (
    SELECT MIN(first_unit.id)
    FROM stock_item_units first_unit
    WHERE first_unit.stock_item_id = s.id
  ) THEN
    CASE
      WHEN COALESCE(sm.sold_net_weight, 0) > 0
        THEN COALESCE(sm.sold_net_weight, 0)
      ELSE 0
    END
  ELSE 0
END
''';

const String _inventorySoldWeightJoin = '''
LEFT JOIN (
  SELECT
    source.stock_item_id,
    COALESCE(movement_weight.sold_net_weight, bill_weight.sold_net_weight, 0.0) AS sold_net_weight,
    COALESCE(reconcile_weight.reconciled_net_weight, 0.0) AS reconciled_net_weight,
    CASE
      WHEN movement_weight.stock_item_id IS NOT NULL
        THEN COALESCE(movement_weight.sold_quantity, 0)
      ELSE COALESCE(bill_weight.sold_quantity, 0)
    END AS sold_quantity
  FROM (
    SELECT stock_item_id
    FROM stock_movements
    WHERE movement_type IN ('SALE', 'SALE_RESTORE')
    UNION
    SELECT stock_item_id
    FROM stock_movements
    WHERE movement_type = 'WEIGHT_RECONCILIATION'
    UNION
    SELECT linked_stock_item_id AS stock_item_id
    FROM bill_items
    WHERE linked_stock_item_id IS NOT NULL
  ) source
  LEFT JOIN (
    SELECT
      bi.linked_stock_item_id AS stock_item_id,
      SUM(COALESCE(bi.quantity, 0)) AS sold_quantity,
      SUM(COALESCE(bi.net_weight, 0.0)) AS sold_net_weight
    FROM bill_items bi
    INNER JOIN bills b ON b.id = bi.bill_id
    WHERE bi.linked_stock_item_id IS NOT NULL
      AND UPPER(COALESCE(b.status, 'ACTIVE')) <> 'VOID'
    GROUP BY bi.linked_stock_item_id
  ) bill_weight ON bill_weight.stock_item_id = source.stock_item_id
  LEFT JOIN (
    SELECT
      stock_item_id,
      SUM(
        CASE
          WHEN movement_type = 'SALE' THEN ABS(quantity_delta)
          WHEN movement_type = 'SALE_RESTORE' THEN -ABS(quantity_delta)
          ELSE 0
        END
      ) AS sold_quantity,
      SUM(
        CASE
          WHEN movement_type = 'SALE' THEN ABS(net_weight_delta)
          WHEN movement_type = 'SALE_RESTORE' THEN -ABS(net_weight_delta)
          ELSE 0
        END
      ) AS sold_net_weight
    FROM stock_movements
    WHERE movement_type IN ('SALE', 'SALE_RESTORE')
    GROUP BY stock_item_id
  ) movement_weight ON movement_weight.stock_item_id = source.stock_item_id
  LEFT JOIN (
    SELECT
      stock_item_id,
      SUM(COALESCE(net_weight_delta, 0.0)) AS reconciled_net_weight
    FROM stock_movements
    WHERE movement_type = 'WEIGHT_RECONCILIATION'
      AND source_type = 'STOCK_RECONCILIATION'
    GROUP BY stock_item_id
  ) reconcile_weight ON reconcile_weight.stock_item_id = source.stock_item_id
) sm ON sm.stock_item_id = s.id
''';

String _inventoryPrimaryGroupExpression(StockCategory metal) {
  if (metal == StockCategory.gold) {
    return '''
      CASE
        WHEN u.purity_percent > 0 THEN
          CASE CAST(ROUND(u.purity_percent * 24.0 / 100.0) AS INTEGER)
            WHEN 24 THEN '24KT (99.9%)'
            WHEN 22 THEN '22KT (91.6%)'
            WHEN 18 THEN '18KT (75%)'
            WHEN 14 THEN '14KT (58.5%)'
            WHEN 9 THEN '9KT (37.5%)'
            ELSE CAST(CAST(ROUND(u.purity_percent * 24.0 / 100.0) AS INTEGER) AS TEXT) || 'KT (' || printf('%.1f', u.purity_percent) || '%)'
          END
        ELSE COALESCE(NULLIF(TRIM(s.purity), ''), 'Custom Grade')
      END
    ''';
  }

  if (metal == StockCategory.silver) {
    return '''
      CASE
        WHEN NULLIF(TRIM(COALESCE(u.item_type, s.sub_category, '')), '') IS NOT NULL THEN
          'item|GROUP|' || lower(TRIM(COALESCE(u.item_type, s.sub_category, ''))) || '|UNIT|' || ($_inventorySummaryUnitLabelExpression)
        WHEN NULLIF(TRIM(COALESCE(u.item_name, s.item_name, '')), '') IS NOT NULL THEN
          'item|GROUP|' || lower(TRIM(COALESCE(u.item_name, s.item_name, ''))) || '|UNIT|' || ($_inventorySummaryUnitLabelExpression)
        ELSE 'item|GROUP|Silver Item|UNIT|' || ($_inventorySummaryUnitLabelExpression)
      END
    ''';
  }

  return '''
    COALESCE(
      NULLIF(TRIM(s.purity), ''),
      CASE
        WHEN u.purity_percent > 0 THEN printf('%.2f%%', u.purity_percent)
        ELSE 'Custom Grade'
      END
    )
  ''';
}

String _inventoryFallbackGroupLabel(StockCategory metal) {
  if (metal == StockCategory.gold) return 'Custom Gold Grade';
  if (metal == StockCategory.silver) return 'Silver Item';
  return 'Custom Grade';
}
