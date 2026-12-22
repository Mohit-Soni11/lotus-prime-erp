import 'dart:isolate';
import '../../../../core/domain/rupee_precision.dart';
import 'package:sqlite3/sqlite3.dart';
import '../../../invoice_center/data/invoice_due_sql.dart';

part 'backup_customer_links.dart';

typedef FolderPage = ({List<Map<String, Object?>> rows, bool more});

/// Logical folders reference the verified SQLite snapshot. No duplicate customer
/// files are written to Drive or to the live business directory.
class BackupFolderCatalog {
  const BackupFolderCatalog(this.database);
  final String database;
  static const pageSize = 30;
  static const due = 'current_invoice_dues';

  static String title(String value) => value
      .split('_')
      .map((s) => s.isEmpty ? '' : s[0].toUpperCase() + s.substring(1))
      .join(' ');

  static String _module(String t) {
    if (t == 'customers') return 'Customers';
    if (t.contains('settings') || t.startsWith('shop_')) {
      return 'Business settings';
    }
    if (t.startsWith('girvi_') || t == 'loans' || t.contains('_girvi_')) {
      return 'Girvi';
    }
    if (t.startsWith('stock_') || t.startsWith('low_stock')) return 'Stock';
    if (t.startsWith('gold_')) return 'Gold receipts';
    if (t == 'sales_orders' ||
        t.startsWith('booking_') ||
        t == 'order_advances') {
      return 'Advance & bookings';
    }
    if (t == due || t.contains('due_') || t.contains('refund')) {
      return 'Dues & refunds';
    }
    if (t.startsWith('bill') || t.startsWith('sales_bill')) {
      return 'Sales & invoices';
    }
    if (t.startsWith('purchase') || t == 'suppliers') {
      return 'Purchases & suppliers';
    }
    if (t.startsWith('return')) return 'Returns';
    if (t.startsWith('bank_') || t.startsWith('cash_')) return 'Cash & bank';
    if (t.startsWith('tax_') || t.startsWith('gst_')) return 'GST';
    if (t.contains('rate')) return 'Rates';
    if (t.contains('day_') || t.startsWith('finance_')) {
      return 'Day book & closures';
    }
    return 'Other records';
  }

  T _read<T>(T Function(Database, Map<String, Set<String>>) query) {
    final db = sqlite3.open(database, mode: OpenMode.readOnly);
    try {
      db.execute('PRAGMA trusted_schema=OFF');
      db.execute('PRAGMA query_only=ON');
      final schema = <String, Set<String>>{};
      for (final row in db.select(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT GLOB 'sqlite_*' ORDER BY name")) {
        final name = row['name'] as String;
        if (!RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$').hasMatch(name)) continue;
        schema[name] = db
            .select('PRAGMA table_info("$name")')
            .map((c) => c['name'] as String)
            .toSet();
      }
      return query(db, schema);
    } finally {
      db.dispose();
    }
  }

  static bool _supportsDues(Map<String, Set<String>> schema) =>
      schema['bills']?.containsAll({
        'status',
        'payment_status',
        'due_amount',
        'final_amount',
        'paid_amount'
      }) ==
      true;

  Future<Map<String, List<String>>> folders({int? customer}) =>
      Isolate.run(() => _read((db, schema) {
            final result = <String, List<String>>{};
            for (final table in [
              ...schema.keys,
              if (_supportsDues(schema)) due
            ]) {
              if (customer != null &&
                  _customerLink(table == due ? 'bills' : table, schema) ==
                      null) {
                continue;
              }
              result.putIfAbsent(_module(table), () => []).add(table);
            }
            return result;
          }));

  Future<FolderPage> page(String table,
          {int? customer, int offset = 0, String search = ''}) =>
      Isolate.run(() => _read((db, schema) {
            final isDue = table == due;
            final source = isDue ? 'bills' : table;
            final fields = schema[source];
            if (fields == null ||
                offset < 0 ||
                isDue && !_supportsDues(schema)) {
              throw const FormatException('Unknown backup folder');
            }
            final filters = <String>[];
            final args = <Object?>[];
            if (customer != null) {
              final link = _customerLink(source, schema);
              if (link == null) {
                throw const FormatException(
                    'This record has no customer link.');
              }
              filters.add('($link)');
              args.add(customer);
            }
            if (isDue) {
              filters.add(
                  "UPPER(TRIM(b.status)) IN ('ACTIVE','PARTIALLY_RETURNED','RETURNED') AND ($invoiceDueExpression)>${RupeePrecision.tolerance}");
            }
            final lookup = fields.where((f) => const {
                  'id',
                  'name',
                  'first_name',
                  'last_name',
                  'mobile',
                  'company_name',
                  'customer_name',
                  'bill_no',
                  'ticket_no',
                  'voucher_no',
                  'order_no',
                  'sku',
                  'item_name',
                  'unit_code',
                  'receipt_no',
                  'party_name',
                  'huid',
                  'txn_id'
                }.contains(f));
            if (search.trim().isNotEmpty) {
              final searchable = lookup.isEmpty ? fields.take(8) : lookup;
              args.add(search.trim());
              final matches = searchable
                  .where((f) => RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$').hasMatch(f))
                  .map((f) =>
                      'instr(lower(CAST(b."$f" AS TEXT)),lower(?${args.length}))>0');
              filters.add('(${matches.join(" OR ")})');
            }
            final where =
                filters.isEmpty ? '' : ' WHERE ${filters.join(' AND ')}';
            final order = table == 'customers' && fields.contains('name')
                ? 'b.name COLLATE NOCASE, b.id'
                : fields.contains('id')
                    ? 'b.id DESC'
                    : '1';
            final select =
                isDue ? 'b.*,($invoiceDueExpression) AS current_due' : 'b.*';
            final data = db.select(
                'SELECT $select FROM "$source" b$where ORDER BY $order LIMIT ? OFFSET ?',
                [...args, pageSize + 1, offset]);
            return (
              rows: data
                  .take(pageSize)
                  .map((r) => <String, Object?>{
                        for (final entry in r.entries)
                          if (entry.value != null &&
                              entry.value != '' &&
                              entry.value is! List &&
                              !RegExp('password|token|secret|credential',
                                      caseSensitive: false)
                                  .hasMatch(entry.key))
                            entry.key: entry.value
                      })
                  .toList(),
              more: data.length > pageSize
            );
          }));
}
