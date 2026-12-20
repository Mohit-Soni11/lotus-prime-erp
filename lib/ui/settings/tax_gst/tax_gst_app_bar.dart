import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';
import '../../../theme/settings/tax_gst/tax_gst_theme.dart';

class TaxGstAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TaxGstAppBar({super.key, required this.onBackPressed});

  final VoidCallback onBackPressed;
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBackPressed,
        icon: TaxGstIcons.moduleHeader,
        title: TaxGstStrings.appBarTitle,
      );
}
