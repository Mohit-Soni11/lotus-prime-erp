import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_transfer/stock_transfer_models.dart';
part 'stock_transfer_unit_events.dart';
part 'stock_transfer_movements.dart';

class StockTransferRepository {
  factory StockTransferRepository.standard() =>
      StockTransferRepository(AppDatabase());

  final AppDatabase _db;

  static const _pieces = """
    CASE WHEN lower(u.unit_code) LIKE '%lot%' AND trim(coalesce(u.huid,''))=''
         THEN (SELECT quantity FROM stock_items WHERE id=u.stock_item_id)
         ELSE 1 END
  """;

  StockTransferRepository(this._db);

  Future<void> ensureSchema() async {
    await _db.ensureStockTransferSchema();
  }

  Future<StockTransferSummary> loadSummary() async {
    await ensureSchema();
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));

    final available = await _db.customSelect('''
      SELECT COALESCE(SUM($_pieces),0) AS units
      FROM stock_item_units u
      WHERE LOWER(u.status) = 'available'
    ''').getSingle();

    final active = await _db.customSelect(
      '''
      SELECT
        COUNT(*) AS transfers,
        COALESCE(SUM(total_units), 0) AS units,
        COALESCE(SUM(total_net_weight), 0.0) AS net_weight
      FROM stock_transfers
      WHERE status = ?
      ''',
      variables: [drift.Variable.withString(StockTransferStatus.inTransit)],
    ).getSingle();

    final day = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN created_at >= ? AND created_at < ? THEN total_units ELSE 0 END), 0) AS transferred_today,
        COALESCE(SUM(CASE WHEN received_at >= ? AND received_at < ? THEN total_units ELSE 0 END), 0) AS received_today
      FROM stock_transfers
      ''',
      variables: [
        drift.Variable<int>(start.millisecondsSinceEpoch),
        drift.Variable<int>(end.millisecondsSinceEpoch),
        drift.Variable<int>(start.millisecondsSinceEpoch),
        drift.Variable<int>(end.millisecondsSinceEpoch),
      ],
    ).getSingle();

    return StockTransferSummary(
      availableUnits: _readInt(available, 'units'),
      inTransitTransfers: _readInt(active, 'transfers'),
      inTransitUnits: _readInt(active, 'units'),
      transferredToday: _readInt(day, 'transferred_today'),
      receivedToday: _readInt(day, 'received_today'),
      inTransitNetWeight: _readDouble(active, 'net_weight'),
    );
  }

  Future<List<StockTransferUnit>> searchAvailableUnits({
    String query = '',
    String metal = 'All',
    int limit = 80,
  }) async {
    await ensureSchema();
    final clauses = <String>["LOWER(u.status) = 'available'"];
    final variables = <drift.Variable>[];

    final cleanMetal = metal.trim();
    if (cleanMetal.isNotEmpty && cleanMetal.toLowerCase() != 'all') {
      clauses.add('LOWER(u.metal_type) = LOWER(?)');
      variables.add(drift.Variable.withString(cleanMetal));
    }

    final cleanQuery = query.trim();
    if (cleanQuery.isNotEmpty) {
      final pattern = '%${cleanQuery.toLowerCase()}%';
      clauses.add('''
        (
          LOWER(u.unit_code) LIKE ?
          OR LOWER(COALESCE(u.huid, '')) LIKE ?
          OR LOWER(u.item_name) LIKE ?
          OR LOWER(COALESCE(u.item_type, '')) LIKE ?
          OR LOWER(COALESCE(u.batch_code, '')) LIKE ?
          OR LOWER(COALESCE(u.supplier_name, '')) LIKE ?
        )
      ''');
      for (var i = 0; i < 6; i++) {
        variables.add(drift.Variable.withString(pattern));
      }
    }

    variables.add(drift.Variable.withInt(limit));
    final rows = await _db.customSelect(
      '''
      SELECT
        u.id,
        u.stock_item_id, $_pieces AS piece_count,
        COALESCE(u.unit_code, '') AS unit_code,
        COALESCE(u.batch_code, '') AS batch_code,
        COALESCE(u.metal_type, '') AS metal_type,
        COALESCE(u.item_type, '') AS item_type,
        COALESCE(u.item_name, '') AS item_name,
        COALESCE(u.huid, '') AS huid,
        COALESCE(u.supplier_name, '') AS supplier_name,
        COALESCE(u.current_location, 'Main Showroom') AS current_location,
        COALESCE(u.gross_weight, 0.0) AS gross_weight,
        COALESCE(u.net_weight, 0.0) AS net_weight,
        COALESCE(u.actual_fine_weight, 0.0) AS fine_weight,
        COALESCE(u.purity_percent, 0.0) AS purity_percent,
        COALESCE(u.unit_cost, 0.0) AS unit_cost
      FROM stock_item_units u
      WHERE ${clauses.join(' AND ')}
      ORDER BY u.updated_at DESC, u.created_at DESC, u.id DESC
      LIMIT ?
      ''',
      variables: variables,
    ).get();

    return rows.map(_mapUnit).toList(growable: false);
  }

  Future<List<StockTransferRecord>> loadRecentTransfers(
      {int limit = 20}) async {
    await ensureSchema();
    final rows = await _db.customSelect(
      '''
      SELECT *
      FROM stock_transfers
      ORDER BY created_at DESC, id DESC
      LIMIT ?
      ''',
      variables: [drift.Variable.withInt(limit)],
    ).get();
    return rows.map(_mapTransfer).toList(growable: false);
  }

  Future<List<StockTransferLine>> loadTransferLines(int transferId) async {
    await ensureSchema();
    final rows = await _db.customSelect(
      '''
      SELECT l.*, CASE WHEN lower(l.unit_code) LIKE '%lot%' AND trim(coalesce(l.huid,''))=''
        THEN (SELECT SUM(m.quantity_delta) FROM stock_movements m
          WHERE m.stock_item_id=l.stock_item_id AND m.source_type <> 'STOCK_TRANSFER')
        ELSE 1 END AS legacy_pieces
      FROM stock_transfer_lines l
      WHERE transfer_id = ?
      ORDER BY id
      ''',
      variables: [drift.Variable.withInt(transferId)],
    ).get();
    return rows.map(_mapLine).toList(growable: false);
  }

  Future<StockTransferCreated> createTransfer({
    required StockTransferForm form,
    required List<StockTransferUnit> units,
  }) async {
    await ensureSchema();
    _validateForm(form, units);

    final now = DateTime.now();
    final unitIds = units.map((unit) => unit.id).toSet().toList();
    return _db.transaction(() async {
      final freshUnits = await _loadUnitsByIds(unitIds);
      if (freshUnits.length != unitIds.length) {
        throw StateError('Some selected stock units are no longer available.');
      }
      for (final unit in freshUnits) {
        final status = await _unitStatus(unit.id);
        if (status.toLowerCase() != StockStatus.available.label.toLowerCase()) {
          throw StateError('${unit.unitCode} is already $status.');
        }
      }

      for (final unit in freshUnits) {
        if (unit.currentLocation.trim().toLowerCase() !=
            form.fromLocation.trim().toLowerCase()) {
          throw StateError(
              'Check the source location for ${unit.unitCode}. Current location is ${unit.currentLocation}.');
        }
        final selected = units.firstWhere((old) => old.id == unit.id);
        if (unit.pieces <= 0 ||
            unit.pieces != selected.pieces ||
            (unit.netWeight - selected.netWeight).abs() > 0.000001) {
          throw StateError(
              'Stock changed. Refresh the list and select the item again.');
        }
      }
      final pieces = freshUnits.fold<int>(0, (sum, u) => sum + u.pieces);
      final transferNo = await _nextTransferNo(now);
      final totalGross = freshUnits.fold<double>(
        0,
        (sum, unit) => sum + unit.grossWeight,
      );
      final totalNet = freshUnits.fold<double>(
        0,
        (sum, unit) => sum + unit.netWeight,
      );
      final totalFine = freshUnits.fold<double>(
        0,
        (sum, unit) => sum + unit.fineWeight,
      );

      await _db.customStatement(
        '''
        INSERT INTO stock_transfers (
          transfer_no,
          from_location,
          to_location,
          transfer_type,
          status,
          carrier_name,
          authorized_by,
          expected_date,
          notes,
          total_units,
          total_gross_weight,
          total_net_weight,
          total_fine_weight,
          created_at,
          updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          transferNo,
          form.fromLocation.trim(),
          form.toLocation.trim(),
          form.transferType.trim(),
          StockTransferStatus.inTransit,
          form.carrierName.trim(),
          form.authorizedBy.trim(),
          _dateVariable(form.expectedDate),
          form.notes.trim(),
          pieces,
          totalGross,
          totalNet,
          totalFine,
          now.millisecondsSinceEpoch,
          now.millisecondsSinceEpoch,
        ],
      );

      final transferId = await _lastInsertId();
      for (final unit in freshUnits) {
        await _insertTransferLine(
          transferId: transferId,
          unit: unit,
          now: now,
        );
        await _moveUnitToInTransit(
          unit: unit,
          form: form,
          transferNo: transferNo,
          now: now,
        );
      }
      await _syncStockItems(freshUnits.map((unit) => unit.stockItemId).toSet());
      return StockTransferCreated(
        transferNo: transferNo,
        unitCount: pieces,
      );
    });
  }

  Future<void> receiveTransfer({
    required StockTransferRecord transfer,
    required String receivedBy,
  }) async {
    await ensureSchema();
    final cleanReceiver = receivedBy.trim();
    if (cleanReceiver.length < 2) {
      throw ArgumentError('Receiver name is required.');
    }
    await _db.transaction(() async {
      final current = await _transferById(transfer.id);
      if (!current.isInTransit) {
        throw StateError('Only in-transit transfers can be received.');
      }
      final lines = await loadTransferLines(transfer.id);
      if (lines.isEmpty) {
        throw StateError('Transfer has no stock lines.');
      }

      final now = DateTime.now();
      final changed = await _db.customUpdate(
        '''
        UPDATE stock_transfers
        SET status = ?, received_at = ?, updated_at = ?, notes = TRIM(COALESCE(notes, '') || ?)
        WHERE id = ? AND status = ?
        ''',
        variables: [
          drift.Variable.withString(StockTransferStatus.received),
          drift.Variable.withInt(now.millisecondsSinceEpoch),
          drift.Variable.withInt(now.millisecondsSinceEpoch),
          drift.Variable.withString('\nReceived by: $cleanReceiver'),
          drift.Variable.withInt(transfer.id),
          drift.Variable.withString(StockTransferStatus.inTransit),
        ],
      );
      if (changed != 1) throw StateError('Transfer already processed.');

      for (final line in lines) {
        await _releaseTransferredUnit(
            line.stockUnitId, current.toLocation, now);
        await _insertStatusEvent(
          stockUnitId: line.stockUnitId,
          stockItemId: line.stockItemId,
          unitCode: line.unitCode,
          huid: line.huid,
          batchCode: '',
          previousStatus: StockStatus.transferred.label,
          newStatus: StockStatus.available.label,
          sourceNumber: current.transferNo,
          reason: 'Received at ${current.toLocation} by $cleanReceiver',
          now: now,
        );
        await _insertMovement(
          unit: _unitFromLine(line, current.toLocation),
          movementType: 'TRANSFER_IN',
          sourceNumber: current.transferNo,
          quantityDelta: line.pieces,
          reason: 'Received transfer at ${current.toLocation}',
          now: now,
        );
      }
      await _syncStockItems(lines.map((line) => line.stockItemId).toSet(),
          restored: lines);
    });
  }

  Future<void> cancelTransfer({
    required StockTransferRecord transfer,
    required String reason,
  }) async {
    await ensureSchema();
    final cleanReason = reason.trim();
    if (cleanReason.length < 3) {
      throw ArgumentError('Cancel reason is required.');
    }
    await _db.transaction(() async {
      final current = await _transferById(transfer.id);
      if (!current.isInTransit) {
        throw StateError('Only in-transit transfers can be cancelled.');
      }
      final lines = await loadTransferLines(transfer.id);
      if (lines.isEmpty) throw StateError('Transfer has no stock lines.');
      final now = DateTime.now();

      final changed = await _db.customUpdate(
        '''
        UPDATE stock_transfers
        SET status = ?, cancelled_at = ?, updated_at = ?, notes = TRIM(COALESCE(notes, '') || ?)
        WHERE id = ? AND status = ?
        ''',
        variables: [
          drift.Variable.withString(StockTransferStatus.cancelled),
          drift.Variable.withInt(now.millisecondsSinceEpoch),
          drift.Variable.withInt(now.millisecondsSinceEpoch),
          drift.Variable.withString('\nCancelled: $cleanReason'),
          drift.Variable.withInt(transfer.id),
          drift.Variable.withString(StockTransferStatus.inTransit),
        ],
      );
      if (changed != 1) throw StateError('Transfer already processed.');

      for (final line in lines) {
        await _releaseTransferredUnit(
            line.stockUnitId, current.fromLocation, now);
        await _insertStatusEvent(
          stockUnitId: line.stockUnitId,
          stockItemId: line.stockItemId,
          unitCode: line.unitCode,
          huid: line.huid,
          batchCode: '',
          previousStatus: StockStatus.transferred.label,
          newStatus: StockStatus.available.label,
          sourceNumber: current.transferNo,
          reason: 'Transfer cancelled: $cleanReason',
          now: now,
        );
        await _insertMovement(
          unit: _unitFromLine(line, current.fromLocation),
          movementType: 'TRANSFER_CANCEL',
          sourceNumber: current.transferNo,
          quantityDelta: line.pieces,
          reason: cleanReason,
          now: now,
        );
      }
      await _syncStockItems(lines.map((line) => line.stockItemId).toSet(),
          restored: lines);
    });
  }
}
