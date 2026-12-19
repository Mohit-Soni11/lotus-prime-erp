import 'package:drift/drift.dart';
import 'package:lotus_erp/core/domain/units/jewellery_unit_resolver.dart';
import 'package:lotus_erp/database/db/app_database.dart';

import '../../../helpers/search/fuzzy_search_helper.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/pos_stock_lookup_model.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    as stock;

const String _lotBalanceUnitExpression = '''
LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
  AND TRIM(COALESCE(u.huid, '')) = ''
''';

const String _packetBalanceUnitExpression = '''
LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack')
  OR (
    TRIM(COALESCE(s.quantity_mode, '')) = ''
    AND (
      LOWER(COALESCE(u.item_type, '') || ' ' || COALESCE(u.item_name, '')) LIKE '%packet%'
      OR LOWER(COALESCE(u.item_type, '') || ' ' || COALESCE(u.item_name, '')) LIKE '%pack%'
    )
  )
''';

const String _stockBalanceUnitExpression = '''
($_lotBalanceUnitExpression) OR ($_packetBalanceUnitExpression)
''';

const String _lookupMetalExpression = '''
COALESCE(NULLIF(TRIM(s.metal_type), ''), NULLIF(TRIM(u.metal_type), ''))
''';

class PosStockLookupRepository {
  final AppDatabase _db;

  PosStockLookupRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  Future<List<PosStockLookupModel>> searchByDescription({
    required String query,
    required MetalType metal,
    String purityLabel = '',
    int limit = 8,
  }) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) {
      return const [];
    }

    final unitRows = await _availableUnitsForMetal(metal);
    if (unitRows.isEmpty) {
      return const [];
    }

    final matches = term.length == 1
        ? unitRows.where((row) => _startsWithItemText(row, term)).toList()
        : FuzzySearchHelper.searchObjects(
            items: unitRows,
            query: term,
            getSearchText: _descriptionSearchText,
            maxResults: limit,
            threshold: 0.25,
          );
    matches.sort(
      (a, b) => _rankDescriptionMatch(a, term).compareTo(
        _rankDescriptionMatch(b, term),
      ),
    );

    return _toLookupModels(matches, unitRows, limit);
  }

  Future<PosStockLookupModel?> findUniqueExactDescription({
    required String query,
    required MetalType metal,
    String purityLabel = '',
    int limit = 20,
  }) async {
    final term = _normalizeExactText(query);
    if (term.isEmpty) {
      return null;
    }

    final matches = await searchByDescription(
      query: query,
      metal: metal,
      purityLabel: purityLabel,
      limit: limit,
    );
    final exactMatches = matches
        .where((match) => _isExactDescriptionMatch(match, term))
        .toList(growable: false);
    return exactMatches.length == 1 ? exactMatches.single : null;
  }

  Future<List<PosStockLookupModel>> searchByHuid({
    required String query,
    required MetalType metal,
    String purityLabel = '',
    int limit = 6,
  }) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) {
      return const [];
    }

    if (limit <= 0) return const [];
    final unitRows = await _availableUnitsForMetal(metal,
        identifier: term, suggestionLimit: limit);
    final matches = unitRows.where((row) {
      final huid = row.huidSearchText.toLowerCase();
      final unitCode = row.unitCode.toLowerCase();
      return huid.contains(term) || unitCode.contains(term);
    }).toList();

    matches.sort(
      (a, b) => _rankHuidMatch(a, term).compareTo(_rankHuidMatch(b, term)),
    );
    return _toLookupModels(matches, unitRows, limit);
  }

  Future<PosStockLookupModel?> findExactByHuid({
    required String query,
    required MetalType metal,
    String purityLabel = '',
  }) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) {
      return null;
    }

    final unitRows =
        await _availableUnitsForMetal(metal, identifier: term, exact: true);
    for (final row in unitRows) {
      final huid = row.huidSearchText.trim().toLowerCase();
      final unitCode = row.unitCode.trim().toLowerCase();
      if (huid.split(' ').contains(term) || unitCode == term) {
        return _toLookupModel(
          row,
          _stockItemGroupRows(row, unitRows),
        );
      }
    }
    return null;
  }

  Future<List<_StockUnitLookupRow>> _availableUnitsForMetal(
    MetalType metal, {
    String? identifier,
    bool exact = false,
    int? suggestionLimit,
  }) async {
    // Resolve parent IDs first so a matching earring still includes its pair.
    final targets = identifier == null ? '' : _identifierTargets(exact);
    final units = identifier == null
        ? 'stock_item_units u'
        : 'targets CROSS JOIN stock_item_units u INDEXED BY idx_stock_item_units_stock_item ON u.stock_item_id = targets.stock_item_id';
    final limit = identifier == null ? 'LIMIT 300' : '';

    final rows = await _db.customSelect(
      '''
      $targets
      SELECT
        u.id AS stock_unit_id,
        u.stock_item_id AS stock_item_id,
        u.unit_code AS unit_code,
        u.batch_code AS batch_code,
        $_lookupMetalExpression AS metal_type,
        u.item_type AS item_type,
        u.segment AS segment,
        u.item_name AS item_name,
        u.huid AS huid,
        COALESCE((SELECT GROUP_CONCAT(ph.huid, ',') FROM purchase_item_huids ph
          WHERE ph.stock_item_id=u.stock_item_id AND (u.purchase_voucher_item_id IS NULL
          OR ph.purchase_voucher_item_id=u.purchase_voucher_item_id)), '') AS huid_list,
        CASE
          WHEN $_stockBalanceUnitExpression THEN COALESCE(s.gross_weight, u.gross_weight)
          ELSE u.gross_weight
        END AS gross_weight,
        CASE
          WHEN $_stockBalanceUnitExpression THEN COALESCE(s.stone_weight, u.less_weight)
          ELSE u.less_weight
        END AS less_weight,
        CASE
          WHEN $_stockBalanceUnitExpression THEN COALESCE(s.net_weight, u.net_weight)
          ELSE u.net_weight
        END AS net_weight,
        u.purity_percent AS purity_percent,
        u.unit_cost AS unit_cost,
        u.status AS unit_status,
        COALESCE(s.quantity, 0) AS stock_quantity,
        TRIM(COALESCE(s.quantity_mode, '')) AS quantity_mode,
        COALESCE(s.packet_count, 0) AS packet_count,
        COALESCE(s.pieces_per_packet, 1) AS pieces_per_packet,
        COALESCE(NULLIF(TRIM(u.company_name), ''), NULLIF(TRIM(s.company_name), '')) AS company_name,
        s.purity AS purity_label,
        s.category AS category,
        s.description AS description
      FROM $units
      INNER JOIN stock_items s ON s.id = u.stock_item_id
      WHERE u.status = ?1 AND s.is_active = 1 AND s.status = ?1
        AND lower($_lookupMetalExpression) = ?2
      ORDER BY u.created_at DESC, u.id DESC
      $limit
      ''',
      variables: [
        Variable.withString(stock.StockStatus.available.label),
        Variable.withString(metal.displayName.toLowerCase()),
        if (identifier != null) Variable.withString(identifier),
        if (suggestionLimit != null) Variable.withInt(suggestionLimit),
      ],
    ).get();

    return rows.map(_StockUnitLookupRow.fromRow).toList(growable: false);
  }

  // Resolve units before loading their full sibling group. Search only live
  // pieces of the chosen metal before limiting suggestions.
  String _identifierTargets(bool exact) {
    if (exact) {
      return '''
        WITH targets AS (
          SELECT stock_item_id FROM stock_item_units WHERE TRIM(huid) = ?3 COLLATE NOCASE
          UNION SELECT stock_item_id FROM stock_item_units WHERE TRIM(unit_code) = ?3 COLLATE NOCASE
          UNION SELECT stock_item_id FROM purchase_item_huids WHERE TRIM(huid) = ?3 COLLATE NOCASE
        )
      ''';
    }
    return '''
      WITH hits AS (
        SELECT id, LOWER(TRIM(huid)) AS token FROM stock_item_units
          WHERE INSTR(LOWER(huid),?3)>0
        UNION ALL SELECT id, LOWER(TRIM(unit_code)) FROM stock_item_units
          WHERE INSTR(LOWER(unit_code),?3)>0
        UNION ALL SELECT u.id, LOWER(TRIM(ph.huid))
          FROM purchase_item_huids ph CROSS JOIN stock_item_units u
            ON u.stock_item_id=ph.stock_item_id
            AND (u.purchase_voucher_item_id IS NULL OR u.purchase_voucher_item_id=ph.purchase_voucher_item_id)
          WHERE INSTR(LOWER(ph.huid),?3)>0
      ), targets AS (
        SELECT u.stock_item_id
        FROM hits h JOIN stock_item_units u ON u.id=h.id
        JOIN stock_items s ON s.id=u.stock_item_id
        WHERE u.status=?1 AND s.status=?1 AND s.is_active=1 AND LOWER($_lookupMetalExpression)=?2
        GROUP BY u.stock_item_id
        ORDER BY MIN(CASE WHEN h.token=?3 THEN 0 WHEN instr(h.token,?3)=1 THEN 1 ELSE 2 END),
          MAX(u.created_at) DESC, MAX(u.id) DESC
        LIMIT ?4
      )
    ''';
  }

  String _descriptionSearchText(_StockUnitLookupRow row) {
    return [
      row.itemName,
      row.itemType,
      row.segment,
      row.companyName,
      row.huid,
      row.huidList,
      row.unitCode,
      row.batchCode,
      row.netWeight.toStringAsFixed(3),
      row.grossWeight.toStringAsFixed(3),
    ].join(' ').toLowerCase();
  }

  bool _startsWithItemText(_StockUnitLookupRow row, String term) {
    return row.itemName.trim().toLowerCase().startsWith(term) ||
        row.itemType.trim().toLowerCase().startsWith(term);
  }

  int _rankDescriptionMatch(_StockUnitLookupRow row, String term) {
    final itemName = row.itemName.trim().toLowerCase();
    final itemType = row.itemType.trim().toLowerCase();
    final segment = row.segment.trim().toLowerCase();
    final huid = row.huidSearchText.trim().toLowerCase();
    final unitCode = row.unitCode.trim().toLowerCase();
    if (itemName == term || itemType == term) return 0;
    if (itemName.startsWith(term)) return 1;
    if (itemType.startsWith(term)) return 2;
    if (segment.startsWith(term)) return 3;
    if (itemName.contains(term) || itemType.contains(term)) return 4;
    if (huid.startsWith(term) || unitCode.startsWith(term)) return 5;
    return 6;
  }

  bool _isExactDescriptionMatch(PosStockLookupModel match, String term) {
    return _normalizeExactText(match.displayTitle) == term ||
        _normalizeExactText(match.itemName) == term ||
        _normalizeExactText(match.categoryLabel) == term;
  }

  String _normalizeExactText(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  int _rankHuidMatch(_StockUnitLookupRow row, String term) {
    final tokens = row.huidTokens.map((text) => text.toLowerCase());
    final unitCode = row.unitCode.trim().toLowerCase();
    if (tokens.contains(term) || unitCode == term) {
      return 0;
    }
    if (tokens.any((token) => token.startsWith(term)) ||
        unitCode.startsWith(term)) {
      return 1;
    }
    return 2;
  }

  List<PosStockLookupModel> _toLookupModels(
    List<_StockUnitLookupRow> matches,
    List<_StockUnitLookupRow> allRows,
    int limit,
  ) {
    final results = <PosStockLookupModel>[];
    final groupedStockItems = <int>{};
    final singleUnits = <int>{};

    for (final row in matches) {
      final groupRows = _stockItemGroupRows(row, allRows);
      if (_shouldSellAsSet(row, groupRows)) {
        if (!groupedStockItems.add(row.stockItemId)) {
          continue;
        }
        results.add(_toLookupModel(row, groupRows));
      } else {
        if (!singleUnits.add(row.stockUnitId)) {
          continue;
        }
        results.add(_toLookupModel(row, [row]));
      }
      if (results.length >= limit) {
        break;
      }
    }

    return results;
  }

  List<_StockUnitLookupRow> _stockItemGroupRows(
    _StockUnitLookupRow row,
    List<_StockUnitLookupRow> allRows,
  ) {
    return allRows
        .where((candidate) => candidate.stockItemId == row.stockItemId)
        .toList(growable: false);
  }

  bool _shouldSellAsSet(
    _StockUnitLookupRow row,
    List<_StockUnitLookupRow> groupRows,
  ) {
    if (groupRows.length <= 1) {
      return false;
    }
    final text = [
      row.itemType,
      row.itemName,
      row.category,
      row.description,
    ].join(' ').toLowerCase();
    return text.contains('jhumka') ||
        text.contains('earring') ||
        text.contains('tops') ||
        text.contains('pair') ||
        text.contains('set');
  }

  PosStockLookupModel _toLookupModel(
    _StockUnitLookupRow row,
    List<_StockUnitLookupRow> groupRows,
  ) {
    final sellAsSet = _shouldSellAsSet(row, groupRows);
    final effectiveRows = sellAsSet ? groupRows : [row];
    final huids = effectiveRows
        .expand((unit) => unit.huidTokens)
        .where((huid) => huid.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final availablePieces = _availablePiecesForRows(effectiveRows);
    final quantityUnitLabel = _quantityUnitLabel(row);

    return PosStockLookupModel(
      stockItemId: row.stockItemId,
      stockUnitId: row.stockUnitId,
      sku: row.unitCode,
      itemName: row.itemName,
      description: row.description,
      huid: huids.isEmpty ? null : huids.first,
      huids: huids,
      purity: row.purityLabel,
      metal: _metalFromUnitRow(row),
      categoryLabel: row.itemType.isEmpty ? row.category : row.itemType,
      segmentLabel: row.segment,
      companyName: row.companyName,
      grossWeight:
          effectiveRows.fold(0.0, (sum, unit) => sum + unit.grossWeight),
      lessWeight: effectiveRows.fold(0.0, (sum, unit) => sum + unit.lessWeight),
      netWeight: effectiveRows.fold(0.0, (sum, unit) => sum + unit.netWeight),
      unitCost: effectiveRows.fold(0.0, (sum, unit) => sum + unit.unitCost),
      quantity: availablePieces,
      availableQuantity: _availableDisplayQuantity(
        pieces: availablePieces,
        row: row,
        unitLabel: quantityUnitLabel,
      ),
      quantityUnitLabel: quantityUnitLabel,
      status: row.status,
    );
  }

  int _availablePiecesForRows(List<_StockUnitLookupRow> rows) {
    return rows.fold<int>(
      0,
      (sum, row) => sum + (_availableRawQuantityForRow(row)),
    );
  }

  int _availableRawQuantityForRow(_StockUnitLookupRow row) {
    if (_isPacketUnit(row)) {
      return row.stockQuantity;
    }
    if (_isLotUnit(row)) {
      return row.stockQuantity;
    }
    return 1;
  }

  bool _isPacketUnit(_StockUnitLookupRow row) {
    final mode = row.quantityMode.trim().toLowerCase();
    if (mode == 'packet' || mode == 'pack') return true;
    if (mode.isNotEmpty) return false;
    final text = '${row.itemType} ${row.itemName}'.toLowerCase();
    return text.contains('packet') || text.contains('pack');
  }

  bool _isLotUnit(_StockUnitLookupRow row) {
    return row.unitCode.toLowerCase().contains('lot') &&
        row.huid.trim().isEmpty;
  }

  String _quantityUnitLabel(_StockUnitLookupRow row) {
    final mode = row.quantityMode.trim().toLowerCase();
    if (mode == 'packet' || mode == 'pack') return 'packet';
    if (mode == 'pair') return 'pair';
    if (mode == 'set') return 'set';
    if (mode == 'lot' || mode == 'bulk') return 'lot';

    if (mode.isNotEmpty) return 'pcs';
    return switch (JewelleryUnitResolver.infer(itemName: row.itemName)) {
      JewelleryUnit.pieces => 'pcs',
      JewelleryUnit.pair => 'pair',
      JewelleryUnit.set => 'set',
      JewelleryUnit.packet => 'packet',
      JewelleryUnit.lot => 'lot',
    };
  }

  double _availableDisplayQuantity({
    required int pieces,
    required _StockUnitLookupRow row,
    required String unitLabel,
  }) {
    if (pieces <= 0) return 0;
    return switch (unitLabel) {
      'packet' => pieces.toDouble(),
      'pair' => pieces.toDouble(),
      _ => pieces.toDouble(),
    };
  }

  MetalType _metalFromUnitRow(_StockUnitLookupRow row) {
    final value = row.metalType.trim().toLowerCase();
    if (value == 'gold') return MetalType.gold;
    if (value == 'silver') return MetalType.silver;
    if (value == 'platinum') return MetalType.platinum;
    if (value == 'diamond') return MetalType.diamond;
    return MetalType.gold;
  }
}

class _StockUnitLookupRow {
  final int stockUnitId;
  final int stockItemId;
  final String unitCode;
  final String batchCode;
  final String metalType;
  final String itemType;
  final String segment;
  final String itemName;
  final String huid;
  final String huidList;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purityPercent;
  final double unitCost;
  final String status;
  final int stockQuantity;
  final String quantityMode;
  final int packetCount;
  final int piecesPerPacket;
  final String companyName;
  final String purityLabel;
  final String category;
  final String description;

  const _StockUnitLookupRow({
    required this.stockUnitId,
    required this.stockItemId,
    required this.unitCode,
    required this.batchCode,
    required this.metalType,
    required this.itemType,
    required this.segment,
    required this.itemName,
    required this.huid,
    required this.huidList,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purityPercent,
    required this.unitCost,
    required this.status,
    required this.stockQuantity,
    required this.quantityMode,
    required this.packetCount,
    required this.piecesPerPacket,
    required this.companyName,
    required this.purityLabel,
    required this.category,
    required this.description,
  });

  factory _StockUnitLookupRow.fromRow(QueryRow row) {
    return _StockUnitLookupRow(
      stockUnitId: row.read<int>('stock_unit_id'),
      stockItemId: row.read<int>('stock_item_id'),
      unitCode: row.read<String>('unit_code'),
      batchCode: row.readNullable<String>('batch_code') ?? '',
      metalType: row.read<String>('metal_type'),
      itemType: row.readNullable<String>('item_type') ?? '',
      segment: row.readNullable<String>('segment') ?? '',
      itemName: row.read<String>('item_name'),
      huid: row.readNullable<String>('huid') ?? '',
      huidList: row.readNullable<String>('huid_list') ?? '',
      grossWeight: row.read<double>('gross_weight'),
      lessWeight: row.read<double>('less_weight'),
      netWeight: row.read<double>('net_weight'),
      purityPercent: row.read<double>('purity_percent'),
      unitCost: row.read<double>('unit_cost'),
      status: row.read<String>('unit_status'),
      stockQuantity: row.readNullable<int>('stock_quantity') ?? 0,
      quantityMode: row.readNullable<String>('quantity_mode') ?? 'PIECES',
      packetCount: row.readNullable<int>('packet_count') ?? 0,
      piecesPerPacket: row.readNullable<int>('pieces_per_packet') ?? 1,
      companyName: row.readNullable<String>('company_name') ?? '',
      purityLabel: row.readNullable<String>('purity_label') ?? '',
      category: row.read<String>('category'),
      description: row.readNullable<String>('description') ?? '',
    );
  }

  List<String> get huidTokens {
    final values = <String>[
      ...huidList.split(RegExp(r'[,;/\s]+')),
      huid,
    ];
    return values
        .map((value) => value.trim().toUpperCase())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  String get huidSearchText => huidTokens.join(' ');
}
