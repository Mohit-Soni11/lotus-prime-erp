import 'package:drift/drift.dart' as drift;

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/market_refill/market_refill_models.dart';
part 'market_refill_report_stock_queries.dart';
part 'market_refill_report_checkout_history.dart';

const String _refillMetalExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'gold' THEN 'Gold'
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'silver' THEN 'Silver'
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'diamond' THEN 'Diamond'
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'platinum' THEN 'Platinum'
  ELSE COALESCE(NULLIF(TRIM(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')), ''), 'Other')
END
''';

const String _refillUnitMetalExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'gold' THEN 'Gold'
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'silver' THEN 'Silver'
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'diamond' THEN 'Diamond'
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'platinum' THEN 'Platinum'
  ELSE COALESCE(NULLIF(TRIM(COALESCE(u.metal_type, s.metal_type, '')), ''), 'Other')
END
''';

const String _refillGradeExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'gold' THEN
    CASE
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 91.6) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 92.0) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 75.0) <= 0.6 THEN '18KT (75%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 99.9) <= 0.6 THEN '24KT (99.9%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 58.5) <= 0.6 THEN '14KT (58.5%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 37.5) <= 0.6 THEN '9KT (37.5%)'
      ELSE printf('%.2f%% Gold', COALESCE(u.purity_percent, 0.0))
    END
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'silver'
    THEN printf('%.0f%% Silver', COALESCE(u.purity_percent, 0.0))
  ELSE printf('%.2f%% Purity', COALESCE(u.purity_percent, 0.0))
END
''';

const String _refillUnitGradeExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'gold' THEN
    CASE
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 91.6) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 92.0) <= 0.6 THEN '22KT (91.6%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 75.0) <= 0.6 THEN '18KT (75%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 99.9) <= 0.6 THEN '24KT (99.9%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 58.5) <= 0.6 THEN '14KT (58.5%)'
      WHEN ABS(COALESCE(u.purity_percent, 0.0) - 37.5) <= 0.6 THEN '9KT (37.5%)'
      ELSE printf('%.2f%% Gold', COALESCE(u.purity_percent, 0.0))
    END
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'silver'
    THEN printf('%.0f%% Silver', COALESCE(u.purity_percent, 0.0))
  ELSE printf('%.2f%% Purity', COALESCE(u.purity_percent, 0.0))
END
''';

const String _refillCompanyExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, m.metal_type_snapshot, s.metal_type, '')) = 'silver'
    THEN COALESCE(NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), ''), 'Company Not Tagged')
  ELSE ''
END
''';

const String _refillUnitCompanyExpression = '''
CASE
  WHEN LOWER(COALESCE(u.metal_type, s.metal_type, '')) = 'silver'
    THEN COALESCE(NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), ''), 'Company Not Tagged')
  ELSE ''
END
''';

const String _refillLotUnitExpression = '''
LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
  AND TRIM(COALESCE(u.huid, '')) = ''
''';

const String _refillAvailableQuantityExpression = '''
CASE
  WHEN LOWER(u.status) = 'available' THEN
    CASE
      WHEN $_refillLotUnitExpression THEN COALESCE(NULLIF(s.quantity, 0), 0)
      WHEN lower(COALESCE(s.quantity_mode, '')) = 'pair'
        THEN 1.0 / COALESCE(NULLIF(s.pieces_per_packet, 0), 2)
      ELSE 1
    END
  ELSE 0
END
''';

class MarketRefillReportRepository {
  factory MarketRefillReportRepository.standard() =>
      MarketRefillReportRepository(AppDatabase());

  static const Duration _checkoutHistoryRetention = Duration(days: 2);

  final AppDatabase _db;

  MarketRefillReportRepository(this._db);

  Future<MarketRefillReport> loadActiveReport() async {
    await _ensureSchema();
    final lastClearedAt = await _loadLastClearedAt();
    final now = DateTime.now();
    final range = MarketRefillDateRange(
      start: lastClearedAt ?? DateTime(2000),
      end: now.add(const Duration(days: 1)),
      label: 'Active Purchase List',
    );
    final report = await loadReport(range);
    final recentCheckouts = await loadRecentCheckouts();
    return MarketRefillReport(
      range: report.range,
      summary: report.summary,
      metals: report.metals,
      rows: report.rows,
      recentCheckouts: recentCheckouts,
      progressScope: lastClearedAt?.millisecondsSinceEpoch ?? 0,
      lastClearedAt: lastClearedAt,
    );
  }

  Future<MarketRefillReport> loadReport(MarketRefillDateRange range) async {
    await _ensureSchema();
    final soldRows = await _loadSoldRows(range);
    if (soldRows.isEmpty) return MarketRefillReport.empty(range);

    final availableRows = await _loadAvailableRows();
    final availableByKey = {
      for (final row in availableRows) _rowKey(row): row,
    };

    final progressScope =
        range.start.year <= 2000 ? 0 : range.start.millisecondsSinceEpoch;
    final progressByKey = await _loadLineProgress(progressScope);

    final rows = soldRows.map((sold) {
      final available = availableByKey[_rowKey(sold)];
      final soldQuantity = _positiveInt(_readInt(sold, 'sold_quantity'));
      final availableQuantity =
          _positiveInt(_readIntOrZero(available, 'available_quantity'));
      final soldWeight = _positiveDouble(_readDouble(sold, 'sold_weight'));
      final availableWeight =
          _positiveDouble(_readDoubleOrZero(available, 'available_weight'));
      final metal = _readString(sold, 'metal');
      final gradeLabel = _readString(sold, 'grade_label');
      final companyName = _readString(sold, 'company_name');
      final itemType = _titleCase(_readString(sold, 'item_type'));
      final unitLabel = _unitLabel(
        _readString(sold, 'quantity_mode'),
        _readString(sold, 'item_type'),
      );
      final rowKey = _itemRowKey(
        metal: metal,
        gradeLabel: gradeLabel,
        companyName: companyName,
        itemType: itemType,
        unitLabel: unitLabel,
      );
      final progress = progressByKey[rowKey];

      return MarketRefillItemRow(
        rowKey: rowKey,
        metal: metal,
        gradeLabel: gradeLabel,
        companyName: companyName,
        itemType: itemType,
        unitLabel: unitLabel,
        soldQuantity: soldQuantity,
        availableQuantity: availableQuantity,
        refillQuantity: soldQuantity,
        soldNetWeight: soldWeight,
        availableNetWeight: availableWeight,
        billCount: _readInt(sold, 'bill_count'),
        latestInvoice: _readString(sold, 'latest_invoice'),
        lastSoldAt: _readDate(sold, 'last_sold_at'),
        companyNames: _readCsv(sold, 'company_names'),
        itemNames: _readCsv(sold, 'item_names'),
        boughtQuantity: progress?.boughtQuantity ?? soldQuantity,
        purchaseDone: progress?.purchaseDone ?? false,
      );
    }).toList(growable: false)
      ..sort((a, b) {
        final metalCompare = a.metal.compareTo(b.metal);
        if (metalCompare != 0) return metalCompare;
        final groupCompare = _sortGroup(a).compareTo(_sortGroup(b));
        if (groupCompare != 0) return groupCompare;
        final refillCompare = b.refillQuantity.compareTo(a.refillQuantity);
        if (refillCompare != 0) return refillCompare;
        return a.title.compareTo(b.title);
      });

    return MarketRefillReport(
      range: range,
      summary: _buildSummary(rows),
      metals: _buildMetalSummary(rows),
      rows: rows,
      progressScope: progressScope,
    );
  }

  Future<List<MarketRefillCheckoutRecord>> loadRecentCheckouts({
    int limit = 5,
  }) async {
    await _ensureSchema();
    final rows = await _db.customSelect(
      '''
      SELECT
        id,
        checkout_no,
        checked_out_at,
        sold_quantity,
        item_groups,
        metal_groups,
        sold_net_weight
      FROM market_refill_checkout_history
      ORDER BY checked_out_at DESC, id DESC
      LIMIT ?
      ''',
      variables: [drift.Variable<int>(limit)],
    ).get();
    return rows.map(_mapCheckoutRecord).toList(growable: false);
  }

  String buildCsv(MarketRefillReport report) {
    final lines = <List<String>>[
      [
        'Metal',
        'Grade',
        'Company',
        'Item Type',
        'Unit',
        'Sold Qty',
        'Available Qty',
        'Refill Qty',
        'Bought Qty',
        'Done',
        'Sold Net Weight',
        'Available Net Weight',
        'Companies',
        'Item Names',
        'Bill Count',
        'Latest Invoice',
        'Last Sold At',
        'Status',
      ],
      for (final row in report.rows)
        [
          row.metal,
          row.gradeLabel,
          row.companyLabel,
          row.title,
          row.unitLabel,
          row.soldQuantity.toString(),
          row.availableQuantity.toString(),
          row.refillQuantity.toString(),
          row.boughtQuantity.toString(),
          row.purchaseDone ? 'Yes' : 'No',
          row.soldNetWeight.toStringAsFixed(3),
          row.availableNetWeight.toStringAsFixed(3),
          row.companyNames.join(' | '),
          row.itemNames.join(' | '),
          row.billCount.toString(),
          row.latestInvoice,
          row.lastSoldAt?.toIso8601String() ?? '',
          row.statusLabel,
        ],
    ];
    return lines.map((line) => line.map(_csvCell).join(',')).join('\n');
  }

  Future<void> saveLineProgress({
    required int progressScope,
    required String rowKey,
    required int boughtQuantity,
    required bool purchaseDone,
  }) async {
    await _ensureSchema();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      '''
      INSERT INTO market_refill_line_progress (
        progress_scope,
        row_key,
        bought_quantity,
        is_checked,
        updated_at
      ) VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(progress_scope, row_key) DO UPDATE SET
        bought_quantity = excluded.bought_quantity,
        is_checked = excluded.is_checked,
        updated_at = excluded.updated_at
      ''',
      [
        progressScope,
        rowKey,
        boughtQuantity < 0 ? 0 : boughtQuantity,
        purchaseDone ? 1 : 0,
        now,
      ],
    );
  }

  Future<void> checkoutAndClear({MarketRefillReport? report}) async {
    await _ensureSchema();
    final snapshot = report ?? await loadActiveReport();
    final nowDate = DateTime.now();
    final now = nowDate.millisecondsSinceEpoch;
    await _db.transaction(() async {
      if (snapshot.rows.isNotEmpty) {
        final checkoutNo = await _nextCheckoutNo(nowDate);
        await _db.customStatement(
          '''
          INSERT INTO market_refill_checkout_history (
            checkout_no,
            checked_out_at,
            cleared_until,
            sold_quantity,
            item_groups,
            metal_groups,
            sold_net_weight
          ) VALUES (?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            checkoutNo,
            now,
            now,
            snapshot.summary.soldQuantity,
            snapshot.summary.itemGroups,
            snapshot.summary.metalGroups,
            snapshot.summary.soldNetWeight,
          ],
        );
        final checkoutId = await _lastInsertId();
        for (final row in snapshot.rows) {
          await _insertCheckoutLine(checkoutId: checkoutId, row: row);
        }
      }

      await _db.customStatement(
        '''
        INSERT INTO market_refill_report_state (id, cleared_until, updated_at)
        VALUES (1, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          cleared_until = excluded.cleared_until,
          updated_at = excluded.updated_at
        ''',
        [now, now],
      );
    });
  }

  Future<void> restoreClearedList() async {
    await _ensureSchema();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      '''
      INSERT INTO market_refill_report_state (id, cleared_until, updated_at)
      VALUES (1, 0, ?)
      ON CONFLICT(id) DO UPDATE SET
        cleared_until = 0,
        updated_at = excluded.updated_at
      ''',
      [now],
    );
  }
}
