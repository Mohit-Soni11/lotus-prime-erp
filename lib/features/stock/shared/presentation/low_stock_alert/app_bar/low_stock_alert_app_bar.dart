import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class LowStockAlertAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final String title;
  final IconData icon;

  const LowStockAlertAppBar({
    super.key,
    required this.onBack,
    required this.onRefresh,
    this.title = 'LOW STOCK ALERTS',
    this.icon = Icons.notification_important_rounded,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: icon,
        title: title,
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white))
        ],
      );
}
