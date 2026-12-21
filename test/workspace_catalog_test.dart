import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/core/router/app_router.dart';
import 'package:lotus_erp/ui/layout/sidebar/sidebar_menu.dart';
import 'package:lotus_erp/ui/settings/settings_dashboard/data/settings_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every dashboard workspace maps to a registered destination', () {
    final router = createAppRouter();
    addTearDown(router.dispose);
    final ids = [
      for (final section in SidebarMenu.menuItems)
        for (final item in section.subItems) item.routeId,
      AppRoutes.settingsRoute,
      for (final item in SettingsData.items)
        if (item.id.startsWith('/')) item.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));
    for (final id in ids) {
      final path = RouteMapper.toPath(id);
      expect(AppRoutes.getTitle(id), isNot('Unknown Page'), reason: id);
      expect(path, isNot(RoutePaths.dashboard), reason: id);
      final match = router.configuration.findMatch(Uri.parse(path));
      expect(match.isError, isFalse, reason: '$id resolves to $path');
    }
  });
}
