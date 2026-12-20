import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/finance/due_report/due_report_theme.dart';
import '../../shared/system_status_badge.dart';

class DueReportAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DueReportAppBar({
    super.key,
    required this.onBack,
    required this.status,
  });

  final VoidCallback onBack;
  final SystemStatus status;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: DueReportStrings.title.toUpperCase(),
        icon: DueReportIcons.module,
        status: status,
        backIcon: DueReportIcons.back,
      );
}
