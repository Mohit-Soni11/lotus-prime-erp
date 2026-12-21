import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/enums.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/dashboard/workspace_record_search.dart';

void main() {
  late AppDatabase db;
  late WorkspaceRecordSearch search;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    search = WorkspaceRecordSearch(db);
  });
  tearDown(() => db.close());

  test('busy directories cannot crowd out other matching record types',
      () async {
    for (var i = 0; i < 8; i++) {
      await db.into(db.customers).insert(
          CustomersCompanion.insert(name: 'Lotus $i', mobile: '911111110$i'));
      await db.into(db.bills).insert(BillsCompanion.insert(billNo: 'LOTUS/$i'));
    }
    final customer = await (db.select(db.customers)..limit(1)).getSingle();
    await db.into(db.girviLoans).insert(GirviLoansCompanion.insert(
        ticketNo: 'LOTUS', customerId: customer.id, itemDescription: 'Chain'));
    await db.into(db.suppliers).insert(SuppliersCompanion.insert(
        businessName: 'Lotus Gold', mobile: '9222222222'));

    final top = await search.find('  lotus ', SearchScope.all, limit: 4);
    expect(top.map((item) => item.type),
        ['Loan', 'Customer', 'Invoice', 'Supplier']);
    expect((await search.find('lotus', SearchScope.all, limit: 1)).single.title,
        'LOTUS');
    expect(await search.find('lotus', SearchScope.invoice, limit: 7),
        hasLength(7));
    expect(await search.find('lotus', SearchScope.all, limit: 0), isEmpty);
    expect(await search.find('  ', SearchScope.all, limit: 5), isEmpty);
  });

  test('supplier and mobile filters keep directory identities separate',
      () async {
    await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'Acme', mobile: '9888888888'));
    final supplier = await db.into(db.suppliers).insert(
        SuppliersCompanion.insert(
            businessName: 'Acme Gold', mobile: '9888888888'));
    final hit =
        (await search.find('ACME', SearchScope.supplier, limit: 10)).single;
    expect(hit.id, supplier.toString());
    expect(hit.title, 'Acme Gold');
    expect(hit.type, 'Supplier');
    expect(await search.find('acme', SearchScope.mobile, limit: 10), isEmpty);
    expect(
        (await search.find('98888', SearchScope.mobile, limit: 10))
            .map((e) => e.type),
        ['Customer', 'Supplier']);
    expect(
        (await search.find('98888', SearchScope.customer, limit: 10))
            .single
            .type,
        'Customer');
  });

  test('invoice punctuation is matched literally', () async {
    for (final bill in ['L_50%', 'LA501', 'L_501']) {
      await db.into(db.bills).insert(BillsCompanion.insert(billNo: bill));
    }
    for (final term in ['%', 'l_50%']) {
      expect((await search.find(term, SearchScope.all, limit: 10)).single.title,
          'L_50%');
    }
    expect(await search.find('_', SearchScope.all, limit: 10), hasLength(2));
  });
}
