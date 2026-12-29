import 'package:drift/drift.dart';
import 'metal_valuation_sale_sql.dart';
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

  // The dashboard does not render the item ledger. A drill-down requests
  // its batch in SQL, independent of the order and size of the history.
  final String? batchCode;
  final bool overviewOnly;

  MetalValuationRepository(
      {AppDatabase? database, this.batchCode, this.overviewOnly = false})
      : _db = database ?? AppDatabase();

  @override
  Future<MetalValuationSnapshot> fetchSnapshot({
    MetalValuationFilter filter = MetalValuationFilter.all,
  }) async {
    await _db.ensureStockInventorySchema();

    return _db.transaction(() async {
      if (batchCode != null) {
        return MetalValuationSnapshot(
          summary: MetalValuationSummary.empty,
          breakdown: const [],
          batchSummaries: await _readBatchSummaries(filter),
          availableStock: await _readAvailableRows(filter),
          soldStock: await _readSoldRows(filter),
        );
      }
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
      final batchSummaries = overviewOnly
          ? const <BatchValuationRow>[]
          : await _readBatchSummaries(filter);
      final availableRows = overviewOnly
          ? const <AvailableValuationRow>[]
          : await _readAvailableRows(filter);
      final soldRows = await _readSoldRows(filter);

      return MetalValuationSnapshot(
        summary: summary,
        breakdown: breakdown,
        batchSummaries: batchSummaries,
        availableStock: availableRows,
        soldStock: soldRows,
      );
    });
  }

  Future<QueryRow> _readAvailableSummary(MetalValuationFilter filter) {
    return _db.customSelect(
      '''
          SELECT
            COALESCE(SUM(${valuationAvailableDisplayQuantityExpression(unitAlias: 'u', stockAlias: 'si')}),0) AS units,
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
          FROM stock_item_units u LEFT JOIN (SELECT id,quantity,quantity_mode FROM stock_items) si ON si.id=u.stock_item_id
          WHERE u.status = 'Available' ${_metalWhereClause(filter, alias: 'u')}
          ''',
      variables: _metalVariables(filter),
    ).getSingle();
  }

  Future<QueryRow> _readSoldSummary(MetalValuationFilter filter) {
    final costBasis = soldCostBasisExpression();
    return _db.customSelect(
      '''
          SELECT
            COALESCE(SUM(COALESCE(NULLIF(i.quantity,0),1)),0) AS units,
            CAST(COALESCE(SUM($costBasis), 0.0) AS REAL) AS cost,
            CAST(COALESCE(SUM(i.net_sale), 0.0) AS REAL) AS sales,
            CAST(COALESCE(SUM(i.net_sale - $costBasis), 0.0) AS REAL) AS profit,
            CAST(COALESCE(SUM(i.net_weight), 0.0) AS REAL) AS net_weight,
            CAST(COALESCE(SUM($valuationSoldFine), 0.0) AS REAL) AS fine_weight
          FROM $valuationSaleLines i
          LEFT JOIN stock_item_units u ON u.id = i.resolved_unit_id
          LEFT JOIN stock_items si ON si.id = u.stock_item_id
          LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
          WHERE $costBasis > 0
            ${_metalWhereClause(filter, alias: 'i')}
          ''',
      variables: _metalVariables(filter),
    ).getSingle();
  }
}
