part of 'pos_stock_lookup_repository.dart';

extension _PosStockLookupMapping on PosStockLookupRepository {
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
