import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/finance/cash_book/cash_book_theme.dart';
import '../../shared/system_status_badge.dart';

class CashBookAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CashBookAppBar({
    super.key,
    required this.onBack,
    required this.status,
    this.title,
    this.onHome,
    this.showHomeAction = false,
    this.onExportCsv,
    this.onPrintPdf,
  });

  final VoidCallback onBack;
  final String? title;
  final VoidCallback? onHome;
  final bool showHomeAction;
  final SystemStatus status;
  final VoidCallback? onExportCsv;
  final VoidCallback? onPrintPdf;
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: CashBookIcons.moduleIcon,
        title: (title ?? CashBookStrings.moduleTitle).toUpperCase(),
        backLabel: showHomeAction ? 'Back to Account Book Home' : 'Back',
        onTitleTap: onHome,
        status: status,
        actions: [
          if (showHomeAction && onHome != null)
            IconButton(
              tooltip: 'Account Book Home',
              onPressed: onHome,
              icon: const Icon(Icons.home_rounded, color: Colors.white),
            ),
          if (onExportCsv != null && onPrintPdf != null)
            PopupMenuButton<String>(
              tooltip: 'Export Account Book',
              icon: const Icon(Icons.ios_share_rounded, color: Colors.white),
              onSelected: (value) =>
                  value == 'csv' ? onExportCsv!() : onPrintPdf!(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'csv', child: Text('Export CSV')),
                PopupMenuItem(value: 'pdf', child: Text('Print / PDF')),
              ],
            ),
        ],
      );
}
