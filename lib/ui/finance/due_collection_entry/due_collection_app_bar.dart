import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:flutter/material.dart';

import '../../../theme/finance/due_collection_entry/due_collection_entry_theme.dart';
import '../../shared/system_status_badge.dart';

class DueCollectionAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const DueCollectionAppBar({
    super.key,
    required this.onBack,
    required this.status,
    this.onReset,
  });

  final VoidCallback onBack;
  final SystemStatus status;
  final VoidCallback? onReset;
  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);
  @override
  Widget build(BuildContext context) => LotusModuleAppBar(
        onBack: onBack,
        icon: DueCollectionEntryIcons.module,
        title: 'DUE COLLECTIONS',
        status: status,
        actions: [
          if (onReset != null)
            IconButton(
                tooltip: 'Reset Form',
                onPressed: onReset,
                icon: const Icon(DueCollectionEntryIcons.reset,
                    color: Colors.white))
        ],
      );
}
