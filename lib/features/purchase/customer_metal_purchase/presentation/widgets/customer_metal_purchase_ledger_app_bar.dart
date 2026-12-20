import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class CustomerMetalPurchaseLedgerAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final String title;

  const CustomerMetalPurchaseLedgerAppBar({
    super.key,
    required this.onBack,
    this.title = 'Customer Metal Purchase Report',
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.scale_rounded,
        title: title,
      );
}
