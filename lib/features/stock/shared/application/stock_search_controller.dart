import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_lot_sale_reconciliation_service.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_search/stock_search_models.dart';
part 'stock_search_stock_query.dart';

const String _isLotUnitExpression = '''
LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
  AND TRIM(COALESCE(u.huid, '')) = ''
''';

const String _totalQuantityExpression = '''
CASE
  WHEN $_isLotUnitExpression THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1)
  ELSE 1
END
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

class StockSearchController extends ChangeNotifier {
  factory StockSearchController.standard() =>
      StockSearchController(AppDatabase());

  final AppDatabase _db;

  StockSearchController(this._db);

  bool _isLoading = false;
  String _searchText = '';
  String _statusFilter = 'All';
  String _metalFilter = 'All';
  String _trackingFilter = 'All';
  String _sortMode = 'Relevance';
  String? _errorMessage;
  StockSearchSummary _summary = StockSearchSummary.empty();
  List<StockSearchResult> _results = const [];

  bool get isLoading => _isLoading;
  String get searchText => _searchText;
  String get statusFilter => _statusFilter;
  String get metalFilter => _metalFilter;
  String get trackingFilter => _trackingFilter;
  String get sortMode => _sortMode;
  String? get errorMessage => _errorMessage;
  StockSearchSummary get summary => _summary;
  List<StockSearchResult> get results => _results;
  bool get hasActiveFilters =>
      _searchText.trim().isNotEmpty ||
      _statusFilter != 'All' ||
      _metalFilter != 'All' ||
      _trackingFilter != 'All' ||
      _sortMode != 'Relevance';

  static const List<String> statusFilters = [
    'All',
    'Available',
    'Sold',
    'Reserved',
    'On Hold',
    'Damaged',
    'Archived',
  ];

  static const List<String> metalFilters = [
    'All',
    'Gold',
    'Silver',
    'Diamond',
    'Platinum',
  ];

  static const List<String> trackingFilters = [
    'All',
    'HUID Linked',
    'Weight Tracked',
  ];

  static const List<String> sortModes = [
    'Relevance',
    'Newest',
    'Weight High',
    'Fine High',
    'Value High',
  ];

  static String statusFilterLabel(String value) {
    switch (value) {
      case 'Available':
        return 'Available Stock';
      case 'Sold':
        return 'Sold Stock';
      case 'Reserved':
        return 'Reserved';
      case 'On Hold':
        return 'On Hold';
      case 'Damaged':
        return 'Damaged';
      case 'Archived':
        return 'Archived';
      default:
        return 'All Status';
    }
  }

  static String metalFilterLabel(String value) {
    return value == 'All' ? 'All Metals' : value;
  }

  static String trackingFilterLabel(String value) {
    return value == 'All' ? 'All Tracking' : value;
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureSearchSchema();
      await StockLotSaleReconciliationService(_db).reconcile();

      final where = _buildWhere();
      final summaryRow = await _db.customSelect(
        '''
        SELECT
          COALESCE(SUM($_totalQuantityExpression), 0) AS total_units,
          COALESCE(SUM($_availableQuantityExpression), 0) AS available_units,
          COALESCE(SUM($_soldQuantityExpression), 0) AS sold_units,
          COALESCE(SUM(u.gross_weight), 0.0) AS gross_weight,
          (
            COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) +
            COALESCE(SUM($_soldWeightExpression), 0.0)
          ) AS net_weight,
          COALESCE(SUM(CASE WHEN LOWER(u.status) = 'available' THEN u.net_weight ELSE 0 END), 0.0) AS available_weight,
          COALESCE(SUM($_soldWeightExpression), 0.0) AS sold_weight,
          COALESCE(SUM(u.unit_cost), 0.0) AS stock_value
        FROM stock_item_units u
        LEFT JOIN stock_items s ON s.id = u.stock_item_id
        LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
        LEFT JOIN purchase_vouchers pv ON pv.id = u.purchase_voucher_id
        ${_latestSaleJoin()}
        $_soldWeightJoin
        ${where.sql}
        ''',
        variables: where.variables,
      ).getSingle();

      final rows = await _db.customSelect(
        '''
        SELECT
          u.id,
          u.stock_item_id,
          u.purchase_voucher_id,
          u.batch_code,
          u.unit_code,
          u.piece_no,
          u.metal_type,
          u.item_type,
          u.segment,
          u.item_name,
          u.huid,
          u.gross_weight,
          u.less_weight,
          u.net_weight,
          u.purity_percent,
          u.actual_fine_weight,
          u.valuation_fine_weight,
          u.rate_per_gram,
          u.making_amount,
          u.unit_cost,
          u.supplier_id,
          u.supplier_name,
          u.status,
          u.created_at,
          u.sold_at,
          pv.voucher_no,
          pv.supplier_invoice_no,
          pv.tax_type,
          s.sku AS stock_sku,
          s.company_name,
          sale.bill_no AS sold_bill_no,
          sale.customer_name AS sold_customer_name,
          sale.bill_date AS sold_bill_date,
          sale.final_amount AS sold_bill_amount,
          sale.stock_profit_amount AS sold_profit_amount
        FROM stock_item_units u
        LEFT JOIN stock_items s ON s.id = u.stock_item_id
        LEFT JOIN purchase_vouchers pv ON pv.id = u.purchase_voucher_id
        ${_latestSaleJoin()}
        ${where.sql}
        ORDER BY
          ${_searchPriorityOrder()}
          ${_sortOrder()}
        LIMIT 250
        ''',
        variables: where.variables,
      ).get();

      _summary = StockSearchSummary(
        totalUnits: _readInt(summaryRow, 'total_units'),
        availableUnits: _readInt(summaryRow, 'available_units'),
        soldUnits: _readInt(summaryRow, 'sold_units'),
        grossWeight: _readDouble(summaryRow, 'gross_weight'),
        netWeight: _readDouble(summaryRow, 'net_weight'),
        availableWeight: _readDouble(summaryRow, 'available_weight'),
        soldWeight: _readDouble(summaryRow, 'sold_weight'),
        stockValue: _readDouble(summaryRow, 'stock_value'),
      );
      _results = rows.map(_mapResult).toList(growable: false);
    } catch (error) {
      _summary = StockSearchSummary.empty();
      _results = const [];
      _errorMessage = 'Stock search could not be loaded. $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchText(String value) {
    _searchText = value;
    load();
  }

  void setStatusFilter(String value) {
    _statusFilter = value;
    load();
  }

  void setMetalFilter(String value) {
    _metalFilter = value;
    load();
  }

  void setTrackingFilter(String value) {
    _trackingFilter = value;
    load();
  }

  void setSortMode(String value) {
    _sortMode = value;
    load();
  }

  void clearFilters() {
    _searchText = '';
    _statusFilter = 'All';
    _metalFilter = 'All';
    _trackingFilter = 'All';
    _sortMode = 'Relevance';
    load();
  }
}

class _SearchWhere {
  final String sql;
  final List<drift.Variable> variables;

  const _SearchWhere(this.sql, this.variables);
}
