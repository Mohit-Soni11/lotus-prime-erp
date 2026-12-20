import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_theme.dart';

class AddStockHubAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;

  const AddStockHubAppBar({super.key, required this.onBack});
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: AddStockIcons.inventory,
        title: 'ADD STOCK DESK',
      );
}
