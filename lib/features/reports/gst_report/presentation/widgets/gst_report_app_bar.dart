import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../exports/gst_report_export_service.dart';
import '../theme/gst_report_theme.dart';
part 'gst_report_app_bar_actions.dart';

class GstReportExportMenuItem {
  const GstReportExportMenuItem({
    required this.action,
    required this.label,
    required this.icon,
    required this.section,
    this.subtitle = '',
    this.primary = false,
  });

  final GstReportExportAction action;
  final String label;
  final IconData icon;
  final String section;
  final String subtitle;
  final bool primary;
}

class GstReportAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GstReportAppBar({
    super.key,
    required this.onBack,
    this.onRefresh,
    this.onExportSelected,
    this.exportItems = const [],
    this.isLoading = false,
  });

  final VoidCallback onBack;
  final VoidCallback? onRefresh;
  final ValueChanged<GstReportExportAction>? onExportSelected;
  final List<GstReportExportMenuItem> exportItems;
  final bool isLoading;
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: GstReportIcons.module,
        title: GstReportStrings.moduleTitle,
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
              icon: GstReportIcons.refresh,
              tooltip: GstReportStrings.refresh,
              onPressed: isLoading ? null : onRefresh,
              loading: isLoading,
            ),
            const SizedBox(width: 10),
          ],
        ],
      );
}
