import 'package:lotus_erp/database/db/app_database.dart';
import 'package:drift/drift.dart' show QueryRow, Variable;
import '../../domain/models/stock_item/stock_enums.dart';
part 'inventory_grade_queries.dart';
part 'inventory_grade_records.dart';

class InventoryGradeRepository {
  final AppDatabase _db;
  InventoryGradeRepository(this._db);

  static const _batchCondition =
      '''AND lower(COALESCE(NULLIF(TRIM(u.batch_code), ''), pv.voucher_no, 'Unbatched Stock')) = lower(?)''';
  Future<List<InventoryGradeSummary>> summaries(StockCategory metal,
      {String? batchCode}) async {
    final groupExpression = _inventoryPrimaryGroupExpression(metal);
    final fallbackLabel = _inventoryFallbackGroupLabel(metal);
    final availableInfoByGrade = batchCode == null
        ? await _loadAvailableInfoByGrade(metal, groupExpression)
        : const <String, List<InventoryGradeAvailableInfo>>{};
    final rows = await _db.customSelect(
      '''
      SELECT
        $groupExpression AS grade_label,
        COUNT(*) AS total_units,
        SUM(CASE WHEN lower(u.status) = 'available' THEN 1 ELSE 0 END) AS available_units,
        SUM(CASE WHEN lower(u.status) = 'sold' THEN 1 ELSE 0 END) AS sold_units,
        SUM(CASE WHEN lower(COALESCE(u.unit_code, '')) LIKE '%lot%' AND TRIM(COALESCE(u.huid, '')) = '' THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) ELSE 1 END) AS total_pieces,
        SUM(CASE WHEN lower(u.status) = 'available' THEN CASE WHEN lower(COALESCE(u.unit_code, '')) LIKE '%lot%' AND TRIM(COALESCE(u.huid, '')) = '' THEN COALESCE(NULLIF(s.quantity, 0), 0) ELSE 1 END ELSE 0 END) AS available_pieces,
        SUM(CASE WHEN lower(COALESCE(u.unit_code, '')) LIKE '%lot%' AND TRIM(COALESCE(u.huid, '')) = '' THEN CASE WHEN lower(u.status) = 'sold' THEN COALESCE(NULLIF(pvi.quantity, 0), 1) WHEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0) > 0 THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0) ELSE 0 END WHEN lower(u.status) = 'sold' THEN 1 ELSE 0 END) AS sold_pieces,
        SUM(CASE WHEN lower(COALESCE(s.quantity_mode, '')) IN ('packet', 'pack') THEN COALESCE(NULLIF(s.packet_count, 0), 0) ELSE 0 END) AS total_sets,
        SUM(CASE WHEN lower(COALESCE(s.quantity_mode, '')) IN ('packet', 'pack') THEN MAX(COALESCE(NULLIF(s.packet_count, 0), 0) - COALESCE(sm.sold_quantity, 0), 0) ELSE 0 END) AS available_sets,
        SUM($_inventorySummaryTotalDisplayQuantityExpression) AS total_display_quantity,
        SUM($_inventorySummaryAvailableDisplayQuantityExpression) AS available_display_quantity,
        SUM($_inventorySummarySoldDisplayQuantityExpression) AS sold_display_quantity,
        GROUP_CONCAT(DISTINCT $_inventorySummaryUnitLabelExpression) AS quantity_modes,
        COUNT(DISTINCT NULLIF(TRIM(COALESCE(u.company_name, s.company_name, '')), '')) AS company_count,
        COUNT(DISTINCT CASE WHEN u.purity_percent > 0 THEN printf('%.2f', u.purity_percent) ELSE NULL END) AS purity_group_count,
        COALESCE(SUM($_inventoryAvailableGrossWeightExpression), 0.0) AS gross_weight,
        COALESCE(SUM($_inventoryAvailableNetWeightExpression), 0.0) AS net_weight,
        COALESCE(SUM($_inventorySoldWeightExpression), 0.0) AS sold_weight,
        COALESCE(SUM($_inventoryAvailableActualFineExpression), 0.0) AS actual_fine,
        COALESCE(SUM($_inventoryAvailableValuationFineExpression), 0.0) AS valuation_fine,
        COALESCE(SUM($_inventoryAvailableStockValueExpression), 0.0) AS stock_value
      FROM stock_item_units u
      INNER JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      $_inventorySoldWeightJoin
      ${batchCode == null ? '' : 'LEFT JOIN purchase_vouchers pv ON pv.id = u.purchase_voucher_id'}
      WHERE lower(u.metal_type) = ?
      ${batchCode == null ? '' : _batchCondition}
      GROUP BY grade_label
      ${batchCode == null ? 'ORDER BY available_units DESC, total_units DESC, grade_label ASC' : 'LIMIT 1'}
      ''',
      variables: [
        Variable.withString(metal.label.toLowerCase()),
        if (batchCode != null) Variable.withString(batchCode)
      ],
    ).get();

    return rows.map(
      (row) {
        final gradeLabel = _readString(row, 'grade_label', fallbackLabel);
        return InventoryGradeSummary(
          gradeLabel: gradeLabel,
          totalUnits: _readInt(row, 'total_units'),
          availableUnits: _readInt(row, 'available_units'),
          soldUnits: _readInt(row, 'sold_units'),
          totalPieces: _readInt(row, 'total_pieces'),
          availablePieces: _readInt(row, 'available_pieces'),
          soldPieces: _readInt(row, 'sold_pieces'),
          totalSets: _readInt(row, 'total_sets'),
          availableSets: _readInt(row, 'available_sets'),
          quantityUnitLabel: _inventorySummaryUnitLabel(row),
          totalDisplayUnits: _readDouble(row, 'total_display_quantity'),
          availableDisplayUnits: _readDouble(row, 'available_display_quantity'),
          soldDisplayUnits: _readDouble(row, 'sold_display_quantity'),
          companyCount: _readInt(row, 'company_count'),
          purityGroupCount: _readInt(row, 'purity_group_count'),
          grossWeight: _readDouble(row, 'gross_weight'),
          netWeight: _readDouble(row, 'net_weight'),
          soldWeight: _readDouble(row, 'sold_weight'),
          actualFine: _readDouble(row, 'actual_fine'),
          valuationFine: _readDouble(row, 'valuation_fine'),
          stockValue: _readDouble(row, 'stock_value'),
          availableInfo: availableInfoByGrade[gradeLabel] ??
              const <InventoryGradeAvailableInfo>[],
        );
      },
    ).toList(growable: false);
  }

  Future<Map<String, List<InventoryGradeAvailableInfo>>>
      _loadAvailableInfoByGrade(
          StockCategory metal, String groupExpression) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        $groupExpression AS grade_label,
        COALESCE(
          NULLIF(TRIM(u.item_type), ''),
          NULLIF(TRIM(s.sub_category), ''),
          'Stock Item'
        ) AS item_type,
        COALESCE(NULLIF(TRIM(u.segment), ''), 'General') AS segment,
        COALESCE(
          NULLIF(TRIM(u.item_name), ''),
          NULLIF(TRIM(s.item_name), ''),
          'Unnamed Item'
        ) AS item_name,
        SUM(CASE WHEN lower(COALESCE(u.unit_code, '')) LIKE '%lot%' AND TRIM(COALESCE(u.huid, '')) = '' THEN COALESCE(NULLIF(s.quantity, 0), 0) ELSE 1 END) AS pieces,
        COALESCE(SUM($_inventoryAvailableGrossWeightExpression), 0.0) AS gross_weight,
        COALESCE(SUM($_inventoryAvailableNetWeightExpression), 0.0) AS net_weight
      FROM stock_item_units u
      INNER JOIN stock_items s ON s.id = u.stock_item_id
      WHERE lower(u.metal_type) = ?
        AND lower(u.status) = 'available'
      GROUP BY 1, 2, 3, 4
      ORDER BY 1 ASC, 2 ASC, 3 ASC, 7 DESC
      ''',
      variables: [Variable.withString(metal.label.toLowerCase())],
    ).get();

    final mapped = <String, List<InventoryGradeAvailableInfo>>{};
    for (final row in rows) {
      final gradeLabel = _readString(
        row,
        'grade_label',
        _inventoryFallbackGroupLabel(metal),
      );
      mapped.putIfAbsent(gradeLabel, () => <InventoryGradeAvailableInfo>[]).add(
            InventoryGradeAvailableInfo(
              itemType: inventoryTitleCase(
                  _readString(row, 'item_type', 'Stock Item')),
              segment:
                  inventoryTitleCase(_readString(row, 'segment', 'General')),
              itemName: inventoryTitleCase(
                  _readString(row, 'item_name', 'Unnamed Item')),
              pieces: _readInt(row, 'pieces'),
              grossWeight: _readDouble(row, 'gross_weight'),
              netWeight: _readDouble(row, 'net_weight'),
            ),
          );
    }
    return mapped;
  }

  String _readString(QueryRow row, String column, String fallback) {
    final value = row.data[column];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }

  int _readInt(QueryRow row, String column) {
    final value = row.data[column];
    if (value is num) return value.toInt();
    return 0;
  }

  double _readDouble(QueryRow row, String column) {
    final value = row.data[column];
    if (value is num) return value.toDouble();
    return 0.0;
  }

  String _inventorySummaryUnitLabel(QueryRow row) {
    final value = row.data['quantity_modes'];
    if (value is! String || value.trim().isEmpty) return 'pcs';
    final unitLabels = value
        .split(',')
        .map((unit) => unit.trim().toLowerCase())
        .where((unit) => unit.isNotEmpty)
        .toSet();
    return inventoryAggregateUnitLabel(unitLabels);
  }

  Future<List<InventoryGradeUnit>> units(StockCategory metal, String gradeLabel,
      {String? sourceBatchCode, bool includeAllInvoiceItems = false}) async {
    final groupExpression = _inventoryPrimaryGroupExpression(metal);
    final rows = await _db.customSelect(
      '''
      SELECT
        u.id AS unit_id,
        u.stock_item_id AS stock_item_id,
        u.unit_code AS unit_code,
        COALESCE(NULLIF(TRIM(u.batch_code), ''), pv.voucher_no, 'Unbatched Stock') AS batch_code,
        u.item_type AS item_type,
        COALESCE(NULLIF(TRIM(s.quantity_mode), ''), 'PIECES') AS quantity_mode,
        COALESCE(NULLIF(pvi.packet_count, 0), NULLIF(s.packet_count, 0), 0) AS packet_count,
        COALESCE(NULLIF(s.pieces_per_packet, 0), 1) AS pieces_per_packet,
        COALESCE(NULLIF(TRIM(u.company_name), ''), NULLIF(TRIM(s.company_name), ''), '') AS company_name,
        u.segment AS segment,
        u.item_name AS item_name,
        u.huid AS huid,
        COALESCE(ph.huid_list, u.huid, '') AS huid_list,
        u.gross_weight AS gross_weight,
        u.less_weight AS less_weight,
        u.net_weight AS net_weight,
        u.purity_percent AS purity_percent,
        CASE
          WHEN $_inventoryLotUnitExpression
            AND COALESCE(u.net_weight, 0.0) > 0
            AND COALESCE(u.purity_percent, 0.0) > 0
          THEN ROUND(COALESCE(u.net_weight, 0.0) * COALESCE(u.purity_percent, 0.0) / 100.0, 6)
          ELSE COALESCE(u.actual_fine_weight, 0.0)
        END AS actual_fine,
        COALESCE(NULLIF(u.wastage_percent, 0.0), NULLIF(pvi.wastage_percent, 0.0), 0.0) AS wastage_percent,
        u.wastage_fine_weight AS wastage_fine,
        CASE
          WHEN $_inventoryLotUnitExpression
            AND COALESCE(u.net_weight, 0.0) > 0
            AND COALESCE(u.purity_percent, 0.0) > 0
          THEN ROUND(
            (COALESCE(u.net_weight, 0.0) * COALESCE(u.purity_percent, 0.0) / 100.0)
            + COALESCE(u.wastage_fine_weight, 0.0),
            6
          )
          ELSE COALESCE(u.valuation_fine_weight, 0.0)
        END AS valuation_fine,
        u.rate_per_gram AS rate_per_gram,
        u.making_amount AS making_amount,
        u.unit_cost AS unit_cost,
        CASE
          WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1)
          ELSE 1
        END AS total_pieces,
        CASE
          WHEN lower(u.status) = 'available' THEN
            CASE
              WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(s.quantity, 0), 0)
              ELSE 1
            END
          ELSE 0
        END AS available_pieces,
        CASE
          WHEN $_inventoryLotUnitExpression THEN
            CASE
              WHEN lower(u.status) = 'sold' THEN COALESCE(NULLIF(pvi.quantity, 0), 1)
              WHEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0) > 0
                THEN COALESCE(NULLIF(pvi.quantity, 0), NULLIF(s.quantity, 0), 1) - COALESCE(s.quantity, 0)
              ELSE 0
            END
          WHEN lower(u.status) = 'sold' THEN 1
          ELSE 0
        END AS sold_pieces,
        CASE
          WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(pvi.gross_weight, 0), NULLIF(s.gross_weight, 0), u.gross_weight, 0.0)
          ELSE COALESCE(u.gross_weight, 0.0)
        END AS total_gross_weight,
        CASE
          WHEN $_inventoryLotUnitExpression THEN COALESCE(NULLIF(pvi.net_weight, 0), COALESCE(s.net_weight, 0.0) + COALESCE(sm.sold_net_weight, 0.0), u.net_weight, 0.0)
          ELSE COALESCE(u.net_weight, 0.0)
        END AS total_net_weight,
        $_inventoryAvailableGrossWeightExpression AS available_gross_weight,
        $_inventoryAvailableNetWeightExpression AS available_net_weight,
        $_inventorySoldWeightExpression AS sold_net_weight,
        COALESCE(sm.reconciled_net_weight, 0.0) AS reconciled_net_weight,
        COALESCE(sm.sold_quantity, 0) AS sold_quantity,
        COALESCE(NULLIF(TRIM(u.supplier_name), ''), pv.party_name, '') AS supplier_name,
        COALESCE(pv.mobile, '') AS supplier_mobile,
        COALESCE(pv.gst_number, '') AS supplier_gst_number,
        COALESCE(pv.tax_type, 'NORMAL') AS tax_type,
        COALESCE(pv.supplier_invoice_no, '') AS supplier_invoice_no,
        COALESCE(pv.grand_total, 0.0) AS grand_total,
        COALESCE(pv.gst_amount, 0.0) AS gst_amount,
        COALESCE(pv.payment_meta, '') AS payment_meta,
        COALESCE(pv.created_at, u.created_at) AS batch_created_at,
        u.status AS status,
        COALESCE((
          SELECT GROUP_CONCAT(DISTINCT NULLIF(TRIM(source_unit.item_name), ''))
          FROM stock_item_units source_unit
          LEFT JOIN purchase_vouchers source_pv
            ON source_pv.id = source_unit.purchase_voucher_id
          WHERE lower(source_unit.metal_type) = lower(u.metal_type)
            AND lower(
              COALESCE(
                NULLIF(TRIM(source_unit.batch_code), ''),
                source_pv.voucher_no,
                'Unbatched Stock'
              )
            ) = lower(
              COALESCE(
                NULLIF(TRIM(u.batch_code), ''),
                pv.voucher_no,
                'Unbatched Stock'
              )
            )
        ), '') AS source_item_names,
        $groupExpression AS grade_label
      FROM stock_item_units u
      INNER JOIN stock_items s ON s.id = u.stock_item_id
      LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
      LEFT JOIN purchase_vouchers pv ON pv.id = u.purchase_voucher_id
      LEFT JOIN (
        SELECT
          purchase_voucher_item_id,
          stock_item_id,
          GROUP_CONCAT(huid, ', ') AS huid_list
        FROM (
          SELECT
            purchase_voucher_item_id,
            stock_item_id,
            NULLIF(TRIM(huid), '') AS huid,
            piece_no,
            id
          FROM purchase_item_huids
          WHERE NULLIF(TRIM(huid), '') IS NOT NULL
          ORDER BY piece_no ASC, id ASC
        ) purchase_huids
        GROUP BY purchase_voucher_item_id, stock_item_id
      ) ph ON ph.stock_item_id = u.stock_item_id
          AND (
            ph.purchase_voucher_item_id = u.purchase_voucher_item_id
            OR u.purchase_voucher_item_id IS NULL
          )
      $_inventorySoldWeightJoin
      WHERE lower(u.metal_type) = ?
        AND (? = 1 OR $groupExpression = ?)
        AND (
          ? = ''
          OR lower(COALESCE(NULLIF(TRIM(u.batch_code), ''), pv.voucher_no, 'Unbatched Stock')) = lower(?)
        )
      ORDER BY
        batch_created_at DESC,
        batch_code DESC,
        CASE WHEN lower(u.status) = 'available' THEN 0 ELSE 1 END,
        lower(u.item_type) ASC,
        lower(u.segment) ASC,
        lower(u.item_name) ASC,
        u.id DESC
      ''',
      variables: [
        Variable.withString(metal.label.toLowerCase()),
        Variable.withInt(includeAllInvoiceItems ? 1 : 0),
        Variable.withString(gradeLabel),
        Variable.withString(sourceBatchCode?.trim() ?? ''),
        Variable.withString(sourceBatchCode?.trim() ?? ''),
      ],
    ).get();
    return rows.map(InventoryGradeUnit.fromRow).toList(growable: false);
  }
}
