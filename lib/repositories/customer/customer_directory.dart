import 'dart:convert';
import 'package:drift/drift.dart';
import '../../database/db/app_database.dart';
import '../../features/customer/category/data/customer_category_repository.dart';
import '../../features/customer/category/domain/customer_category_score.dart';
import '../../models/customer/customer_enums/customer_list_enums.dart';
import '../../models/customer/customer_list/customer_list_ui_model.dart';
import 'customer_list_activity_loader.dart';

/// A directory refresh computes whole-shop totals once. Pages read full
/// customer records and the latest activity only for the requested IDs.
class CustomerDirectory {
  static const pageSize = 40;
  CustomerDirectory.local(List<CustomerListItemModel> items)
      : localRows = items,
        stats = CustomerListStatsModel.fromCustomers(items),
        _db = null,
        _scores = const {};
  CustomerDirectory._(this._db, this._scores, this.stats) : localRows = null;

  final List<CustomerListItemModel>? localRows;
  final CustomerListStatsModel stats;
  final AppDatabase? _db;
  final Map<int, CustomerCategoryScore> _scores;
  late final _elite = jsonEncode(_ids(CustomerType.elite));
  late final _alert = jsonEncode(_ids(CustomerType.alert));
  List<int> _ids(CustomerType type) => [
        for (final e in _scores.entries)
          if (e.value.category == type) e.key
      ];

  static Future<CustomerDirectory> open(AppDatabase db) async {
    final scores = await CustomerCategoryRepository(db).directoryScores();
    final now = DateTime.now();
    final summary = await db.customSelect('''
      $_activity
      SELECT COUNT(*) AS n,
        COUNT(CASE WHEN last_at> ?1 OR advances>0 OR loans>0 OR dues>0.005 THEN 1 END) AS active,
        COUNT(CASE WHEN created_at>=?2 AND created_at<?3 THEN 1 END) AS today,
        COUNT(CASE WHEN created_at>=?4 AND created_at<?5 THEN 1 END) AS month,
        COUNT(CASE WHEN dues>0.005 THEN 1 END) AS owing,
        SUM(invoices) AS invoices,SUM(advances) AS advances,SUM(loans) AS loans,
        SUM(sales) AS sales,SUM(dues) AS dues
      FROM directory
    ''', variables: [
      Variable.withDateTime(now.subtract(const Duration(days: 91))),
      Variable.withDateTime(DateTime(now.year, now.month, now.day)),
      Variable.withDateTime(DateTime(now.year, now.month, now.day + 1)),
      Variable.withDateTime(DateTime(now.year, now.month)),
      Variable.withDateTime(DateTime(now.year, now.month + 1)),
    ]).getSingle();
    int count(String name) => summary.readNullable<int>(name) ?? 0;
    return CustomerDirectory._(
        db,
        scores,
        CustomerListStatsModel(
          totalCount: count('n'),
          activeCount: count('active'),
          todayCount: count('today'),
          monthCount: count('month'),
          vipCount: scores.values
              .where((s) => s.category == CustomerType.elite)
              .length,
          dueCustomerCount: count('owing'),
          totalBillCount: count('invoices'),
          activeAdvanceCount: count('advances'),
          activeGirviCount: count('loans'),
          totalInvoiceValue: summary.readNullable<double>('sales') ?? 0,
          totalDueAmount: summary.readNullable<double>('dues') ?? 0,
        ));
  }

  static List<CustomerListItemModel> selectLocal(
    List<CustomerListItemModel> rows, {
    CustomerFilter filter = CustomerFilter.all,
    CustomerSort sort = CustomerSort.newest,
    String query = '',
  }) {
    final term = query.trim().toLowerCase();
    final results = rows.where((row) {
      if (filter == CustomerFilter.today) {
        if (!row.hasActivityToday) return false;
      } else if (filter != CustomerFilter.all && row.type.name != filter.name) {
        return false;
      }
      return term.isEmpty ||
          [
            row.name,
            row.mobile,
            row.addressLine1,
            row.addressLine2,
            row.city,
            row.state,
            row.pincode,
            row.type.value,
            row.type.displayLabel
          ].any((value) => value.toLowerCase().contains(term));
    }).toList();
    results.sort((a, b) {
      final order = switch (sort) {
        CustomerSort.nameAsc => a.name.compareTo(b.name),
        CustomerSort.nameDesc => b.name.compareTo(a.name),
        CustomerSort.oldest => a.lastActivityAt.compareTo(b.lastActivityAt),
        CustomerSort.mostBills when a.billCount != b.billCount =>
          b.billCount.compareTo(a.billCount),
        _ => b.lastActivityAt.compareTo(a.lastActivityAt),
      };
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return results;
  }

  Future<({List<CustomerListItemModel> items, bool more})> page({
    CustomerFilter filter = CustomerFilter.all,
    CustomerSort sort = CustomerSort.newest,
    String query = '',
    int offset = 0,
  }) async {
    if (offset < 0) throw RangeError.value(offset, 'offset');
    if (localRows case final rows?) {
      final results =
          selectLocal(rows, filter: filter, sort: sort, query: query);
      return (
        items: results.skip(offset).take(pageSize).toList(),
        more: results.length > offset + pageSize
      );
    }
    final db = _db!;
    final term = query.trim().toLowerCase();
    final order = switch (sort) {
      CustomerSort.nameAsc => 'name ASC',
      CustomerSort.nameDesc => 'name DESC',
      CustomerSort.newest => 'last_at DESC',
      CustomerSort.oldest => 'last_at ASC',
      CustomerSort.mostBills => 'invoices DESC,last_at DESC',
    };
    final now = DateTime.now();
    final classified =
        filter != CustomerFilter.all && filter != CustomerFilter.today ||
            term.isNotEmpty &&
                CustomerType.values
                    .any((t) => t.value.toLowerCase().contains(term));
    final variables = <Variable>[];
    final tier = classified
        ? '''CASE
        WHEN d.id IN (SELECT value FROM json_each(?)) THEN 'elite'
        WHEN d.id IN (SELECT value FROM json_each(?)) THEN 'alert'
        ELSE 'standard' END'''
        : "''";
    if (classified) {
      variables
          .addAll([Variable.withString(_elite), Variable.withString(_alert)]);
    }
    final where = <String>[];
    if (filter == CustomerFilter.today) {
      where.add('last_at>=? AND last_at<?');
      variables.addAll([
        Variable.withDateTime(DateTime(now.year, now.month, now.day)),
        Variable.withDateTime(DateTime(now.year, now.month, now.day + 1))
      ]);
    } else if (filter != CustomerFilter.all) {
      where.add('tier=?');
      variables.add(Variable.withString(filter.name));
    }
    if (term.isNotEmpty) {
      final fields = [
        'name',
        "CASE WHEN upper(trim(mobile)) LIKE 'WALKIN-%' THEN '' ELSE mobile END",
        'address_line1',
        'address_line2',
        'city',
        'state',
        'pincode',
        if (classified) 'tier'
      ];
      final matches = fields.map((f) => 'instr(lower($f),?)>0').join(' OR ');
      where.add('($matches)');
      variables.addAll(List.filled(fields.length, Variable.withString(term)));
    }
    final ids = await db.customSelect('''
      $_activity
      SELECT id FROM (
        SELECT d.*, $tier AS tier FROM directory d
      ) ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY $order,id ASC LIMIT ? OFFSET ?
    ''', variables: [
      ...variables,
      Variable.withInt(pageSize + 1),
      Variable.withInt(offset)
    ]).get();
    final ordered =
        ids.take(pageSize).map((row) => row.read<int>('id')).toList();
    if (ordered.isEmpty) return (items: <CustomerListItemModel>[], more: false);
    final rows =
        await (db.select(db.customers)..where((c) => c.id.isIn(ordered))).get();
    final models = await CustomerListActivityLoader(db).load(rows, {
      for (final id in ordered)
        id: _scores[id] ?? CustomerCategoryRepository.baseline,
    });
    final byId = {for (final model in models) model.id: model};
    return (
      items: [
        for (final id in ordered)
          if (byId[id] case final item?) item
      ],
      more: ids.length > pageSize
    );
  }
}

const _activity = '''
WITH sales_summary AS (
  SELECT customer_id, MAX(COALESCE(updated_at,bill_date)) AS at_bill,
    SUM(posted) AS invoices, SUM(posted*final_amount) AS sales,
    SUM(posted*due) AS dues
  FROM (
    SELECT customer_id,updated_at,bill_date,final_amount,
      CASE WHEN UPPER(TRIM(status)) IN ('CANCELLED','VOID') THEN 0 ELSE 1 END posted,
      CASE WHEN UPPER(TRIM(payment_status)) IN ('PAID','SETTLED','COMPLETE','COMPLETED') THEN 0.0
        WHEN due_amount>0.005 OR UPPER(TRIM(payment_status)) IN ('PARTIAL','DUE','UNPAID') THEN MAX(due_amount,0.0)
        ELSE MAX(final_amount-paid_amount,0.0) END due
    FROM bills WHERE customer_id IS NOT NULL
  ) GROUP BY customer_id
), orders AS (
  SELECT customer_id,MAX(MAX(COALESCE(updated_at,0),COALESCE(delivery_date,0),created_at)) AS at_order,
         SUM(UPPER(TRIM(status)) IN ('PENDING','READY')) AS advances
  FROM sales_orders GROUP BY customer_id
), girvi AS (
  SELECT customer_id,MAX(MAX(COALESCE(updated_at,0),COALESCE(release_date,0),
    COALESCE(last_interest_paid_date,0),start_date)) AS at_loan,
    SUM(UPPER(TRIM(status)) NOT IN ('RELEASED','AUCTIONED')) AS loans
  FROM girvi_loans GROUP BY customer_id
), directory AS (
  SELECT c.id,c.name,c.mobile,c.address_line1,c.address_line2,c.city,c.state,c.pincode,c.created_at,
    MAX(COALESCE(c.updated_at,c.created_at),COALESCE(at_bill,0),COALESCE(at_order,0),COALESCE(at_loan,0)) AS last_at,
    COALESCE(invoices,0) invoices, COALESCE(sales,0.0) sales,COALESCE(dues,0.0) dues,
    COALESCE(advances,0) advances,COALESCE(loans,0) loans
  FROM customers c LEFT JOIN sales_summary b ON c.id=b.customer_id
    LEFT JOIN orders o ON c.id=o.customer_id LEFT JOIN girvi g ON c.id=g.customer_id
)
''';
