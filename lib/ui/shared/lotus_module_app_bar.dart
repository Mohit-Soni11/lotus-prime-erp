import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';
import 'system_status_badge.dart';

class LotusModuleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LotusModuleAppBar(
      {super.key,
      required this.onBack,
      required this.icon,
      required this.title,
      this.status = SystemStatus.online,
      this.backLabel = 'Back',
      this.backIcon = Icons.arrow_back_rounded,
      this.actions = const []});
  final VoidCallback? onBack;
  final IconData icon;
  final String title;
  final String backLabel;
  final IconData backIcon;
  final SystemStatus status;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(LotusLayout.header);

  @override
  Widget build(BuildContext context) {
    return Material(
        color: LotusColors.ink,
        child: SafeArea(
            bottom: false,
            child: LayoutBuilder(builder: (context, box) {
              final width = box.maxWidth;
              final compact = width < LotusLayout.narrow;
              final showMark = width >= 430 + actions.length * 48;
              final showStatus = width >= 650 + actions.length * 48;
              return Container(
                height: preferredSize.height,
                padding:
                    EdgeInsets.symmetric(horizontal: LotusLayout.inset(width)),
                decoration: const BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: LotusColors.outline))),
                child: Row(children: [
                  IconButton(
                      tooltip: backLabel,
                      onPressed: onBack,
                      icon: Icon(backIcon, size: 20),
                      style: IconButton.styleFrom(
                          backgroundColor: LotusColors.panel,
                          foregroundColor: LotusColors.heading,
                          minimumSize: const Size.square(LotusLayout.control),
                          shape: const RoundedRectangleBorder(
                              borderRadius: LotusLayout.radius,
                              side: BorderSide(color: LotusColors.outline)))),
                  SizedBox(width: compact ? 10 : 20),
                  if (showMark) ...[
                    Icon(icon, color: LotusColors.gold, size: 23),
                    const SizedBox(width: 12)
                  ],
                  Expanded(
                      child: Semantics(
                          header: true,
                          child: Tooltip(
                              message: title,
                              child: Text(title,
                                  style: LotusType.section.copyWith(
                                      fontSize: compact ? 15 : 17,
                                      letterSpacing: 0.25),
                                  maxLines: compact ? 2 : 1,
                                  overflow: TextOverflow.ellipsis)))),
                  const SizedBox(width: 8),
                  ...actions,
                  if (actions.isEmpty || width > 400)
                    SystemStatusBadge(status: status, showLabel: showStatus),
                ]),
              );
            })));
  }
}
