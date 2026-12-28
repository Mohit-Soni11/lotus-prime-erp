import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';
import '../../../invoice_center/data/invoice_due_sql.dart';

/// Read a consistent view, including committed pages still in the WAL.
/// The fingerprint covers every user table, even when headline totals match.
class RestoreBalances {
  const RestoreBalances(this.bills, this.totals, this.businessFingerprint,
      [this._shopFingerprint]);
  final int bills;
  final Map<String, num> totals;
  final String businessFingerprint;
  final String? _shopFingerprint;
  // Restore and billing transfer both replace the business and shop databases.
  String get fingerprint => _shopFingerprint == null
      ? businessFingerprint
      : '$businessFingerprint:$_shopFingerprint';

  // Older versions only saved the business digest in the local binding.
  bool matchesFingerprint(String? saved) =>
      saved == fingerprint || saved == businessFingerprint;

  static List<String> _tables(Database db) => db
      .select(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT GLOB 'sqlite_*' ORDER BY name")
      .map((row) => row['name'] as String)
      .toList();

  static String databaseFingerprint(String path,
      {Set<String> exclude = const {},
      bool ignoreEmptySessionClosures = false}) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      db.execute('PRAGMA trusted_schema=OFF');
      db.execute('BEGIN');
      final tables = _tables(db)..removeWhere(exclude.contains);
      // For movement only. Full restore verification still covers every table.
      if (ignoreEmptySessionClosures &&
          tables.contains('finance_session_closures') &&
          db.select('SELECT 1 FROM finance_session_closures LIMIT 1').isEmpty) {
        tables.remove('finance_session_closures');
      }
      return _fingerprint(db, tables);
    } finally {
      db.dispose();
    }
  }

  static RestoreBalances read(String path, {String? shopPath}) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      db.execute('PRAGMA trusted_schema=OFF');
      db.execute('BEGIN');
      final tables = _tables(db);
      final totals = <String, num>{};
      void measure(
          String table, String field, String label, String expression) {
        if (!tables.contains(table) ||
            !db
                .select('PRAGMA table_info("$table")')
                .any((c) => c['name'] == field)) {
          return;
        }
        totals[label] = db
                .select('SELECT $expression FROM "$table"')
                .single
                .values
                .first as num? ??
            0;
      }

      final columns = db
          .select('PRAGMA table_info(bills)')
          .map((row) => row['name'])
          .toSet();
      if (columns.containsAll(const {
        'status',
        'payment_status',
        'due_amount',
        'final_amount',
        'paid_amount'
      })) {
        totals['Invoice dues (₹)'] =
            db.select(invoiceDueSummarySql).single['due_amount'] as num;
      }
      measure('stock_item_units', 'status', 'Available tags',
          "COUNT(CASE WHEN UPPER(status)='AVAILABLE' THEN 1 END)");
      measure('girvi_loans', 'status', 'Active girvi',
          "COUNT(CASE WHEN UPPER(status)='ACTIVE' THEN 1 END)");
      measure('sales_orders', 'status', 'Pending orders',
          "COUNT(CASE WHEN UPPER(status)='PENDING' THEN 1 END)");
      measure('order_advances', 'amount_paid', 'Advance receipts', 'COUNT(*)');
      measure('cash_transactions', 'id', 'Cash entries', 'COUNT(*)');
      measure('bank_transactions', 'id', 'Bank entries', 'COUNT(*)');
      return RestoreBalances(
          db.select('SELECT COUNT(*) FROM bills').single.values.first as int,
          totals,
          _fingerprint(db, tables),
          shopPath == null ? null : databaseFingerprint(shopPath));
    } finally {
      db.dispose();
    }
  }

  static String _fingerprint(Database db, List<String> tables) {
    final result = _DigestSink();
    final input = sha256.startChunkedConversion(result);
    void add(Object value) => input.add(utf8.encode('${jsonEncode(value)}\n'));
    for (final table in tables) {
      final escaped = table.replaceAll('"', '""');
      add(table);
      final statement = db.prepare('SELECT * FROM "$escaped" NOT INDEXED');
      try {
        final cursor = statement.selectCursor();
        while (cursor.moveNext()) {
          add([
            for (final v in cursor.current.values)
              if (v is Uint8List) {'blob': base64Encode(v)} else v
          ]);
        }
      } finally {
        statement.dispose();
      }
    }
    input.close();
    return result.digest.toString();
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest digest;
  @override
  void add(Digest data) => digest = data;
  @override
  void close() {}
}
