import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/finance/expense/expense_theme.dart';
import '../../shared/lotus_module_app_bar.dart';

class ExpenseAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ExpenseAppBar({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);

  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: ExpenseIcons.moduleIcon,
        title: ExpenseStrings.moduleTitle.toUpperCase(),
      );
}
