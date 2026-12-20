import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';
import '../../../theme/purchase/purchase_entry/purchase_entry_theme.dart';

class PurchaseEntryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;

  const PurchaseEntryAppBar({super.key, required this.onBack});
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: PurchaseEntryIcons.purchaseHeader,
        title: PurchaseEntryStrings.screenTitle,
      );
}
