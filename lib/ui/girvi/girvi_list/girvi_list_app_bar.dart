import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/girvi/girvi_theme.dart';

class GirviListAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;

  const GirviListAppBar({
    super.key,
    required this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: GirviStrings.listTitle,
        icon: GirviIcons.list,
      );
}
