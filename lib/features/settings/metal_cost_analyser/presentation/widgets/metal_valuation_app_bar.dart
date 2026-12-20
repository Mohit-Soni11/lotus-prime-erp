import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

class MetalValuationAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback onBack;
  final String title;

  const MetalValuationAppBar({
    super.key,
    required this.onBack,
    this.title = 'METAL VALUATION DESK',
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: Icons.account_balance_wallet_rounded,
        title: title,
      );
}
