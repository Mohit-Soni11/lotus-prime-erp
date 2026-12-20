import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/market_refill_report_repository.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_lot_sale_reconciliation_service.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/market_refill/market_refill_models.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_summary/stock_summary_models.dart';
part 'stock_summary_balances.dart';
part 'stock_summary_movements.dart';

const String _isLotUnitExpression = '''
LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
  AND TRIM(COALESCE(u.huid, '')) = ''
''';

const String _availableQuantityExpression = '''
CASE
  WHEN LOWER(u.status) = 'available' THEN
    CASE
      WHEN $_isLotUnitExpression THEN COALESCE(NULLIF(s.quantity, 0), 0)
      ELSE 1
    END
  ELSE 0
END
''';

const String _soldQuantityExpression = '''
CASE
  WHEN $_isLotUnitExpression THEN
    CASE
      WHEN LOWER(u.status) = 'sold' THEN COALESCE(NULLIF(pvi.quantity, 0), 1)
      WHEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0) > 0
        THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0)
      ELSE 0
    END
  WHEN LOWER(u.status) = 'sold' THEN 1
  ELSE 0
END
''';

const String _soldWeightExpression = '''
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

const String _soldWeightJoin = '''
LEFT JOIN (
  SELECT
    source.stock_item_id,
    COALESCE(bill_weight.sold_net_weight, movement_weight.sold_net_weight, 0.0) AS sold_net_weight
  FROM (
    SELECT stock_item_id
    FROM stock_movements
    WHERE movement_type IN ('SALE', 'SALE_RESTORE')
    UNION
    SELECT linked_stock_item_id AS stock_item_id
    FROM bill_items
    WHERE linked_stock_item_id IS NOT NULL
  ) source
  LEFT JOIN (
    SELECT
      bi.linked_stock_item_id AS stock_item_id,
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
          WHEN movement_type = 'SALE' THEN ABS(net_weight_delta)
          WHEN movement_type = 'SALE_RESTORE' THEN -ABS(net_weight_delta)
          ELSE 0
        END
      ) AS sold_net_weight
    FROM stock_movements
    WHERE movement_type IN ('SALE', 'SALE_RESTORE')
    GROUP BY stock_item_id
  ) movement_weight ON movement_weight.stock_item_id = source.stock_item_id
) sm ON sm.stock_item_id = s.id
''';

const String _metalLabelExpression = '''
CASE
  WHEN LOWER(u.metal_type) = 'gold' THEN 'Gold'
  WHEN LOWER(u.metal_type) = 'silver' THEN 'Silver'
  WHEN LOWER(u.metal_type) = 'diamond' THEN 'Diamond'
  WHEN LOWER(u.metal_type) = 'platinum' THEN 'Platinum'
  ELSE COALESCE(NULLIF(TRIM(u.metal_type), ''), 'Other')
END
''';

const String _gradeLabelExpression = '''
CASE
  WHEN LOWER(u.metal_type) = 'gold' THEN
    CASE
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 91.6) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 92.0) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 75.0) <= 0.6 THEN '18KT (75%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 99.9) <= 0.6 THEN '24KT (99.9%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 58.5) <= 0.6 THEN '14KT (58.5%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 37.5) <= 0.6 THEN '9KT (37.5%)'
      ELSE printf('%.2f%% Gold', COALESCE(u.purity_percent, 0.0))
    END
  WHEN LOWER(u.metal_type) = 'silver' THEN printf('%.0f%% Silver', COALESCE(u.purity_percent, 0.0))
  ELSE printf('%.2f%% Purity', COALESCE(u.purity_percent, 0.0))
END
''';

class StockSummaryController extends ChangeNotifier {
  factory StockSummaryController.standard() =>
      StockSummaryController(AppDatabase());

  final AppDatabase _db;

  StockSummaryController(this._db);

  bool _isLoading = false;
  String? _errorMessage;
  StockSummaryOverview _overview = StockSummaryOverview.empty();
  MarketRefillReport _marketPurchaseReport =
      MarketRefillReport.empty(_marketPurchaseRange());
  List<StockSummaryMetal> _metals = const [];
  List<StockSummaryGrade> _grades = const [];
  List<StockSummaryItem> _items = const [];
  List<StockSummaryMovement> _recentMovements = const [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  StockSummaryOverview get overview => _overview;
  MarketRefillReport get marketPurchaseReport => _marketPurchaseReport;
  List<StockSummaryMetal> get metals => _metals;
  List<StockSummaryGrade> get grades => _grades;
  List<StockSummaryItem> get items => _items;
  List<StockSummaryMovement> get recentMovements => _recentMovements;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureSummarySchema();
      await StockLotSaleReconciliationService(_db).reconcile();

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final current = await _loadCurrentSnapshot();
      final today = await _loadTodayMovement(startOfDay, endOfDay);
      final metalMovement =
          await _loadMetalPeriodMovement(startOfDay, endOfDay);
      final gradeMovement =
          await _loadGradePeriodMovement(startOfDay, endOfDay);
      final metals = await _loadMetalSummary(metalMovement);
      final grades = await _loadGradeSummary(gradeMovement);
      final items = await _loadItemSummary();
      final movements = await _loadRecentMovements();
      final marketPurchaseReport =
          await MarketRefillReportRepository(_db).loadActiveReport();

      final closingUnits = current.availableUnits;
      final closingWeight = current.availableWeight;
      final openingUnits = _positiveInt(
        closingUnits -
            today.inwardUnits -
            today.restoredUnits +
            today.outwardUnits,
      );
      final openingWeight = _positiveDouble(
        closingWeight -
            today.inwardWeight -
            today.restoredWeight +
            today.outwardWeight,
      );

      _overview = StockSummaryOverview(
        openingUnits: openingUnits,
        inwardUnits: today.inwardUnits,
        outwardUnits: today.outwardUnits,
        restoredUnits: today.restoredUnits,
        closingUnits: closingUnits,
        openingWeight: openingWeight,
        inwardWeight: today.inwardWeight,
        outwardWeight: today.outwardWeight,
        restoredWeight: today.restoredWeight,
        closingWeight: closingWeight,
        soldWeight: current.soldWeight,
        totalWeight: closingWeight + current.soldWeight,
        closingFine: current.availableFine,
        soldUnits: current.soldUnits,
      );
      _metals = metals;
      _grades = grades;
      _items = items;
      _recentMovements = movements;
      _marketPurchaseReport = marketPurchaseReport;
    } catch (error) {
      _overview = StockSummaryOverview.empty();
      _marketPurchaseReport = MarketRefillReport.empty(_marketPurchaseRange());
      _metals = const [];
      _grades = const [];
      _items = const [];
      _recentMovements = const [];
      _errorMessage = 'Stock summary could not be loaded.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static MarketRefillDateRange _marketPurchaseRange() {
    final now = DateTime.now();
    return MarketRefillDateRange(
      start: DateTime(2000),
      end: now.add(const Duration(days: 1)),
      label: 'Active Purchase List',
    );
  }
}

class _CurrentSnapshot {
  final int availableUnits;
  final int soldUnits;
  final double availableWeight;
  final double soldWeight;
  final double availableFine;

  const _CurrentSnapshot({
    required this.availableUnits,
    required this.soldUnits,
    required this.availableWeight,
    required this.soldWeight,
    required this.availableFine,
  });
}

class _TodayMovement {
  final int inwardUnits;
  final int outwardUnits;
  final int restoredUnits;
  final double inwardWeight;
  final double outwardWeight;
  final double restoredWeight;

  const _TodayMovement({
    required this.inwardUnits,
    required this.outwardUnits,
    required this.restoredUnits,
    required this.inwardWeight,
    required this.outwardWeight,
    required this.restoredWeight,
  });
}

class _PeriodMovement {
  final int inwardUnits;
  final int outwardUnits;
  final int restoredUnits;
  final double inwardWeight;
  final double outwardWeight;
  final double restoredWeight;

  const _PeriodMovement({
    required this.inwardUnits,
    required this.outwardUnits,
    required this.restoredUnits,
    required this.inwardWeight,
    required this.outwardWeight,
    required this.restoredWeight,
  });

  const _PeriodMovement.empty()
      : inwardUnits = 0,
        outwardUnits = 0,
        restoredUnits = 0,
        inwardWeight = 0,
        outwardWeight = 0,
        restoredWeight = 0;
}
