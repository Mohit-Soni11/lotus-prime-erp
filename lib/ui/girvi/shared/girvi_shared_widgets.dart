import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../theme/girvi/girvi_theme.dart';
import '../../../models/girvi/girvi_loan_model.dart';
part 'girvi_shared_inputs.dart';
part 'girvi_shared_selection.dart';

class GirviAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String screenTitle;
  final String screenSubtitle;
  final VoidCallback onBack;
  final IconData moduleIcon;
  final List<Widget>? actions;

  const GirviAppBar({
    super.key,
    required this.screenTitle,
    required this.screenSubtitle,
    required this.onBack,
    this.moduleIcon = GirviIcons.moduleIcon,
    this.actions,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: moduleIcon,
        title: screenTitle.toUpperCase(),
        actions: actions ?? const [],
      );
}
