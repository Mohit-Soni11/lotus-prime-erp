part of 'market_refill_report_repository.dart';

extension _MarketRefillReportCheckoutHistory on MarketRefillReportRepository {
  Future<String> _nextCheckoutNo(DateTime now) async {
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final row = await _db.customSelect(
      '''
      SELECT COUNT(*) AS count
      FROM market_refill_checkout_history
      WHERE checked_out_at >= ? AND checked_out_at < ?
      ''',
      variables: [
        drift.Variable<int>(dayStart.millisecondsSinceEpoch),
        drift.Variable<int>(dayEnd.millisecondsSinceEpoch),
      ],
    ).getSingle();
    final sequence = _readInt(row, 'count') + 1;
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return 'MPL-$y$m$d-${sequence.toString().padLeft(3, '0')}';
  }

  Future<int> _lastInsertId() async {
    final row =
        await _db.customSelect('SELECT last_insert_rowid() AS id').getSingle();
    return _readInt(row, 'id');
  }

  Future<void> _insertCheckoutLine({
    required int checkoutId,
    required MarketRefillItemRow row,
  }) {
    return _db.customStatement(
      '''
      INSERT INTO market_refill_checkout_lines (
        checkout_id,
        row_key,
        metal,
        grade_label,
        company_name,
        item_type,
        unit_label,
        sold_quantity,
        bought_quantity,
        is_checked,
        sold_net_weight,
        last_sold_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        checkoutId,
        row.rowKey,
        row.metal,
        row.gradeLabel,
        row.companyLabel,
        row.title,
        row.unitLabel,
        row.soldQuantity,
        row.boughtQuantity,
        row.purchaseDone ? 1 : 0,
        row.soldNetWeight,
        row.lastSoldAt?.millisecondsSinceEpoch,
      ],
    );
  }

  MarketRefillCheckoutRecord _mapCheckoutRecord(drift.QueryRow row) {
    return MarketRefillCheckoutRecord(
      id: _readInt(row, 'id'),
      checkoutNo: _readString(row, 'checkout_no'),
      checkedOutAt: _readDate(row, 'checked_out_at') ?? DateTime(2000),
      soldQuantity: _readInt(row, 'sold_quantity'),
      itemGroups: _readInt(row, 'item_groups'),
      metalGroups: _readInt(row, 'metal_groups'),
      soldNetWeight: _readDouble(row, 'sold_net_weight'),
    );
  }

  String _rowKey(drift.QueryRow row) {
    final metal = _readString(row, 'metal').toLowerCase();
    final grade = _readString(row, 'grade_label').toLowerCase();
    final company = _readString(row, 'company_name').toLowerCase();
    final itemType = _readString(row, 'item_type').toLowerCase();
    final quantityMode = _readString(row, 'quantity_mode').toLowerCase();
    return '$metal|$grade|$company|$itemType|${_unitLabel(quantityMode, itemType)}';
  }

  String _itemRowKey({
    required String metal,
    required String gradeLabel,
    required String companyName,
    required String itemType,
    required String unitLabel,
  }) {
    String normalize(String value) => value.trim().toLowerCase();
    return [
      normalize(metal),
      normalize(gradeLabel),
      normalize(companyName),
      normalize(itemType),
      normalize(unitLabel),
    ].join('|');
  }

  String _unitLabel(String quantityMode, String itemType) {
    final mode = quantityMode.trim().toLowerCase();
    final item = itemType.trim().toLowerCase();
    if (mode.contains('packet') || mode == 'pack') return 'packet';
    if (mode.contains('set')) return 'set';
    if (mode.contains('pair')) return 'pair';
    if (mode.contains('bulk')) return 'bulk';
    if (mode.contains('lot')) return 'bulk';
    if (mode.isNotEmpty) return 'pcs';
    if (item.contains('payal') ||
        item.contains('bichhiya') ||
        item.contains('bali') ||
        item.contains('jhumka') ||
        item.contains('earring') ||
        item.contains('tops')) {
      return 'pair';
    }
    return 'pcs';
  }

  Future<void> _ensureSchema() async {
    await _db.ensureMarketRefillReportSchema();
    await _purgeExpiredCheckoutHistory();
  }

  Future<void> _purgeExpiredCheckoutHistory() async {
    final cutoff = DateTime.now()
        .subtract(MarketRefillReportRepository._checkoutHistoryRetention)
        .millisecondsSinceEpoch;
    final rows = await _db.customSelect(
      '''
      SELECT id
      FROM market_refill_checkout_history
      WHERE checked_out_at < ?
      ''',
      variables: [drift.Variable<int>(cutoff)],
    ).get();
    final ids = rows
        .map((row) => _readInt(row, 'id'))
        .where((id) => id > 0)
        .toList(growable: false);
    if (ids.isEmpty) return;

    final placeholders = List.filled(ids.length, '?').join(', ');
    await _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM market_refill_checkout_lines WHERE checkout_id IN ($placeholders)',
        ids,
      );
      await _db.customStatement(
        'DELETE FROM market_refill_checkout_history WHERE id IN ($placeholders)',
        ids,
      );
    });
  }

  Future<DateTime?> _loadLastClearedAt() async {
    final row = await _db
        .customSelect(
          'SELECT cleared_until FROM market_refill_report_state WHERE id = 1',
        )
        .getSingleOrNull();
    if (row == null) return null;
    final value = row.data['cleared_until'];
    if (value is! num || value <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }

  String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('\n') ||
        escaped.contains('"')) {
      return '"$escaped"';
    }
    return escaped;
  }

  int _readInt(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toInt() : 0;
  }

  int _readIntOrZero(drift.QueryRow? row, String column) {
    if (row == null) return 0;
    return _readInt(row, column);
  }

  double _readDouble(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is num ? value.toDouble() : 0;
  }

  double _readDoubleOrZero(drift.QueryRow? row, String column) {
    if (row == null) return 0;
    return _readDouble(row, column);
  }

  String _readString(drift.QueryRow row, String column) {
    final value = row.data[column];
    return value is String ? value.trim() : '';
  }

  List<String> _readCsv(drift.QueryRow row, String column) {
    final value = row.data[column];
    if (value is! String || value.trim().isEmpty) return const [];
    final seen = <String>{};
    final values = <String>[];
    for (final part in value.split(',')) {
      final clean = part.trim();
      if (clean.isEmpty || !seen.add(clean.toLowerCase())) continue;
      values.add(clean);
    }
    return values;
  }

  DateTime? _readDate(drift.QueryRow row, String column) {
    final value = row.data[column];
    if (value is DateTime) return value;
    if (value is int && value > 0) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  int _positiveInt(int value) => value < 0 ? 0 : value;

  double _positiveDouble(double value) => value < 0 ? 0 : value;

  String _sortGroup(MarketRefillItemRow row) {
    if (row.metal.toLowerCase() == 'silver') return row.companyLabel;
    return row.gradeLabel;
  }

  String _titleCase(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'General';
    return text.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      if (word.length == 1) return word.toUpperCase();
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
}
