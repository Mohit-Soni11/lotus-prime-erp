import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/finance/due_receipt_history/due_receipt_history_theme.dart';
import '../../shared/system_status_badge.dart';

class DueReceiptHistoryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const DueReceiptHistoryAppBar({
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
        title: 'DUE RECEIPT HISTORY',
        icon: DueReceiptHistoryIcons.module,
        status: status,
        backIcon: DueReceiptHistoryIcons.back,
      );
}
