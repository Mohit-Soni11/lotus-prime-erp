import 'package:flutter/material.dart';
import '../../../features/settings/backup_restore/application/backup_runtime.dart';
import '../../../theme/lotus_tokens.dart';

class SidebarBackupCard extends StatelessWidget {
  const SidebarBackupCard(
      {super.key, required this.collapsed, required this.onTap});
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: BackupRuntime.instance.status,
      builder: (context, status, _) {
        final accent = status.busy
            ? LotusColors.gold
            : status.warning
                ? const Color(0xFFFFBE63)
                : const Color(0xFF58D9AF);
        return Tooltip(
            message:
                '${status.title} · ${status.detail}\nOpen Backup & Restore',
            child: Material(
                color: accent.withValues(alpha: .09),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(color: accent.withValues(alpha: .24))),
                child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(13),
                    child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: collapsed ? 0 : 12, vertical: 12),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                  status.busy
                                      ? Icons.cloud_sync_outlined
                                      : status.warning
                                          ? Icons.cloud_queue_rounded
                                          : Icons.cloud_done_outlined,
                                  size: 22,
                                  color: accent),
                              if (!collapsed) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(status.title,
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: accent),
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 3),
                                      Text(status.detail,
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              color: LotusColors.label),
                                          overflow: TextOverflow.ellipsis)
                                    ])),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 16, color: LotusColors.label)
                              ]
                            ])))));
      });
}
