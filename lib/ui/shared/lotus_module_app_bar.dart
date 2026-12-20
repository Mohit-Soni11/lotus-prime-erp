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
      this.onTitleTap,
      this.actions = const []});
  final VoidCallback? onBack;
  final IconData icon;
  final String title;
  final VoidCallback? onTitleTap;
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
              final remaining = width - actions.length * 48;
              final showStatus = remaining >= 540 &&
                  MediaQuery.textScalerOf(context).scale(12) < 19;
              final small = remaining < 340;
              final titleText = Tooltip(
                  message: title,
                  child: Text(title,
                      style: LotusType.section.copyWith(
                          fontFamily: 'Segoe UI',
                          fontSize: compact ? 15 : 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .25),
                      maxLines: compact ? 2 : 1,
                      overflow: TextOverflow.ellipsis));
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
                  SizedBox(
                      width: small
                          ? 6
                          : compact
                              ? 12
                              : 18),
                  if (remaining >= 205) ...[
                    Container(
                        width: small ? 30 : 38,
                        height: small ? 30 : 38,
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [
                                  LotusColors.goldLight,
                                  LotusColors.gold
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight),
                            borderRadius: BorderRadius.circular(11)),
                        child: Icon(icon,
                            color: LotusColors.canvas, size: small ? 18 : 22)),
                    SizedBox(width: small ? 6 : 12),
                  ],
                  Expanded(
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                              header: true,
                              child: onTitleTap == null
                                  ? titleText
                                  : InkWell(
                                      onTap: onTitleTap, child: titleText)))),
                  const SizedBox(width: 6),
                  SystemStatusBadge(status: status, showLabel: showStatus),
                  if (actions.isNotEmpty) ...[
                    SizedBox(width: small ? 2 : 10),
                    IconTheme(
                        data: const IconThemeData(
                            color: LotusColors.heading, size: 21),
                        child: Row(
                            mainAxisSize: MainAxisSize.min, children: actions)),
                  ],
                ]),
              );
            })));
  }
}
