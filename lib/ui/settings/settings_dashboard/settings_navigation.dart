import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_routes.dart';
import '../../../features/settings/storage_maintenance/presentation/storage_screen.dart';
import '../../../theme/lotus_tokens.dart';
import '../../../theme/workspace_motion.dart';
import '../shop_setup/shop_setup_wizard.dart';
import '../metal_rate/metal_rate_hub_screen.dart';
import '../tax_gst/tax_gst_hub_screen.dart';
import '../../../features/settings/billing_setup/presentation/screens/billing_setup_workspace_screen.dart';

abstract final class SettingsNavigation {
  static void open(
      BuildContext context, String id, ValueChanged<String> onNavigate) {
    if (id == AppRoutes.backupRestoreRoute) {
      context.push(RoutePaths.settingsBackupRestore);
      return;
    }
    final screen = switch (id) {
      'storage_maintenance' => const StorageScreen(),
      'shop_profile' => const ShopSetupWizard(),
      'gold_rate_settings' => const MetalRateHubScreen(),
      AppRoutes.billingSetupRoute => const BillingSetupWorkspaceScreen(),
      'gst_config' => const TaxGstHubScreen(),
      _ => null,
    };
    if (screen == null) {
      onNavigate(id);
      return;
    }
    final duration = LotusLayout.transition(context,
        milliseconds: WorkspaceMotion.duration.inMilliseconds);
    Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
      fullscreenDialog: id != AppRoutes.billingSetupRoute,
      pageBuilder: (_, animation, __) => screen,
      transitionsBuilder: WorkspaceMotion.build,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
    ));
  }
}
