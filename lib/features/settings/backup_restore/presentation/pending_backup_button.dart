import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../theme/lotus_tokens.dart';

class PendingBackupButton extends StatelessWidget {
  const PendingBackupButton(
      {super.key, required this.pending, required this.onPressed});
  final ValueListenable<int> pending;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: pending,
        builder: (context, count, _) => count == 0
            ? const SizedBox.shrink()
            : IconButton(
                tooltip:
                    'Pending Drive backups · $count\nOpen Backup & Restore',
                onPressed: onPressed,
                icon: Badge.count(
                    count: count,
                    backgroundColor: LotusColors.gold,
                    textColor: LotusColors.canvas,
                    child: const Icon(Icons.cloud_upload_outlined,
                        color: LotusColors.label)),
              ),
      );
}
