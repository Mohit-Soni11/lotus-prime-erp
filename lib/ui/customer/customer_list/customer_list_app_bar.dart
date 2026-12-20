import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/customer/customer_list/customer_list_theme.dart';
import '../../shared/system_status_badge.dart';

class CustomerListAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final SystemStatus status;

  const CustomerListAppBar({
    super.key,
    required this.onBack,
    this.status = SystemStatus.online,
  });

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: CustomerListStrings.appBarTitle,
        icon: CustomerListIcons.moduleIcon,
        status: status,
        backIcon: CustomerListIcons.backArrow,
      );
}
