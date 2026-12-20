import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';
import '../../../theme/customer/add_customer/add_customer_theme.dart';

class AddCustomerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final String title;

  const AddCustomerAppBar({
    super.key,
    required this.onBack,
    this.title = AddCustomerStrings.appBarTitle,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: AddCustomerIcons.moduleIcon,
        title: title,
      );
}
