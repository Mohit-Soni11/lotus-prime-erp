import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../logic/report/sales_report/sales_report_export_service.dart';
import '../../../theme/reports/sales_report/sales_report_theme.dart';

part 'sales_report_app_bar_widgets.dart';

class SalesReportExportMenuItem {
  final SalesReportExportAction action;
  final String label;
  final IconData icon;

  const SalesReportExportMenuItem({
    required this.action,
    required this.label,
    required this.icon,
  });
}

class SalesReportAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback? onRefresh;
  final ValueChanged<SalesReportExportAction>? onExportSelected;
  final List<SalesReportExportMenuItem> exportItems;
  final bool isLoading;
  final String title;
  final String subtitle;

  const SalesReportAppBar({
    super.key,
    required this.onBack,
    this.onRefresh,
    this.onExportSelected,
    this.exportItems = const [],
    this.isLoading = false,
    this.title = SalesReportStrings.moduleTitle,
    this.subtitle = SalesReportStrings.moduleSubtitle,
  });
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: SalesReportIcons.module,
        title: title,
        actions: [
          if (onExportSelected != null && exportItems.isNotEmpty) ...[
            _HeaderExportMenu(
              items: exportItems,
              onSelected: isLoading ? null : onExportSelected,
            ),
            const SizedBox(width: 8),
          ],
          if (onRefresh != null) ...[
            _HeaderIconButton(
              icon: SalesReportIcons.refresh,
              tooltip: SalesReportStrings.refresh,
              onPressed: isLoading ? null : onRefresh,
              loading: isLoading,
            ),
            const SizedBox(width: 10),
          ],
        ],
      );
}
