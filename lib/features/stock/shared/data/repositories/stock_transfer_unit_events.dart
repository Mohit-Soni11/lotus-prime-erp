part of 'stock_transfer_repository.dart';

extension _StockTransferUnitEvents on StockTransferRepository {
  Future<List<StockTransferUnit>> _loadUnitsByIds(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await _db.customSelect(
      '''
      SELECT
        id,
        stock_item_id, ${StockTransferRepository._pieces} AS piece_count,
        COALESCE(unit_code, '') AS unit_code,
        COALESCE(batch_code, '') AS batch_code,
        COALESCE(metal_type, '') AS metal_type,
        COALESCE(item_type, '') AS item_type,
        COALESCE(item_name, '') AS item_name,
        COALESCE(huid, '') AS huid,
        COALESCE(supplier_name, '') AS supplier_name,
        COALESCE(current_location, 'Main Showroom') AS current_location,
        COALESCE(gross_weight, 0.0) AS gross_weight,
        COALESCE(net_weight, 0.0) AS net_weight,
        COALESCE(actual_fine_weight, 0.0) AS fine_weight,
        COALESCE(purity_percent, 0.0) AS purity_percent,
        COALESCE(unit_cost, 0.0) AS unit_cost
      FROM stock_item_units u
      WHERE id IN ($placeholders)
      ''',
      variables: ids.map(drift.Variable.withInt).toList(),
    ).get();
    return rows.map(_mapUnit).toList(growable: false);
  }

  Future<String> _unitStatus(int unitId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(status, "") AS status FROM stock_item_units WHERE id = ?',
      variables: [drift.Variable.withInt(unitId)],
    ).getSingleOrNull();
    return (row?.data['status'] as String?)?.trim() ?? '';
  }

  Future<String> _nextTransferNo(DateTime now) async {
    final day = DateFormat('yyyyMMdd').format(now);
    final prefix = 'ST-$day-';
    final row = await _db.customSelect(
      '''
      SELECT transfer_no
      FROM stock_transfers
      WHERE transfer_no LIKE ?
      ORDER BY transfer_no DESC
      LIMIT 1
      ''',
      variables: [drift.Variable.withString('$prefix%')],
    ).getSingleOrNull();
    final last = (row?.data['transfer_no'] as String?) ?? '';
    final lastNo = int.tryParse(last.split('-').last) ?? 0;
    return '$prefix${(lastNo + 1).toString().padLeft(3, '0')}';
  }

  Future<int> _lastInsertId() async {
    final row =
        await _db.customSelect('SELECT last_insert_rowid() AS id').getSingle();
    return _readInt(row, 'id');
  }

  Future<StockTransferRecord> _transferById(int id) async {
    final row = await _db.customSelect(
      'SELECT * FROM stock_transfers WHERE id = ?',
      variables: [drift.Variable.withInt(id)],
    ).getSingleOrNull();
    if (row == null) throw StateError('Transfer record was not found.');
    return _mapTransfer(row);
  }

  Future<void> _insertTransferLine({
    required int transferId,
    required StockTransferUnit unit,
    required DateTime now,
  }) {
    return _db.customStatement(
      '''
      INSERT INTO stock_transfer_lines (
        transfer_id, piece_count,
        stock_unit_id,
        stock_item_id,
        unit_code,
        huid,
        item_name,
        metal_type,
        gross_weight,
        net_weight,
        fine_weight,
        unit_cost,
        from_status,
        to_status,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        transferId,
        unit.pieces,
        unit.id,
        unit.stockItemId,
        unit.unitCode,
        unit.huid,
        unit.itemName,
        unit.metalType,
        unit.grossWeight,
        unit.netWeight,
        unit.fineWeight,
        unit.unitCost,
        StockStatus.available.label,
        StockStatus.transferred.label,
        now.millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> _releaseTransferredUnit(
      int unitId, String location, DateTime now) async {
    final updated = await _db.customUpdate(
      'UPDATE stock_item_units SET status = ?, current_location = ?, updated_at = ? WHERE id = ? AND status = ?',
      variables: [
        drift.Variable.withString(StockStatus.available.label),
        drift.Variable.withString(location),
        drift.Variable.withInt(now.millisecondsSinceEpoch),
        drift.Variable.withInt(unitId),
        drift.Variable.withString(StockStatus.transferred.label),
      ],
    );
    if (updated != 1) throw StateError('Stock unit is no longer in transit.');
  }

  Future<void> _moveUnitToInTransit({
    required StockTransferUnit unit,
    required StockTransferForm form,
    required String transferNo,
    required DateTime now,
  }) async {
    await _db.customStatement(
      '''
      UPDATE stock_item_units
      SET status = ?, current_location = ?, updated_at = ?
      WHERE id = ? AND LOWER(status) = 'available'
      ''',
      [
        StockStatus.transferred.label,
        'In Transit: ${form.toLocation.trim()}',
        now.millisecondsSinceEpoch,
        unit.id,
      ],
    );
    await _insertStatusEvent(
      stockUnitId: unit.id,
      stockItemId: unit.stockItemId,
      unitCode: unit.unitCode,
      huid: unit.huid,
      batchCode: unit.batchCode,
      previousStatus: StockStatus.available.label,
      newStatus: StockStatus.transferred.label,
      sourceNumber: transferNo,
      reason: '${form.fromLocation.trim()} to ${form.toLocation.trim()}',
      now: now,
    );
    await _insertMovement(
      unit: unit,
      movementType: 'TRANSFER_OUT',
      sourceNumber: transferNo,
      quantityDelta: -unit.pieces,
      reason:
          '${form.transferType.trim()} transfer to ${form.toLocation.trim()}',
      now: now,
    );
  }

  Future<void> _insertStatusEvent({
    required int stockUnitId,
    required int stockItemId,
    required String unitCode,
    required String huid,
    required String batchCode,
    required String previousStatus,
    required String newStatus,
    required String sourceNumber,
    required String reason,
    required DateTime now,
  }) {
    return _db.customStatement(
      '''
      INSERT INTO stock_unit_status_events (
        stock_unit_id,
        stock_item_id,
        unit_code,
        huid,
        batch_code,
        previous_status,
        new_status,
        reason,
        source_type,
        source_number,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        stockUnitId,
        stockItemId,
        unitCode,
        huid,
        batchCode,
        previousStatus,
        newStatus,
        reason,
        'STOCK_TRANSFER',
        sourceNumber,
        now.millisecondsSinceEpoch,
      ],
    );
  }
}
