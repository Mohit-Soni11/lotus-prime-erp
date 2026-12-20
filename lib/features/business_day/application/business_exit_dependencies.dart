import 'package:lotus_erp/database/db/app_database.dart';
import '../data/business_day_repository.dart';
import '../data/business_day_closing_period_repository.dart';
import 'business_day_exit_service.dart';

class BusinessExitDependencies {
  final AppDatabase _db;
  BusinessExitDependencies({AppDatabase? database})
      : _db = database ?? AppDatabase();
  late final exitService = BusinessDayExitService(BusinessDayRepository(_db));
  late final closingPeriods = BusinessDayClosingPeriodRepository(_db);
  Future<void> close() => _db.close();
}
