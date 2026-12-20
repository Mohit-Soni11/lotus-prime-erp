import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import '../../../../../ui/shared/system_status_badge.dart';

class BackupWorkspaceAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const BackupWorkspaceAppBar(
      {super.key, required this.onBack, this.busy = false});
  final VoidCallback? onBack;
  final bool busy;
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        title: 'BACKUP & RESTORE',
        icon: Icons.backup_rounded,
        status: busy ? SystemStatus.loading : SystemStatus.online,
      );
}
