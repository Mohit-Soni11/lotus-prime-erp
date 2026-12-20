import '../../database/db/app_database.dart';
import '../../features/dashboard/shop_identity/data/shop_identity_repository.dart';
import '../../models/live_rates/live_rates_model.dart';
import '../../repositories/dashboard/payment_status_repository.dart';
import 'bill_card/bill_card_logic.dart';
import 'cash_register/cash_register_logic.dart';
import 'customer_card/customer_card_logic.dart';
import 'daily_counter/daily_counter_logic.dart';
import 'dashboard_repository.dart';
import 'pending_card/pending_order_logic.dart';

/// Card states own their subscriptions. Every factory uses the same workspace.
class DashboardSources {
  DashboardSources(
      {AppDatabase? database, ShopIdentityReader? identity, this.rates})
      : _db = database ?? AppDatabase(),
        identity = identity ?? ShopIdentityRepository();
  final AppDatabase _db;
  final ShopIdentityReader identity;
  final Stream<LiveRatesModel>? rates;
  DashboardRepository dashboard() =>
      DashboardRepository(db: _db, shopIdentityReader: identity);
  BillCardLogic bills() => BillCardLogic(db: _db);
  CustomerCardLogic customers() => CustomerCardLogic(db: _db);
  PendingOrderLogic orders() => PendingOrderLogic(db: _db);
  CashRegisterLogic cash() => CashRegisterLogic(db: _db);
  DailyCounterLogic counter() => DailyCounterLogic(db: _db);
  late final payments = PaymentStatusRepository(_db);
}
