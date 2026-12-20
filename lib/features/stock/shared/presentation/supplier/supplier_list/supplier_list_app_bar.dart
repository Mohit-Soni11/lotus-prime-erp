import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/theme/stock/supplier/supplier_list/supplier_list_theme.dart';
import 'package:lotus_erp/ui/shared/system_status_badge.dart';

class SupplierListAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const SupplierListAppBar({
    super.key,
    required this.onBack,
    this.status = SystemStatus.online,
  });

  final VoidCallback onBack;
  final SystemStatus status;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: SupplierListStrings.appBarTitle,
        icon: SupplierListIcons.moduleIcon,
        status: status,
      );
}
