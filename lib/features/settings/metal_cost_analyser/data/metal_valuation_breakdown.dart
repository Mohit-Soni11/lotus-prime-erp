part of 'metal_valuation_repository.dart';

extension _MetalValuationBreakdown on MetalValuationRepository {
  String _metalLabel(String value) {
    final metal = MetalValuationFilter.fromMetalType(value);
    return metal.isAll ? value : metal.label;
  }

  Future<List<MetalValuationBreakdown>> _readBreakdown(
    MetalValuationFilter filter,
  ) async {
    final costBasis = soldCostBasisExpression();
    final availableUnitLabelExpression = valuationQuantityUnitLabelExpression(
      unitAlias: 'u',
      stockAlias: 'si',
    );
    final soldUnitLabelExpression = valuationQuantityUnitLabelExpression(
      unitAlias: 'u',
      stockAlias: 'si',
    );
    final availableDisplayQuantityExpression =
        valuationAvailableDisplayQuantityExpression(
      unitAlias: 'u',
      stockAlias: 'si',
    );
    final soldDisplayQuantityExpression =
        valuationSoldDisplayQuantityExpression(
      billAlias: 'i',
    );
    final rows = await _db.customSelect(
      '''
          WITH available AS (
            SELECT
              upper(trim(u.metal_type)) AS metal_type,
              CASE
                WHEN INSTR(GROUP_CONCAT(DISTINCT $availableUnitLabelExpression), ',') > 0 THEN 'mixed'
                ELSE COALESCE(NULLIF(GROUP_CONCAT(DISTINCT $availableUnitLabelExpression), ''), 'pcs')
              END AS quantity_unit_label,
              CAST(SUM($availableDisplayQuantityExpression) AS INTEGER) AS available_units,
              CAST(COALESCE(SUM($availableDisplayQuantityExpression), 0.0) AS REAL) AS available_quantity,
              CAST(COALESCE(SUM(u.unit_cost), 0.0) AS REAL) AS available_cost,
              CAST(COALESCE(SUM(u.net_weight), 0.0) AS REAL) AS available_net_weight,
              CAST(COALESCE(SUM(u.actual_fine_weight), 0.0) AS REAL) AS available_fine_weight,
              CAST(COALESCE(SUM(u.valuation_fine_weight), 0.0) AS REAL) AS available_valuation_fine_weight,
              CAST(
                CASE
                  WHEN COALESCE(SUM(u.net_weight), 0.0) = 0.0 THEN 0.0
                  ELSE COALESCE(
                    SUM(
                      u.net_weight * COALESCE(
                        NULLIF(u.purity_percent, 0.0),
                        CASE
                          WHEN COALESCE(u.net_weight, 0.0) = 0.0 THEN 0.0
                          ELSE u.actual_fine_weight * 100.0 / u.net_weight
                        END,
                        0.0
                      )
                    ) / SUM(u.net_weight),
                    0.0
                  )
                END AS REAL
              ) AS available_purity_percent,
              CAST(
                CASE
                  WHEN COALESCE(SUM(u.net_weight), 0.0) = 0.0 THEN 0.0
                  ELSE COALESCE(SUM(u.net_weight * COALESCE(u.wastage_percent, 0.0)) / SUM(u.net_weight), 0.0)
                END AS REAL
              ) AS available_wastage_percent
            FROM stock_item_units u
            LEFT JOIN stock_items si ON si.id = u.stock_item_id
            WHERE u.status = 'Available' ${_metalWhereClause(filter, alias: 'u')}
            GROUP BY upper(trim(u.metal_type))
          ),
          sold AS (
            SELECT
              upper(trim(i.metal_type)) AS metal_type,
              CASE
                WHEN INSTR(GROUP_CONCAT(DISTINCT $soldUnitLabelExpression), ',') > 0 THEN 'mixed'
                ELSE COALESCE(NULLIF(GROUP_CONCAT(DISTINCT $soldUnitLabelExpression), ''), 'pcs')
              END AS quantity_unit_label,
              SUM($soldDisplayQuantityExpression) AS sold_units,
              CAST(COALESCE(SUM($soldDisplayQuantityExpression), 0.0) AS REAL) AS sold_quantity,
              CAST(COALESCE(SUM($costBasis), 0.0) AS REAL) AS sold_cost,
              CAST(COALESCE(SUM(i.net_sale), 0.0) AS REAL) AS sale_value,
              CAST(COALESCE(SUM(i.net_sale - $costBasis), 0.0) AS REAL) AS profit,
              CAST(COALESCE(SUM(i.net_weight), 0.0) AS REAL) AS sold_net_weight,
              CAST(COALESCE(SUM($valuationSoldFine), 0.0) AS REAL) AS sold_fine_weight
            FROM $valuationSaleLines i
            LEFT JOIN stock_item_units u ON u.id = i.resolved_unit_id
            LEFT JOIN stock_items si ON si.id = u.stock_item_id
            LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
            WHERE $costBasis > 0
              ${_metalWhereClause(filter, alias: 'i')}
            GROUP BY upper(trim(i.metal_type))
          )
          SELECT
            COALESCE(available.metal_type, sold.metal_type) AS metal_type,
            COALESCE(available.quantity_unit_label, sold.quantity_unit_label, 'pcs') AS quantity_unit_label,
        COALESCE(sold.quantity_unit_label, available.quantity_unit_label, 'pcs') AS sold_unit_label,
            COALESCE(available.available_units, 0) AS available_units,
            COALESCE(sold.sold_units, 0) AS sold_units,
            CAST(COALESCE(available.available_quantity, 0.0) AS REAL) AS available_quantity,
            CAST(COALESCE(sold.sold_quantity, 0.0) AS REAL) AS sold_quantity,
            CAST(COALESCE(available.available_cost, 0.0) AS REAL) AS available_cost,
            CAST(COALESCE(sold.sold_cost, 0.0) AS REAL) AS sold_cost,
            CAST(COALESCE(sold.sale_value, 0.0) AS REAL) AS sale_value,
            CAST(COALESCE(sold.profit, 0.0) AS REAL) AS profit,
            CAST(COALESCE(available.available_net_weight, 0.0) AS REAL) AS available_net_weight,
            CAST(COALESCE(available.available_fine_weight, 0.0) AS REAL) AS available_fine_weight,
            CAST(COALESCE(available.available_valuation_fine_weight, 0.0) AS REAL) AS available_valuation_fine_weight,
            CAST(COALESCE(available.available_purity_percent, 0.0) AS REAL) AS available_purity_percent,
            CAST(COALESCE(available.available_wastage_percent, 0.0) AS REAL) AS available_wastage_percent,
            CAST(COALESCE(sold.sold_net_weight, 0.0) AS REAL) AS sold_net_weight,
            CAST(COALESCE(sold.sold_fine_weight, 0.0) AS REAL) AS sold_fine_weight
          FROM available
          LEFT JOIN sold ON sold.metal_type = available.metal_type
          UNION
          SELECT
            COALESCE(available.metal_type, sold.metal_type) AS metal_type,
            COALESCE(available.quantity_unit_label, sold.quantity_unit_label, 'pcs') AS quantity_unit_label,
        COALESCE(sold.quantity_unit_label, available.quantity_unit_label, 'pcs') AS sold_unit_label,
            COALESCE(available.available_units, 0) AS available_units,
            COALESCE(sold.sold_units, 0) AS sold_units,
            CAST(COALESCE(available.available_quantity, 0.0) AS REAL) AS available_quantity,
            CAST(COALESCE(sold.sold_quantity, 0.0) AS REAL) AS sold_quantity,
            CAST(COALESCE(available.available_cost, 0.0) AS REAL) AS available_cost,
            CAST(COALESCE(sold.sold_cost, 0.0) AS REAL) AS sold_cost,
            CAST(COALESCE(sold.sale_value, 0.0) AS REAL) AS sale_value,
            CAST(COALESCE(sold.profit, 0.0) AS REAL) AS profit,
            CAST(COALESCE(available.available_net_weight, 0.0) AS REAL) AS available_net_weight,
            CAST(COALESCE(available.available_fine_weight, 0.0) AS REAL) AS available_fine_weight,
            CAST(COALESCE(available.available_valuation_fine_weight, 0.0) AS REAL) AS available_valuation_fine_weight,
            CAST(COALESCE(available.available_purity_percent, 0.0) AS REAL) AS available_purity_percent,
            CAST(COALESCE(available.available_wastage_percent, 0.0) AS REAL) AS available_wastage_percent,
            CAST(COALESCE(sold.sold_net_weight, 0.0) AS REAL) AS sold_net_weight,
            CAST(COALESCE(sold.sold_fine_weight, 0.0) AS REAL) AS sold_fine_weight
          FROM sold
          LEFT JOIN available ON available.metal_type = sold.metal_type
          WHERE available.metal_type IS NULL
          ORDER BY metal_type
          ''',
      variables: [
        ..._metalVariables(filter),
        ..._metalVariables(filter),
      ],
    ).get();

    return rows
        .map(
          (row) => MetalValuationBreakdown(
            metalType: _metalLabel(_readString(row, 'metal_type')),
            availableUnits: _readInt(row, 'available_units'),
            soldUnits: _readInt(row, 'sold_units'),
            availableQuantity: _readDouble(row, 'available_quantity'),
            soldQuantity: _readDouble(row, 'sold_quantity'),
            quantityUnitLabel: _readString(row, 'quantity_unit_label'),
            soldUnitLabel: row.read<String>('sold_unit_label'),
            availableCost: _readDouble(row, 'available_cost'),
            soldCost: _readDouble(row, 'sold_cost'),
            saleValue: _readDouble(row, 'sale_value'),
            profit: _readDouble(row, 'profit'),
            availableNetWeight: _readDouble(row, 'available_net_weight'),
            availableFineWeight: _readDouble(row, 'available_fine_weight'),
            availableValuationFineWeight: _readDouble(
              row,
              'available_valuation_fine_weight',
            ),
            availablePurityPercentValue: _readDouble(
              row,
              'available_purity_percent',
            ),
            availableWastagePercent: _readDouble(
              row,
              'available_wastage_percent',
            ),
            soldNetWeight: _readDouble(row, 'sold_net_weight'),
            soldFineWeight: _readDouble(row, 'sold_fine_weight'),
          ),
        )
        .toList();
  }
}
