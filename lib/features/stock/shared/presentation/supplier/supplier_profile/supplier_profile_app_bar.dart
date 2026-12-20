import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/theme/stock/supplier/supplier_profile/supplier_profile_theme.dart';
import 'package:lotus_erp/ui/shared/system_status_badge.dart';

class SupplierProfileAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const SupplierProfileAppBar({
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
        title: 'SUPPLIER PROFILE',
        icon: SupplierProfileIcons.moduleIcon,
        status: status,
      );
}
