import 'package:drift/drift.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/models/dashboard/customer_stats_model.dart';

/// Live cards and one-off dashboard reads share the same local calendar day.
class DailyCustomerStats {
  const DailyCustomerStats(this.db, {this.growthThreshold = 5});
  final AppDatabase db;
  final int growthThreshold;

  Selectable<int> countOn(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final count = db.customers.id.count();
    return (db.selectOnly(db.customers)
          ..addColumns([count])
          ..where(db.customers.createdAt.isBiggerOrEqualValue(start) &
              db.customers.createdAt.isSmallerThanValue(end)))
        .map((row) => row.read(count) ?? 0);
  }

  CustomerStatsModel present(int count, DateTime now) => CustomerStatsModel(
        count: count.toString().padLeft(2, '0'),
        status: count > growthThreshold ? 'High Growth' : 'Stable',
        isHighGrowth: count > growthThreshold,
        syncTime:
            "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}",
      );
}
