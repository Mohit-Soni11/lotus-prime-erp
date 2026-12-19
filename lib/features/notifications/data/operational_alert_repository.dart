import 'package:drift/drift.dart';
import 'package:lotus_erp/models/girvi/girvi_interest_calculator.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'business_day_alert_repository.dart';
import '../domain/stock_group_alert_policy.dart';
import 'package:lotus_erp/features/notifications/domain/operational_alert.dart';
import 'package:lotus_erp/features/notifications/domain/operational_alert_policy.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/low_stock_alert_repository.dart';

class OperationalAlertRepository {
  final AppDatabase db;

  const OperationalAlertRepository(this.db);

  Stream<void> watchChanges() => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.stockItems,
          db.stockMovements,
          db.salesOrders,
          db.bills,
          db.girviLoans,
          db.customers,
          db.notifications,
          db.metalRateRevisions,
        },
      )
      .watch()
      .map((_) {});

  Future<List<OperationalAlert>> load(DateTime now) async {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final deliveryEnd = DateTime(now.year, now.month, now.day + 4);
    final today = DateTime(now.year, now.month, now.day);
    // Include the whole anniversary month. The policy handles short months
    // and loans whose maturity is derived from the duration.
    final cycleEnd = DateTime(
        now.year, now.month - GirviInterestCalculator.compoundCycleMonths + 1);
    final results = await (
      LowStockAlertRepository(db).loadItemTypeCards(),
      (db.select(db.salesOrders)
            ..where((t) =>
                t.status.isIn(const ['PENDING', 'READY']) &
                t.deliveryDate.isSmallerThanValue(deliveryEnd)))
          .get(),
      (db.select(db.bills)
            ..where((t) => t.status.isIn(const [
                  'ACTIVE',
                  'PARTIALLY_RETURNED',
                  'RETURNED',
                ]))
            ..where((t) => t.promiseDate.isSmallerThanValue(tomorrow)))
          .get(),
      (db.select(db.girviLoans)
            ..where((t) =>
                t.status.isIn(const [
                  'ACTIVE',
                  'OVERDUE',
                  'PARTIAL_RELEASE',
                ]) &
                (t.startDate.isSmallerThanValue(cycleEnd) |
                    t.maturityDate.isSmallerThanValue(today) |
                    (t.maturityDate.isNull() &
                        t.durationMonths.isBiggerThanValue(0) &
                        t.startDate.isSmallerThanValue(today)))))
          .get(),
    ).wait;
    final (stock, orders, bills, loans) = results;
    final customerIds = {
      ...orders.map((order) => order.customerId),
      ...loans.map((loan) => loan.customerId),
    };
    final ids = customerIds.toList();
    final names = <int, String>{};
    final table = db.customers;
    for (var i = 0; i < ids.length; i += 500) {
      final rows = await (db.selectOnly(table)
            ..addColumns([table.id, table.name])
            ..where(
                table.id.isIn(ids.sublist(i, (i + 500).clamp(0, ids.length)))))
          .get();
      for (final row in rows) {
        names[row.read(table.id)!] = row.read(table.name)!;
      }
    }

    final alerts = <OperationalAlert>[
      ...await BusinessDayAlertRepository(db).load(now),
      ...StockGroupAlertPolicy.build(stock),
      for (final order in orders)
        if (OperationalAlertPolicy.order(
                order, names[order.customerId] ?? 'Customer', now)
            case final alert?)
          alert,
      for (final bill in bills)
        if (OperationalAlertPolicy.due(bill, now) case final alert?) alert,
      for (final loan in loans)
        ...OperationalAlertPolicy.girvi(
          loan,
          names[loan.customerId] ?? 'Customer',
          now,
        ),
    ];
    alerts.sort((a, b) {
      final priority = a.priority.compareTo(b.priority);
      return priority != 0 ? priority : a.key.compareTo(b.key);
    });
    return alerts;
  }
}
