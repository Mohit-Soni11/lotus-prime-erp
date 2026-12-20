import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/customer/customer_profile/customer_profile_theme.dart';

class CustomerProfileAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const CustomerProfileAppBar({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: CustomerProfileStrings.appBarTitle,
        icon: CustomerProfileIcons.moduleIcon,
        backLabel: 'Back to Customer List',
      );
}
