import 'package:drift/drift.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/data/metal_valuation_cost_basis_sql.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/data/metal_valuation_quantity_sql.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';
part 'metal_valuation_breakdown.dart';
part 'metal_valuation_batch_summary.dart';
part 'metal_valuation_stock_rows.dart';

abstract class MetalValuationSnapshotReader {
  Future<MetalValuationSnapshot> fetchSnapshot({
    MetalValuationFilter filter = MetalValuationFilter.all,
  });
}

class MetalValuationRepository implements MetalValuationSnapshotReader {
  final AppDatabase _db;

  MetalValuationRepository({AppDatabase? database})
      : _db = database ?? AppDatabase();

  @override
  Future<MetalValuationSnapshot> fetchSnapshot({
    MetalValuationFilter filter = MetalValuationFilter.all,
  }) async {
    await _db.ensureStockInventorySchema();

    final availableSummary = await _readAvailableSummary(filter);
    final soldSummary = await _readSoldSummary(filter);

    final summary = MetalValuationSummary(
      availableUnits: _readInt(availableSummary, 'units'),
      soldUnits: _readInt(soldSummary, 'units'),
      availableCost: _readDouble(availableSummary, 'cost'),
      soldCost: _readDouble(soldSummary, 'cost'),
      saleValue: _readDouble(soldSummary, 'sales'),
      profit: _readDouble(soldSummary, 'profit'),
      availableNetWeight: _readDouble(availableSummary, 'net_weight'),
      availableActualFine: _readDouble(availableSummary, 'actual_fine'),
      availableValuationFine: _readDouble(
        availableSummary,
        'valuation_fine',
      ),
      availablePurityPercentValue: _readDouble(
        availableSummary,
        'purity_percent',
      ),
      availableWastagePercent: _readDouble(
        availableSummary,
        'wastage_percent',
      ),
      soldNetWeight: _readDouble(soldSummary, 'net_weight'),
      soldFineWeight: _readDouble(soldSummary, 'fine_weight'),
    );

    final breakdown = await _readBreakdown(filter);
    final batchSummaries = await _readBatchSummaries(filter);
    final availableRows = await _readAvailableRows(filter);
    final soldRows = await _readSoldRows(filter);

    return MetalValuationSnapshot(
      summary: summary,
      breakdown: breakdown,
      batchSummaries: batchSummaries,
      availableStock: availableRows,
      soldStock: soldRows,
    );
  }

  Future<QueryRow> _readAvailableSummary(MetalValuationFilter filter) {
    return _db.customSelect(
      '''
          SELECT
            COUNT(*) AS units,
            CAST(COALESCE(SUM(unit_cost), 0.0) AS REAL) AS cost,
            CAST(COALESCE(SUM(net_weight), 0.0) AS REAL) AS net_weight,
            CAST(COALESCE(SUM(actual_fine_weight), 0.0) AS REAL) AS actual_fine,
            CAST(COALESCE(SUM(valuation_fine_weight), 0.0) AS REAL) AS valuation_fine,
            CAST(
              CASE
                WHEN COALESCE(SUM(net_weight), 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(
                  SUM(
                    net_weight * COALESCE(
                      NULLIF(purity_percent, 0.0),
                      CASE
                        WHEN COALESCE(net_weight, 0.0) = 0.0 THEN 0.0
                        ELSE actual_fine_weight * 100.0 / net_weight
                      END,
                      0.0
                    )
                  ) / SUM(net_weight),
                  0.0
                )
              END AS REAL
            ) AS purity_percent,
            CAST(
              CASE
                WHEN COALESCE(SUM(net_weight), 0.0) = 0.0 THEN 0.0
                ELSE COALESCE(SUM(net_weight * COALESCE(wastage_percent, 0.0)) / SUM(net_weight), 0.0)
              END AS REAL
            ) AS wastage_percent
          FROM stock_item_units
          WHERE status = 'Available' ${_metalWhereClause(filter)}
          ''',
      variables: _metalVariables(filter),
    ).getSingle();
  }

  Future<QueryRow> _readSoldSummary(MetalValuationFilter filter) {
    final costBasis = soldCostBasisExpression();
    return _db.customSelect(
      '''
          SELECT
            COUNT(*) AS units,
            CAST(COALESCE(SUM($costBasis), 0.0) AS REAL) AS cost,
            CAST(COALESCE(SUM(i.item_total), 0.0) AS REAL) AS sales,
            CAST(COALESCE(SUM(i.item_total - $costBasis), 0.0) AS REAL) AS profit,
            CAST(COALESCE(SUM(i.net_weight), 0.0) AS REAL) AS net_weight,
            CAST(COALESCE(SUM(i.fine_weight), 0.0) AS REAL) AS fine_weight
          FROM bill_items i
          INNER JOIN bills b ON b.id = i.bill_id
          LEFT JOIN stock_item_units u ON u.id = i.linked_stock_unit_id
          LEFT JOIN stock_items si ON si.id = u.stock_item_id
          LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
          WHERE $costBasis > 0
            AND UPPER(COALESCE(b.status, 'ACTIVE')) <> 'VOID'
            ${_metalWhereClause(filter, alias: 'i')}
          ''',
      variables: _metalVariables(filter),
    ).getSingle();
  }
}
