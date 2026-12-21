import 'package:drift/drift.dart';

import '../../config/app_config.dart';
import '../../constants/enums.dart';
import '../../database/db/app_database.dart';
import '../../models/dashboard/search_result.dart';

typedef _Hit = ({bool exact, SearchResult result});

/// Reads only the display fields needed by the dashboard.
final class WorkspaceRecordSearch {
  const WorkspaceRecordSearch(this._db);

  final AppDatabase _db;

  Future<List<SearchResult>> find(String query, SearchScope scope,
      {required int limit}) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty || limit <= 0) return const [];
    final all = scope == SearchScope.all;
    final mobile = scope == SearchScope.mobile;
    final groups = await Future.wait([
      if (all || mobile || scope == SearchScope.customer)
        _customers(term, limit, mobileOnly: mobile),
      if (all || scope == SearchScope.invoice) _invoices(term, limit),
      if (all || scope == SearchScope.loan) _tickets(term, limit),
      if (all || mobile || scope == SearchScope.supplier)
        _suppliers(term, limit, mobileOnly: mobile),
    ]);
    return _rank(groups).take(limit).toList(growable: false);
  }

  // Give exact identifiers priority, then rotate through matching directories.
  Iterable<SearchResult> _rank(List<List<_Hit>> groups) sync* {
    for (final exact in [true, false]) {
      final iterators = [
        for (final group in groups)
          group.where((hit) => hit.exact == exact).iterator
      ];
      while (iterators.isNotEmpty) {
        iterators.removeWhere((it) => !it.moveNext());
        for (final it in iterators) {
          yield it.current.result;
        }
      }
    }
  }

  // SQLite instr treats % and _ in bill numbers as literal characters.
  Expression<bool> _contains(Expression<String> field, String term) =>
      FunctionCallExpression<int>(
              'instr', [field.lower(), Variable.withString(term)])
          .isBiggerThanValue(0);

  Future<List<_Hit>> _customers(String term, int limit,
      {required bool mobileOnly}) {
    final c = _db.customers;
    final mobile = _contains(c.mobile, term);
    final exact = mobileOnly
        ? c.mobile.equals(term)
        : c.mobile.equals(term) | c.name.lower().equals(term);
    return (_db.selectOnly(c)
          ..addColumns([c.id, c.name, c.mobile, exact])
          ..where(mobileOnly ? mobile : mobile | _contains(c.name, term))
          ..orderBy([
            OrderingTerm.desc(exact),
            OrderingTerm.asc(c.name),
            OrderingTerm.asc(c.id)
          ])
          ..limit(limit))
        .map((row) => (
              exact: row.read(exact)!,
              result: SearchResult(
                  id: row.read(c.id).toString(),
                  title: row.read(c.name)!,
                  subtitle: row.read(c.mobile)!,
                  type: 'Customer')
            ))
        .get();
  }

  Future<List<_Hit>> _suppliers(String term, int limit,
      {required bool mobileOnly}) {
    final s = _db.suppliers;
    final mobile = _contains(s.mobile, term);
    final exact = mobileOnly
        ? s.mobile.equals(term)
        : s.mobile.equals(term) | s.businessName.lower().equals(term);
    return (_db.selectOnly(s)
          ..addColumns([s.id, s.businessName, s.mobile, exact])
          ..where(
              mobileOnly ? mobile : mobile | _contains(s.businessName, term))
          ..orderBy([
            OrderingTerm.desc(exact),
            OrderingTerm.asc(s.businessName),
            OrderingTerm.asc(s.id)
          ])
          ..limit(limit))
        .map((row) => (
              exact: row.read(exact)!,
              result: SearchResult(
                  id: row.read(s.id).toString(),
                  title: row.read(s.businessName)!,
                  subtitle: row.read(s.mobile)!,
                  type: 'Supplier')
            ))
        .get();
  }

  Future<List<_Hit>> _invoices(String term, int limit) {
    final b = _db.bills;
    final exact = b.billNo.lower().equals(term);
    return (_db.selectOnly(b)
          ..addColumns([b.id, b.billNo, b.billDate, b.finalAmount, exact])
          ..where(_contains(b.billNo, term))
          ..orderBy([
            OrderingTerm.desc(exact),
            OrderingTerm.desc(b.billDate),
            OrderingTerm.desc(b.id)
          ])
          ..limit(limit))
        .map((row) => (
              exact: row.read(exact)!,
              result: SearchResult(
                  id: row.read(b.id).toString(),
                  title: row.read(b.billNo)!,
                  invoiceDate: row.read(b.billDate)!,
                  subtitle:
                      'Amt: ${AppConfig.defaultCurrencySymbol}${row.read(b.finalAmount)!.toStringAsFixed(2)}',
                  type: 'Invoice')
            ))
        .get();
  }

  Future<List<_Hit>> _tickets(String term, int limit) {
    final t = _db.girviLoans;
    final exact = t.ticketNo.lower().equals(term);
    return (_db.selectOnly(t)
          ..addColumns(
              [t.id, t.ticketNo, t.itemDescription, t.grossWeight, exact])
          ..where(
              _contains(t.ticketNo, term) | _contains(t.itemDescription, term))
          ..orderBy([OrderingTerm.desc(exact), OrderingTerm.desc(t.id)])
          ..limit(limit))
        .map((row) => (
              exact: row.read(exact)!,
              result: SearchResult(
                  id: row.read(t.id).toString(),
                  title: row.read(t.ticketNo)!,
                  subtitle:
                      '${row.read(t.itemDescription)} (${row.read(t.grossWeight)}g)',
                  type: 'Loan')
            ))
        .get();
  }
}
