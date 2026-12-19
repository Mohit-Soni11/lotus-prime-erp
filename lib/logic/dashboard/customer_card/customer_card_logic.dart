import 'dart:async';
import 'daily_customer_stats.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../models/dashboard/customer_stats_model.dart';
import '../../../core/logging/app_logger.dart';

class CustomerCardLogic {
  // Dependency Injection (Testable Code)
  final AppDatabase _db;

  CustomerCardLogic({AppDatabase? db}) : _db = db ?? AppDatabase();

  final StreamController<CustomerStatsModel> _controller =
      StreamController<CustomerStatsModel>();
  Stream<CustomerStatsModel> get statsStream => _controller.stream;

  StreamSubscription? _dbSubscription;
  Timer? _retryTimer;
  Timer? _midnight;
  bool _disposed = false;

  void init() {
    _startLiveMonitoring();
  }

  void _startLiveMonitoring() {
    if (_disposed) return;
    _retryTimer?.cancel();
    _dbSubscription?.cancel();
    try {
      final now = DateTime.now();
      _midnight?.cancel();
      _midnight = Timer(
          DateTime(now.year, now.month, now.day + 1).difference(now),
          _startLiveMonitoring);
      final stats = DailyCustomerStats(_db);
      _dbSubscription = stats.countOn(now).watchSingle().listen((count) {
        if (!_disposed) _controller.add(stats.present(count, DateTime.now()));
      }, onError: (e) {
        AppLogger.error("CustomerLogic Error: $e");
        if (!_controller.isClosed) {
          _controller.add(const CustomerStatsModel(
            count: '—',
            status: 'Reconnecting...',
            isHighGrowth: false,
            syncTime: '',
          ));
        }
        _scheduleRetry();
      });
    } catch (e) {
      AppLogger.error("CustomerCardLogic Init Error: $e");
      if (!_controller.isClosed) {
        _controller.add(const CustomerStatsModel(
          count: '—',
          status: 'Reconnecting...',
          isHighGrowth: false,
          syncTime: '',
        ));
      }
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_disposed || _retryTimer?.isActive == true) return;
    _retryTimer = Timer(const Duration(seconds: 3), _startLiveMonitoring);
  }

  void dispose() {
    _disposed = true;
    _midnight?.cancel();
    _retryTimer?.cancel();
    _dbSubscription?.cancel();
    _controller.close();
  }

  CustomerStatsModel get initialData => CustomerStatsModel.empty();
}
