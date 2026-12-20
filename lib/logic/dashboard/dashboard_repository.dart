import 'package:drift/drift.dart';
import 'customer_card/daily_customer_stats.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../models/dashboard/user_profile.dart';
import '../../models/dashboard/search_result.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/notifications/application/notification_center_controller.dart';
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

  late final _notificationCenter = NotificationCenterController(_db);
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

  // ==========================================
  // 6. SEARCH LOGIC
  // ==========================================
  Future<List<SearchResult>> searchUniversal(String query, SearchScope scope,
      {int limit = 10}) async {
    if (limit <= 0 || query.trim().isEmpty) return [];

    final term = query.trim().toLowerCase();
    List<SearchResult> results = [];

    // 1. Customer Search
    if (results.length < limit &&
        [SearchScope.all, SearchScope.customer, SearchScope.mobile]
            .contains(scope)) {
      final customers = await (_db.select(_db.customers)
            ..where((tbl) => scope == SearchScope.mobile
                ? tbl.mobile.contains(term)
                : tbl.name.contains(term) | tbl.mobile.contains(term))
            ..limit((limit - results.length).clamp(1, 5)))
          .get();

      results.addAll(customers.map((c) => SearchResult(
          id: c.id.toString(),
          title: c.name,
          subtitle: c.mobile,
          type: "Customer")));
    }

    // 2. Invoice Search
    if (results.length < limit &&
        [SearchScope.all, SearchScope.invoice].contains(scope)) {
      final bills = await (_db.select(_db.bills)
            ..where((tbl) => tbl.billNo.contains(term))
            ..orderBy([(b) => OrderingTerm.desc(b.billDate)])
            ..limit((limit - results.length).clamp(1, 5)))
          .get();

      results.addAll(bills.map((b) => SearchResult(
          id: b.id.toString(),
          title: b.billNo,
          invoiceDate: b.billDate,
          subtitle: "Amt: ₹${b.finalAmount.toStringAsFixed(2)}",
          type: "Invoice")));
    }

    // 3. Loan Search
    if (results.length < limit &&
        [SearchScope.all, SearchScope.loan].contains(scope)) {
      final loans = await (_db.select(_db.girviLoans)
            ..where((tbl) =>
                tbl.ticketNo.contains(term) |
                tbl.itemDescription.contains(term))
            ..limit((limit - results.length).clamp(1, 5)))
          .get();

      results.addAll(loans.map((l) => SearchResult(
          id: l.id.toString(),
          title: l.ticketNo,
          subtitle: "${l.itemDescription} (${l.grossWeight}g)",
          type: "Loan")));
    }

    return results;
  }

  void dispose() {
    _notificationCenter.dispose();
  }
}
