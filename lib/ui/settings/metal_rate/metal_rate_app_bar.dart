import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';

import '../../../theme/settings/metal_rate/metal_rate_theme.dart';

class MetalRateAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String screenTitle;
  final VoidCallback onBack;

  const MetalRateAppBar({
    super.key,
    required this.screenTitle,
    required this.onBack,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: MetalRateIcons.moduleIcon,
        title: screenTitle.toUpperCase(),
      );
}
