part of 'metal_valuation_repository.dart';

extension _MetalValuationBatchSummary on MetalValuationRepository {
  Future<List<BatchValuationRow>> _readBatchSummaries(
    MetalValuationFilter filter,
  ) async {
    final costBasis = soldCostBasisExpression();
    final availableQty = valuationAvailableDisplayQuantityExpression(
        unitAlias: 'u', stockAlias: 'si');
    final unitLabel =
        valuationQuantityUnitLabelExpression(unitAlias: 'u', stockAlias: 'si');
    final rows = await _db.customSelect(
      '''
          WITH purchase_lines AS (
            SELECT
              COALESCE(NULLIF(trim(pv.voucher_no), ''), 'Not recorded') AS batch_code,
              upper(trim(pvi.metal_type)) AS metal_type,
              COALESCE(NULLIF(MAX(pv.party_name), ''), 'Not recorded') AS supplier_name,
              MIN(pvi.created_at) AS created_at,
              COALESCE(SUM(CASE WHEN pvi.quantity > 0 THEN pvi.quantity ELSE 1 END), 0) AS total_units,
              CAST(COALESCE(SUM(pvi.gross_weight), 0.0) AS REAL) AS total_gross_weight,
              CAST(COALESCE(SUM(pvi.net_weight), 0.0) AS REAL) AS total_net_weight,
              CAST(COALESCE(SUM(pvi.fine_weight), 0.0) AS REAL) AS total_fine_weight,
              CAST(COALESCE(SUM(pvi.valuation_fine_weight), 0.0) AS REAL) AS valuation_fine_weight,
              CAST(COALESCE(SUM(pvi.net_weight * COALESCE(pvi.purity, 0.0)), 0.0) AS REAL) AS purity_weighted_total,
              CAST(COALESCE(SUM(pvi.net_weight * COALESCE(pvi.wastage_percent, 0.0)), 0.0) AS REAL) AS wastage_weighted_total,
              CAST(COALESCE(AVG(NULLIF(pvi.rate, 0.0)), 0.0) AS REAL) AS rate_per_gram,
              COUNT(DISTINCT CASE WHEN COALESCE(pvi.rate, 0.0) > 0.0 THEN printf('%.4f', pvi.rate) END) AS rate_variant_count,
              CAST(
                COALESCE(
                  SUM(
                    MAX(
                      pvi.line_amount - (pvi.valuation_fine_weight * pvi.rate),
                      0.0
                    )
                  ),
                  0.0
                ) AS REAL
              ) AS making_amount,
              COUNT(DISTINCT CASE
                WHEN MAX(COALESCE(pvi.line_amount, 0.0) - (COALESCE(pvi.valuation_fine_weight, 0.0) * COALESCE(pvi.rate, 0.0)), 0.0) > 0.0
                  THEN printf('%.2f', MAX(COALESCE(pvi.line_amount, 0.0) - (COALESCE(pvi.valuation_fine_weight, 0.0) * COALESCE(pvi.rate, 0.0)), 0.0))
              END) AS making_variant_count,
              CAST(COALESCE(SUM(pvi.line_amount), 0.0) AS REAL) AS total_cost
            FROM purchase_voucher_items pvi
            INNER JOIN purchase_vouchers pv ON pv.id = pvi.purchase_voucher_id
            WHERE 1 = 1 ${_metalWhereClause(filter, alias: 'pvi')} ${_batchWhere('pv.voucher_no')}
            GROUP BY COALESCE(NULLIF(trim(pv.voucher_no), ''), 'Not recorded'), upper(trim(pvi.metal_type))
          ),
          unit_sales AS (
            SELECT
              resolved_unit_id AS unit_id,
              SUM(COALESCE(NULLIF(i.quantity,0),1)) AS sold_units,
              CAST(COALESCE(SUM(i.net_weight), 0.0) AS REAL) AS sold_net_weight,
              CAST(COALESCE(SUM($valuationSoldFine), 0.0) AS REAL) AS sold_fine_weight,
              CAST(COALESCE(SUM($costBasis), 0.0) AS REAL) AS sold_cost,
              CAST(COALESCE(SUM(i.net_sale), 0.0) AS REAL) AS sale_value,
              CAST(COALESCE(SUM(i.net_sale - $costBasis), 0.0) AS REAL) AS profit
            FROM $valuationSaleLines i
            LEFT JOIN stock_item_units u ON u.id = i.resolved_unit_id
            LEFT JOIN stock_items si ON si.id = u.stock_item_id
            LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
            WHERE $costBasis > 0
              AND i.resolved_unit_id IS NOT NULL
            GROUP BY resolved_unit_id
          ),
          stock_balance AS (
            SELECT
              COALESCE(NULLIF(trim(u.batch_code), ''), 'Not recorded') AS batch_code,
              upper(trim(u.metal_type)) AS metal_type,
              COALESCE(NULLIF(MAX(u.supplier_name), ''), 'Not recorded') AS supplier_name,
              MIN(u.created_at) AS created_at,
              COUNT(u.id) AS stock_units,
              CASE WHEN COUNT(DISTINCT $unitLabel) = 1 THEN MIN($unitLabel) ELSE 'mixed' END AS quantity_unit_label,
              ${batchMeasureSql(unitLabel, "lower(u.status) = 'available'")} AS in_label,
              ${batchMeasureSql(unitLabel, "unit_sales.sold_units > 0")} AS out_label,
              CAST(SUM(CASE WHEN u.status = 'Available' THEN $availableQty ELSE 0 END) AS INTEGER) AS available_units,
              COALESCE(SUM(unit_sales.sold_units), 0) AS sold_units,
              CAST(COALESCE(SUM(u.gross_weight), 0.0) AS REAL) AS current_gross_weight,
              CAST(COALESCE(SUM(CASE WHEN u.status = 'Available' THEN u.net_weight ELSE 0 END), 0.0) AS REAL) AS available_net_weight,
              CAST(COALESCE(SUM(unit_sales.sold_net_weight), 0.0) AS REAL) AS sold_net_weight,
              CAST(COALESCE(SUM(CASE WHEN u.status = 'Available' THEN u.actual_fine_weight ELSE 0 END), 0.0) AS REAL) AS available_fine_weight,
              CAST(COALESCE(SUM(CASE WHEN u.status = 'Available' THEN u.valuation_fine_weight ELSE 0 END), 0.0) AS REAL) AS available_valuation_fine_weight,
              CAST(
                COALESCE(
                  SUM(
                    COALESCE(unit_sales.sold_net_weight, 0.0) * COALESCE(
                      NULLIF(pvi.valuation_fine_weight, 0.0) / NULLIF(pvi.net_weight, 0.0),
                      (COALESCE(u.purity_percent, 0.0) + COALESCE(u.wastage_percent, 0.0)) / 100.0,
                      0.0
                    )
                  ),
                  0.0
                ) AS REAL
              ) AS sold_valuation_fine_weight,
              CAST(COALESCE(SUM(u.net_weight * COALESCE(NULLIF(u.purity_percent, 0.0), CASE WHEN COALESCE(u.net_weight, 0.0) = 0.0 THEN 0.0 ELSE u.actual_fine_weight * 100.0 / u.net_weight END, 0.0)), 0.0) AS REAL) AS purity_weighted_total,
              CAST(COALESCE(SUM(u.net_weight * COALESCE(u.wastage_percent, 0.0)), 0.0) AS REAL) AS wastage_weighted_total,
              CAST(
                COALESCE(
                  SUM(
                    (
                      CASE WHEN u.status = 'Available' THEN u.net_weight ELSE 0 END
                      + COALESCE(unit_sales.sold_net_weight, 0.0)
                    ) * COALESCE(u.rate_per_gram, 0.0)
                  ),
                  0.0
                ) AS REAL
              ) AS rate_weighted_total,
              COUNT(DISTINCT CASE WHEN COALESCE(u.rate_per_gram, 0.0) > 0.0 THEN printf('%.4f', u.rate_per_gram) END) AS rate_variant_count,
              CAST(
                COALESCE(
                  SUM(
                    CASE
                      WHEN pvi.id IS NOT NULL
                        AND (
                          (
                            LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                            AND TRIM(COALESCE(u.huid, '')) = ''
                          )
                          OR LOWER(COALESCE(NULLIF(TRIM(si.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                        )
                        THEN MAX(
                          COALESCE(pvi.line_amount, 0.0) -
                          (
                            COALESCE(NULLIF(pvi.valuation_fine_weight, 0.0), pvi.fine_weight + pvi.wastage_fine_weight, 0.0) *
                            COALESCE(NULLIF(pvi.rate, 0.0), u.rate_per_gram, 0.0)
                          ),
                          0.0
                        )
                      ELSE COALESCE(u.making_amount, 0.0)
                    END
                  ),
                  0.0
                ) AS REAL
              ) AS making_amount,
              COUNT(DISTINCT CASE WHEN COALESCE(u.making_amount, 0.0) > 0.0 THEN printf('%.2f', u.making_amount) END) AS making_variant_count,
              CAST(COALESCE(SUM(unit_sales.sold_fine_weight), 0.0) AS REAL) AS sold_fine_weight,
              CAST(COALESCE(SUM(CASE WHEN u.status = 'Available' THEN u.unit_cost ELSE 0 END), 0.0) AS REAL) AS available_cost,
              CAST(COALESCE(SUM(unit_sales.sold_cost), 0.0) AS REAL) AS sold_cost,
              CAST(COALESCE(SUM(unit_sales.sale_value), 0.0) AS REAL) AS sale_value,
              CAST(COALESCE(SUM(unit_sales.profit), 0.0) AS REAL) AS profit
            FROM stock_item_units u
            LEFT JOIN unit_sales ON unit_sales.unit_id = u.id
            LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
            LEFT JOIN stock_items si ON si.id = u.stock_item_id
            WHERE 1 = 1 ${_metalWhereClause(filter, alias: 'u')} ${_batchWhere('u.batch_code')}
            GROUP BY COALESCE(NULLIF(trim(u.batch_code), ''), 'Not recorded'), upper(trim(u.metal_type))
          )
          SELECT
            purchase_lines.batch_code AS batch_code,
            purchase_lines.metal_type AS metal_type,
            COALESCE(NULLIF(stock_balance.supplier_name, 'Not recorded'), purchase_lines.supplier_name) AS supplier_name,
            COALESCE(stock_balance.created_at, purchase_lines.created_at) AS created_at,
            purchase_lines.total_units AS total_units,
            COALESCE(stock_balance.quantity_unit_label,'pcs') AS quantity_unit_label, stock_balance.in_label, stock_balance.out_label,
            COALESCE(stock_balance.available_units, 0) AS available_units,
            COALESCE(stock_balance.sold_units, 0) AS sold_units,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0 THEN COALESCE(stock_balance.current_gross_weight, 0.0)
              ELSE purchase_lines.total_gross_weight
            END AS total_gross_weight,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0
                THEN COALESCE(stock_balance.available_net_weight, 0.0) + COALESCE(stock_balance.sold_net_weight, 0.0)
              ELSE purchase_lines.total_net_weight
            END AS total_net_weight,
            COALESCE(stock_balance.available_net_weight, 0.0) AS available_net_weight,
            COALESCE(stock_balance.sold_net_weight, 0.0) AS sold_net_weight,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0
                THEN COALESCE(stock_balance.available_fine_weight, 0.0) + COALESCE(stock_balance.sold_fine_weight, 0.0)
              ELSE purchase_lines.total_fine_weight
            END AS total_fine_weight,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0
                THEN COALESCE(stock_balance.available_valuation_fine_weight, 0.0) + COALESCE(stock_balance.sold_valuation_fine_weight, 0.0)
              ELSE purchase_lines.valuation_fine_weight
            END AS valuation_fine_weight,
            COALESCE(stock_balance.available_valuation_fine_weight, 0.0) AS available_valuation_fine_weight,
            COALESCE(stock_balance.sold_valuation_fine_weight, 0.0) AS sold_valuation_fine_weight,
            CAST(
              CASE
                  WHEN COALESCE(stock_balance.stock_units, 0) > 0
                    AND COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) <> 0.0
                    THEN COALESCE(stock_balance.purity_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
                  WHEN COALESCE(purchase_lines.total_net_weight, 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(purchase_lines.purity_weighted_total / purchase_lines.total_net_weight, 0.0)
              END AS REAL
            ) AS purity_percent,
            CAST(
              CASE
                  WHEN COALESCE(stock_balance.stock_units, 0) > 0
                    AND COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) <> 0.0
                    THEN COALESCE(stock_balance.wastage_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
                  WHEN COALESCE(purchase_lines.total_net_weight, 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(purchase_lines.wastage_weighted_total / purchase_lines.total_net_weight, 0.0)
              END AS REAL
            ) AS wastage_percent,
            COALESCE(stock_balance.available_fine_weight, 0.0) AS available_fine_weight,
            COALESCE(stock_balance.sold_fine_weight, 0.0) AS sold_fine_weight,
            CAST(
              CASE
                WHEN COALESCE(stock_balance.stock_units, 0) > 0
                  AND COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) <> 0.0
                  THEN COALESCE(stock_balance.rate_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
                ELSE purchase_lines.rate_per_gram
              END AS REAL
            ) AS rate_per_gram,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0 THEN COALESCE(stock_balance.rate_variant_count, 0)
              ELSE COALESCE(purchase_lines.rate_variant_count, 0)
            END AS rate_variant_count,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0 THEN COALESCE(stock_balance.making_amount, 0.0)
              ELSE purchase_lines.making_amount
            END AS making_amount,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0 THEN COALESCE(stock_balance.making_variant_count, 0)
              ELSE COALESCE(purchase_lines.making_variant_count, 0)
            END AS making_variant_count,
            CASE
              WHEN COALESCE(stock_balance.stock_units, 0) > 0
                THEN COALESCE(stock_balance.available_cost, 0.0) + COALESCE(stock_balance.sold_cost, 0.0)
              ELSE purchase_lines.total_cost
            END AS total_cost,
            COALESCE(stock_balance.available_cost, 0.0) AS available_cost,
            COALESCE(stock_balance.sold_cost, 0.0) AS sold_cost,
            COALESCE(stock_balance.sale_value, 0.0) AS sale_value,
            COALESCE(stock_balance.profit, 0.0) AS profit
          FROM purchase_lines
          LEFT JOIN stock_balance
            ON stock_balance.batch_code = purchase_lines.batch_code
           AND stock_balance.metal_type = purchase_lines.metal_type
          UNION ALL
          SELECT
            stock_balance.batch_code AS batch_code,
            stock_balance.metal_type AS metal_type,
            stock_balance.supplier_name AS supplier_name,
            stock_balance.created_at AS created_at,
            stock_balance.available_units + stock_balance.sold_units AS total_units,
            stock_balance.quantity_unit_label AS quantity_unit_label, stock_balance.in_label, stock_balance.out_label,
            stock_balance.available_units AS available_units,
            stock_balance.sold_units AS sold_units,
            stock_balance.current_gross_weight AS total_gross_weight,
            stock_balance.available_net_weight + stock_balance.sold_net_weight AS total_net_weight,
            stock_balance.available_net_weight AS available_net_weight,
            stock_balance.sold_net_weight AS sold_net_weight,
            stock_balance.available_fine_weight + stock_balance.sold_fine_weight AS total_fine_weight,
            stock_balance.available_valuation_fine_weight + stock_balance.sold_valuation_fine_weight AS valuation_fine_weight,
            stock_balance.available_valuation_fine_weight AS available_valuation_fine_weight,
            stock_balance.sold_valuation_fine_weight AS sold_valuation_fine_weight,
            CAST(
              CASE
                WHEN COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(stock_balance.purity_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
              END AS REAL
            ) AS purity_percent,
            CAST(
              CASE
                WHEN COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(stock_balance.wastage_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
              END AS REAL
            ) AS wastage_percent,
            stock_balance.available_fine_weight AS available_fine_weight,
            stock_balance.sold_fine_weight AS sold_fine_weight,
            CAST(
              CASE
                WHEN COALESCE(stock_balance.available_net_weight + stock_balance.sold_net_weight, 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(stock_balance.rate_weighted_total / (stock_balance.available_net_weight + stock_balance.sold_net_weight), 0.0)
              END AS REAL
            ) AS rate_per_gram,
            stock_balance.rate_variant_count AS rate_variant_count,
            stock_balance.making_amount AS making_amount,
            stock_balance.making_variant_count AS making_variant_count,
            stock_balance.available_cost + stock_balance.sold_cost AS total_cost,
            stock_balance.available_cost AS available_cost,
            stock_balance.sold_cost AS sold_cost,
            stock_balance.sale_value AS sale_value,
            stock_balance.profit AS profit
          FROM stock_balance
          WHERE NOT EXISTS (
            SELECT 1
            FROM purchase_lines
            WHERE purchase_lines.batch_code = stock_balance.batch_code
              AND purchase_lines.metal_type = stock_balance.metal_type
          )
          ORDER BY 4 DESC, 1
          ''',
      variables: [
        ..._detailVariables(filter),
        ..._detailVariables(filter),
      ],
    ).get();

    return rows
        .map(
          (row) => BatchValuationRow(
            batchCode: _readString(row, 'batch_code'),
            metalType: _readString(row, 'metal_type'),
            supplierName: _readString(row, 'supplier_name'),
            createdAt: _readDateTime(row, 'created_at'),
            availableUnitLabel: row.readNullable<String>('in_label'),
            soldUnitLabel: row.readNullable<String>('out_label'),
            totalUnits: _readInt(row, 'total_units'),
            availableUnits: _readInt(row, 'available_units'),
            soldUnits: _readInt(row, 'sold_units'),
            availableQuantity: _readDouble(row, 'available_units'),
            soldQuantity: _readDouble(row, 'sold_units'),
            quantityUnitLabel: _readString(row, 'quantity_unit_label'),
            totalGrossWeight: _readDouble(row, 'total_gross_weight'),
            totalNetWeight: _readDouble(row, 'total_net_weight'),
            availableNetWeight: _readDouble(row, 'available_net_weight'),
            soldNetWeight: _readDouble(row, 'sold_net_weight'),
            totalFineWeight: _readDouble(row, 'total_fine_weight'),
            valuationFineWeight: _readDouble(row, 'valuation_fine_weight'),
            availableValuationFineWeight: _readDouble(
              row,
              'available_valuation_fine_weight',
            ),
            soldValuationFineWeight: _readDouble(
              row,
              'sold_valuation_fine_weight',
            ),
            purityPercentValue: _readDouble(row, 'purity_percent'),
            wastagePercent: _readDouble(row, 'wastage_percent'),
            availableFineWeight: _readDouble(row, 'available_fine_weight'),
            soldFineWeight: _readDouble(row, 'sold_fine_weight'),
            ratePerGram: _readDouble(row, 'rate_per_gram'),
            makingAmount: _readDouble(row, 'making_amount'),
            rateVariantCount: _readInt(row, 'rate_variant_count'),
            makingVariantCount: _readInt(row, 'making_variant_count'),
            totalCost: _readDouble(row, 'total_cost'),
            availableCost: _readDouble(row, 'available_cost'),
            soldCost: _readDouble(row, 'sold_cost'),
            saleValue: _readDouble(row, 'sale_value'),
            profit: _readDouble(row, 'profit'),
          ),
        )
        .toList();
  }
}
