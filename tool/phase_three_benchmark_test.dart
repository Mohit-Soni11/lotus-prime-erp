import 'dart:io';
import 'package:drift/native.dart';
import 'package:lotus_erp/constants/enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/customer/customer_list_repository.dart';
import 'package:lotus_erp/repositories/supplier/supplier_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_stock_lookup_repository.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart'
    as pos;
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    as stock;
import 'package:lotus_erp/logic/dashboard/dashboard_repository.dart';

void main() {
  test('directory opening, dashboard and older stock on a synthetic database',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    Future<void> seed(int count, String insert) => db.customStatement(
        'WITH RECURSIVE data(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM data WHERE i<$count) $insert FROM data');
    await seed(10000,
        "INSERT INTO customers(id,name,mobile) SELECT i,'Customer '||i,'910000'||i");
    await seed(10000,
        "INSERT INTO suppliers(id,business_name,mobile) SELECT i,'Supplier '||i,'920000'||i");
    await seed(3000,
        "INSERT INTO bills(customer_id,bill_no,final_amount,paid_amount) SELECT i,'B-'||i,100,100");
    await db.customStatement(
        "INSERT INTO purchase_vouchers(id,voucher_no,sequence_no,source_type,party_name,created_at) VALUES(1,'P-1',1,'SUPPLIER','Fixture',1)");
    await seed(50000,
        "INSERT INTO purchase_voucher_items(id,purchase_voucher_id,line_no,metal_type,created_at) SELECT i,1,i,'Gold',i");
    final status = stock.StockStatus.available.label;
    await seed(50000,
        "INSERT INTO stock_items(id,sku,item_name,category,sub_category,metal_type,status,is_active) SELECT i,'G-'||i,'Ring','Gold','Retail','Gold','$status',1");
    await seed(50000,
        "INSERT INTO stock_item_units(stock_item_id,unit_code,piece_no,metal_type,item_name,huid,gross_weight,net_weight,purity_percent,status,created_at) SELECT i,'U-'||i,1,'Gold','Ring',printf('T%05d',i),10,10,91.67,'$status',i");
    await seed(50000,
        "INSERT INTO purchase_item_huids(purchase_voucher_id,purchase_voucher_item_id,stock_item_id,line_no,piece_no,huid,created_at) SELECT 1,i,i,i,1,printf('T%05d',i),i");
    final customer = CustomerListRepository(db: db);
    final supplier = SupplierRepository(db);
    final dashboard = DashboardRepository(db: db);
    final stockRepo = PosStockLookupRepository(db: db);
    Future<void> measure(String label, Future<void> Function() run) async {
      await run();
      final times = <int>[];
      for (var i = 0; i < 5; i++) {
        final watch = Stopwatch()..start();
        await run();
        times.add(watch.elapsedMicroseconds);
      }
      times.sort();
      stdout.writeln('$label median_ms=${times[2] / 1000}');
    }

    await measure('dashboard', () async {
      expect((await dashboard.fetchCustomerStats()).count, '10000');
    });
    await measure('workspace_search', () async {
      final matches = await dashboard.searchUniversal('1000', SearchScope.all);
      expect(matches.map((e) => e.type),
          containsAll(['Supplier', 'Customer', 'Invoice']));
    });
    await measure('customers', () async {
      final directory = await customer.openDirectory();
      expect(directory.stats.totalCount, 10000);
      expect((await directory.page()).items.length, CustomerDirectory.pageSize);
    });
    await measure('suppliers', () async {
      expect(await supplier.activeCount(), 10000);
      expect(
          (await supplier.page(limit: SupplierRepository.pageSize + 1)).length,
          SupplierRepository.pageSize + 1);
    });
    await measure('exact', () async {
      expect(
          (await stockRepo.findExactByHuid(
                  query: 'T00001', metal: pos.MetalType.gold))
              ?.huid,
          'T00001');
    });
    await measure('suggest', () async {
      expect(
          await stockRepo.searchByHuid(
              query: 'T00001', metal: pos.MetalType.gold),
          isNotEmpty);
    });
  }, timeout: const Timeout(Duration(minutes: 4)));
}
