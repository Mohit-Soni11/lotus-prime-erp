import '../../repositories/dashboard/workspace_record_search.dart';
import 'customer_card/daily_customer_stats.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../models/dashboard/user_profile.dart';
import '../../models/dashboard/search_result.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/notifications/application/notification_center_controller.dart';
import '../../features/settings/backup_restore/application/backup_runtime.dart';
import '../../models/dashboard/customer_stats_model.dart';
import '../../constants/enums.dart';
import '../../features/dashboard/shop_identity/data/shop_identity_repository.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';

class DashboardRepository {
  DashboardRepository({
    AppDatabase? db,
    ShopIdentityReader? shopIdentityReader,
  })  : _db = db ?? AppDatabase(),
        _shopIdentityReader = shopIdentityReader ?? ShopIdentityRepository();

  final AppDatabase _db;
  final ShopIdentityReader _shopIdentityReader;

  late final _notificationCenter = NotificationCenterController(_db,
      reminder: BackupRuntime.instance.reminder);
  Stream<List<NotificationItem>> get notificationsStream =>
      _notificationCenter.stream;

  // ==========================================
  // 1. FETCH USER PROFILE (Short Info)
  // ==========================================
  Future<UserProfile> fetchUserProfile() async {
    try {
      final identity = await _shopIdentityReader.load();
      if (identity.isConfigured) {
        final ownerName = identity.ownerName;
        return UserProfile(
          name: ownerName.isEmpty ? identity.displayName : ownerName,
          role: UserRole.owner.name,
          isOnline: true,
        );
      }
      return const UserProfile(
        name: 'Setup Pending',
        role: 'staff',
        isOnline: false,
      );
    } catch (e) {
      AppLogger.error("Error fetching profile: $e");
      return const UserProfile(name: "Guest", role: "N/A", isOnline: false);
    }
  }

  // ==========================================
  // 3. LOAD NOTIFICATIONS
  // ==========================================
  Future<void> loadNotifications(String role) {
    return _notificationCenter.start(role);
  }

  // ==========================================
  // 4. MARK ALL READ
  // ==========================================
  Future<void> markAllRead(String role) async {
    await _notificationCenter.markAllRead();
  }

  Future<void> clearNotifications() => _notificationCenter.clearMessages();
  Future<void> markNotificationRead(NotificationItem item) =>
      _notificationCenter.markRead(item);

  // ==========================================
  // 5. FETCH CUSTOMER STATS
  // ==========================================
  Future<CustomerStatsModel> fetchCustomerStats() async {
    try {
      final today = DateTime.now();
      final stats = DailyCustomerStats(_db);
      return stats.present(await stats.countOn(today).getSingle(), today);
    } catch (e) {
      AppLogger.error("Error fetching customer stats: $e");
      return const CustomerStatsModel(
          count: '—', status: 'Unavailable', isHighGrowth: false, syncTime: '');
    }
  }

  Future<List<SearchResult>> searchUniversal(String query, SearchScope scope,
          {int limit = 10}) =>
      WorkspaceRecordSearch(_db).find(query, scope, limit: limit);

  void dispose() {
    _notificationCenter.dispose();
  }
}
