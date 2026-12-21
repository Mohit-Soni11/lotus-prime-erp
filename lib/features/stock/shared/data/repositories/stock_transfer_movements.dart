part of 'stock_transfer_repository.dart';

extension _StockTransferMovements on StockTransferRepository {
  Future<void> _insertMovement({
    required StockTransferUnit unit,
    required String movementType,
    required String sourceNumber,
    required int quantityDelta,
    required String reason,
    required DateTime now,
  }) {
    final sign = quantityDelta < 0 ? -1.0 : 1.0;
    return _db.customStatement(
      '''
      INSERT INTO stock_movements (
        stock_item_id,
        movement_type,
        source_type,
        source_id,
        source_number,
        sku_snapshot,
        metal_type_snapshot,
        item_name_snapshot,
        quantity_delta,
        gross_weight_delta,
        net_weight_delta,
        fine_weight_delta,
        reason,
        occurred_at,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        unit.stockItemId,
        movementType,
        'STOCK_TRANSFER',
        unit.id.toString(),
        sourceNumber,
        unit.unitCode,
        unit.metalType,
        unit.itemName,
        quantityDelta,
        unit.grossWeight * sign,
        unit.netWeight * sign,
        unit.fineWeight * sign,
        reason,
        now.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> _syncStockItems(Set<int> stockItemIds,
      {List<StockTransferLine> restored = const []}) async {
    for (final line in restored) {
      if (line.pieces < 1) {
        throw StateError('Cannot verify original transfer quantity.');
      }
    }
    for (final stockItemId in stockItemIds.where((id) => id > 0)) {
      final extra = restored
          .where((l) => l.stockItemId == stockItemId)
          .fold<int>(0, (sum, l) => sum + l.pieces - 1);
      await _db.customStatement(
        '''
        UPDATE stock_items
        SET
          quantity = ? + (
            SELECT COUNT(*)
            FROM stock_item_units
            WHERE stock_item_id = ? AND LOWER(status) = 'available'
          ),
          status = CASE
            WHEN (
              SELECT COUNT(*)
              FROM stock_item_units
              WHERE stock_item_id = ? AND LOWER(status) = 'available'
            ) > 0 THEN ?
            ELSE ?
          END,
          updated_at = ?
        WHERE id = ?
        ''',
        [
          extra,
          stockItemId,
          stockItemId,
          StockStatus.available.label,
          StockStatus.transferred.label,
          DateTime.now().millisecondsSinceEpoch,
          stockItemId,
        ],
      );
    }
  }

  void _validateForm(StockTransferForm form, List<StockTransferUnit> units) {
    if (units.isEmpty) throw ArgumentError('Select at least one stock unit.');
    if (form.fromLocation.trim().length < 2) {
      throw ArgumentError('From location is required.');
    }
    if (form.toLocation.trim().length < 2) {
      throw ArgumentError('To location is required.');
    }
    if (form.fromLocation.trim().toLowerCase() ==
        form.toLocation.trim().toLowerCase()) {
      throw ArgumentError('From and To locations cannot be the same.');
    }
    if (form.transferType.trim().isEmpty) {
      throw ArgumentError('Transfer type is required.');
    }
    if (form.authorizedBy.trim().length < 2) {
      throw ArgumentError('Authorized by is required.');
    }
  }

  StockTransferUnit _mapUnit(drift.QueryRow row) {
    return StockTransferUnit(
      pieces: _readInt(row, 'piece_count'),
      id: _readInt(row, 'id'),
      stockItemId: _readInt(row, 'stock_item_id'),
      unitCode: _readString(row, 'unit_code'),
      batchCode: _readString(row, 'batch_code'),
      metalType: _readString(row, 'metal_type'),
      itemType: _readString(row, 'item_type'),
      itemName: _readString(row, 'item_name'),
      huid: _readString(row, 'huid'),
      supplierName: _readString(row, 'supplier_name'),
      currentLocation: _readString(row, 'current_location'),
      grossWeight: _readDouble(row, 'gross_weight'),
      netWeight: _readDouble(row, 'net_weight'),
      fineWeight: _readDouble(row, 'fine_weight'),
      purityPercent: _readDouble(row, 'purity_percent'),
      unitCost: _readDouble(row, 'unit_cost'),
    );
  }

  StockTransferRecord _mapTransfer(drift.QueryRow row) {
    return StockTransferRecord(
      id: _readInt(row, 'id'),
      transferNo: _readString(row, 'transfer_no'),
      fromLocation: _readString(row, 'from_location'),
      toLocation: _readString(row, 'to_location'),
      transferType: _readString(row, 'transfer_type'),
      status: _readString(row, 'status'),
      carrierName: _readString(row, 'carrier_name'),
      authorizedBy: _readString(row, 'authorized_by'),
      notes: _readString(row, 'notes'),
      totalUnits: _readInt(row, 'total_units'),
      totalGrossWeight: _readDouble(row, 'total_gross_weight'),
      totalNetWeight: _readDouble(row, 'total_net_weight'),
      totalFineWeight: _readDouble(row, 'total_fine_weight'),
      createdAt: _readDate(row, 'created_at') ?? DateTime(1970),
      expectedDate: _readDate(row, 'expected_date'),
      receivedAt: _readDate(row, 'received_at'),
      cancelledAt: _readDate(row, 'cancelled_at'),
    );
  }

  StockTransferLine _mapLine(drift.QueryRow row) {
    return StockTransferLine(
      id: _readInt(row, 'id'),
      pieces: row.readNullable<int>('piece_count') ??
          _readInt(row, 'legacy_pieces'),
      transferId: _readInt(row, 'transfer_id'),
      stockUnitId: _readInt(row, 'stock_unit_id'),
      stockItemId: _readInt(row, 'stock_item_id'),
      unitCode: _readString(row, 'unit_code'),
      huid: _readString(row, 'huid'),
      itemName: _readString(row, 'item_name'),
      metalType: _readString(row, 'metal_type'),
      grossWeight: _readDouble(row, 'gross_weight'),
      netWeight: _readDouble(row, 'net_weight'),
      fineWeight: _readDouble(row, 'fine_weight'),
      unitCost: _readDouble(row, 'unit_cost'),
    );
  }

  StockTransferUnit _unitFromLine(
    StockTransferLine line,
    String currentLocation,
  ) {
    return StockTransferUnit(
      pieces: line.pieces,
      id: line.stockUnitId,
      stockItemId: line.stockItemId,
      unitCode: line.unitCode,
      batchCode: '',
      metalType: line.metalType,
      itemType: '',
      itemName: line.itemName,
      huid: line.huid,
      supplierName: '',
      currentLocation: currentLocation,
      grossWeight: line.grossWeight,
      netWeight: line.netWeight,
      fineWeight: line.fineWeight,
      purityPercent: 0,
      unitCost: line.unitCost,
    );
  }

  int _dateVariable(DateTime? value) {
    return value?.millisecondsSinceEpoch ?? 0;
  }

  int _readInt(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toInt() : 0;
  }

  double _readDouble(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toDouble() : 0;
  }

  String _readString(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is String ? value.trim() : '';
  }

  DateTime? _readDate(drift.QueryRow row, String column) {
    final value = row.data[column];
    if (value is DateTime) return value;
    if (value is int && value > 0) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }
}
