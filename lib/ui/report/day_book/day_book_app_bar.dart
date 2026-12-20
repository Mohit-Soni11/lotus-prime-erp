import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../logic/report/day_book/day_book_controller.dart';
import '../../../theme/reports/day_book/day_book_theme.dart';
import '../../shared/system_status_badge.dart';

class DayBookAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DayBookAppBar({super.key, required this.onBack, required this.ctrl});

  final VoidCallback onBack;
  final DayBookController ctrl;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) => LotusModuleAppBar(
            onBack: onBack,
            title: DayBookStrings.moduleTitle.toUpperCase(),
            icon: DayBookIcons.module,
            status: ctrl.isLoading
                ? SystemStatus.loading
                : ctrl.errorMessage != null
                    ? SystemStatus.unavailable
                    : SystemStatus.online,
            backIcon: DayBookIcons.back,
          ));
}
