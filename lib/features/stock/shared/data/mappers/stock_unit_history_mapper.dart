import 'package:drift/drift.dart' show QueryRow;
import '../../domain/models/stock_search/stock_unit_history_models.dart';

StockUnitHistoryEvent mapStockUnitHistoryEvent(QueryRow row) {
  return StockUnitHistoryEvent(
    movementType: _readString(row, 'movement_type'),
    title: _readString(row, 'title'),
    sourceNumber: _readString(row, 'source_number'),
    partyName: _readString(row, 'party_name'),
    quantityDelta: _readInt(row, 'quantity_delta'),
    grossWeightDelta: _readDouble(row, 'gross_weight_delta'),
    netWeightDelta: _readDouble(row, 'net_weight_delta'),
    fineWeightDelta: _readDouble(row, 'fine_weight_delta'),
    occurredAt: _readDate(row, 'occurred_at'),
    note: _readString(row, 'note'),
  );
}

int _readInt(QueryRow row, String key) {
  return (row.data[key] as num?)?.toInt() ?? 0;
}

double _readDouble(QueryRow row, String key) {
  return (row.data[key] as num?)?.toDouble() ?? 0;
}

String _readString(QueryRow row, String key) {
  return (row.data[key] as String?)?.trim() ?? '';
}

DateTime? _readDate(QueryRow row, String key) {
  final raw = row.data[key];
  if (raw is DateTime) return raw;
  final value = (raw as num?)?.toInt();
  if (value == null || value <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(value);
}
