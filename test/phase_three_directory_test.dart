import 'package:flutter/material.dart';
import 'package:lotus_erp/ui/shared/directory_paging.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/notifications/data/operational_alert_repository.dart';
import 'package:lotus_erp/features/stock/shared/application/supplier_list_logic.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_enums.dart';
import 'package:lotus_erp/logic/customer/customer_list_logic.dart';
import 'package:lotus_erp/logic/dashboard/customer_card/daily_customer_stats.dart';
import 'package:lotus_erp/models/customer/customer_enums/customer_list_enums.dart';
import 'package:lotus_erp/models/customer/customer_list/customer_list_ui_model.dart';
import 'package:lotus_erp/repositories/customer/customer_list_repository.dart';
import 'package:lotus_erp/repositories/supplier/supplier_repository.dart';

void main() {
  testWidgets('scrolling near the end requests one page while busy',
      (tester) async {
    var calls = 0;
    final controller = DirectoryScrollController(
        canLoad: () => calls == 0, onLoad: () => calls++);
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: ListView.builder(
            controller: controller,
            itemExtent: 72,
            itemCount: 50,
            itemBuilder: (_, i) => Text('Row $i'))));
    controller.jumpTo(20);
    expect(calls, 0);
    controller.jumpTo(controller.position.maxScrollExtent - 5);
    controller.jumpTo(controller.position.maxScrollExtent);
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  late AppDatabase db;
  late CustomerListRepository repository;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = CustomerListRepository(db: db);
    await db.customStatement("""
      WITH RECURSIVE ids(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM ids WHERE i<93)
      INSERT INTO customers(id,name,mobile,city,address_line1,type,customer_tier)
      SELECT i,'Repeated','90000'||i,'Pune',CASE WHEN i=93 THEN '100% North_Lane' END,'Gold','Gold' FROM ids
    """);
  });
  tearDown(() => db.close());

  test(
      'all pages include equal sort keys exactly once and preserve category metadata',
      () async {
    final directory = await repository.openDirectory();
    expect(directory.localRows, isNull);
    for (final sort in CustomerSort.values) {
      final ids = <int>[];
      for (var offset = 0; offset < 93; offset += CustomerDirectory.pageSize) {
        final page = await directory.page(sort: sort, offset: offset);
        ids.addAll(page.items.map((c) => c.id));
        expect(page.more, ids.length < 93);
      }
      expect(ids, List.generate(93, (i) => i + 1));
    }
    final result = await directory.page(query: '% NORTH_');
    expect(result.items.single.id, 93);
    expect((await directory.page(query: '9000093')).items.single.id, 93);
    expect(
        (await directory.page(
                filter: CustomerFilter.standard, query: 'Standard'))
            .items
            .length,
        40);
    expect(
        (await directory.page(filter: CustomerFilter.today)).items.length, 40);
    expect((await directory.page(filter: CustomerFilter.elite)).items, isEmpty);
    expect(
        (await db
                .customSelect(
                    "SELECT COUNT(*) n FROM customers WHERE type='Gold' AND customer_tier='Gold'")
                .getSingle())
            .read<int>('n'),
        93);
  });

  test(
      'large directory counts and scores reflect every page and match detailed rows',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await db.customStatement("""
      INSERT INTO bills(customer_id,bill_no,final_amount,paid_amount,due_amount,payment_status,bill_date)
      VALUES(93,'A',500,499.99,0.01,'PARTIAL',?),(93,'B',400,400,0,'PAID',?),
            (92,'C',75,75,0,'PAID',?),(92,'D',75,75,0,'PAID',?),(92,'E',75,75,0,'PAID',?)
    """, [now, now - 86400, now, now - 86400, now - 172800]);
    await db.customStatement(
        "INSERT INTO sales_orders(customer_id,item_name,order_no) VALUES(81,'Ring','B-1')");
    final directory = await repository.openDirectory();
    final full = CustomerListStatsModel.fromCustomers(
        await repository.getAllCustomers());
    expect(directory.stats.totalCount, 93);
    expect(directory.stats.activeCount, full.activeCount);
    expect(directory.stats.dueCustomerCount, 1);
    expect(directory.stats.totalDueAmount, closeTo(.01, .0001));
    expect(directory.stats.totalBillCount, 5);
    expect(directory.stats.activeAdvanceCount, 1);
    expect(directory.stats.vipCount, full.vipCount);
    expect(directory.stats.vipCount, 1);
    expect((await directory.page(filter: CustomerFilter.elite)).items.single.id,
        92);
    expect((await directory.page(filter: CustomerFilter.alert)).items.single.id,
        93);
    final ranked = await directory.page(sort: CustomerSort.mostBills);
    expect(ranked.items.take(2).map((c) => c.id), [92, 93]);
    expect(ranked.items[1].dueInvoiceCount, 1);
    expect(ranked.items[1].hasDue, isTrue);
    expect((await db.select(db.customers).get()).every((c) => c.type == 'Gold'),
        isTrue);
  });

  test('customer pagination and latest search survive rapid changes', () async {
    final logic = CustomerListLogic(repo: repository);
    addTearDown(logic.dispose);
    await logic.refresh();
    expect(logic.customers, hasLength(40));
    await Future.wait([logic.loadMore(), logic.loadMore()]);
    expect(logic.customers, hasLength(80));
    await logic.loadMore();
    expect(logic.customers, hasLength(93));
    expect(logic.hasMore, false);
    logic.onSearchChanged('9000011');
    logic.onSearchChanged('9000093');
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(logic.customers.single.id, 93);
    expect(logic.stats.totalCount, 93);
  });

  test(
      'supplier cursor handles identical business names, inactive rows and GST search',
      () async {
    await db.customStatement("""
      INSERT INTO suppliers(id,business_name,mobile,gst_number,status,supplier_type)
      SELECT id,'Same',mobile,'GST_'||id,CASE WHEN id=41 THEN 'Inactive' ELSE 'Active' END,
        CASE WHEN id=93 THEN 'Retailer' ELSE 'Wholesaler' END FROM customers
    """);
    final repo = SupplierRepository(db);
    expect(await repo.activeCount(), 92);
    final logic = SupplierListLogic(database: db, repository: repo);
    addTearDown(logic.dispose);
    await logic.refresh();
    expect(logic.suppliers.length, 40);
    await logic.loadMore();
    await logic.loadMore();
    expect(logic.suppliers.map((r) => r.id), [
      for (int i = 1; i <= 93; i++)
        if (i != 41) i
    ]);
    expect((await repo.page(query: 'GST_41')), isEmpty);
    expect(
        (await repo.page(query: 'gst_93', filter: SupplierFilter.retailer))
            .single
            .id,
        93);
    expect((await repo.page(query: '%')), isEmpty);
    expect(await repo.isMobileDuplicate('9000093', excludeSupplierId: 93),
        isFalse);
    expect(await repo.isMobileDuplicate('9000093'), isTrue);
  });

  test(
      'local-day count excludes tomorrow and alerts include only eligible dates',
      () async {
    final today = DateTime(2026, 4, 10);
    int seconds(int day) =>
        DateTime(2026, 4, day).millisecondsSinceEpoch ~/ 1000;
    await db
        .customStatement('UPDATE customers SET created_at=?', [seconds(11)]);
    await db.customStatement(
        'UPDATE customers SET created_at=? WHERE id=1', [seconds(10)]);
    expect(await DailyCustomerStats(db).countOn(today).getSingle(), 1);
    await db.customStatement("""
      INSERT INTO sales_orders(order_no,customer_id,item_name,delivery_date)
      VALUES('B1',1,'Ring',?),('B2',2,'Stud',?),('B3',3,'Chain',NULL)
    """, [seconds(14) - 1, seconds(14)]);
    await db.customStatement("""
      INSERT INTO bills(bill_no,payment_status,due_amount,promise_date)
      VALUES('I1','DUE',10,?),('I2','DUE',10,?)
    """, [seconds(11) - 1, seconds(11)]);
    final alerts = await OperationalAlertRepository(db).load(today);
    expect(
        alerts.where((a) => a.key.startsWith('order:')).single.key, 'order:1');
    expect(alerts.where((a) => a.key.startsWith('due:')).single.key, 'due:1');
  });
}
