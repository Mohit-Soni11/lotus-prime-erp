import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';

enum SystemStatus { loading, online, unavailable }

class SystemStatusBadge extends StatelessWidget {
  const SystemStatusBadge(
      {super.key, required this.status, this.showLabel = true});
  final SystemStatus status;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      SystemStatus.online => (
          'SYSTEM ONLINE',
          LotusColors.positive,
          Icons.check_circle_outline_rounded
        ),
      SystemStatus.loading => (
          'LOADING DATA',
          LotusColors.gold,
          Icons.sync_rounded
        ),
      SystemStatus.unavailable => (
          'DATA UNAVAILABLE',
          LotusColors.critical,
          Icons.error_outline_rounded
        ),
    };
    return Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          liveRegion: true,
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: color.withValues(alpha: 0.24))),
            child: Padding(
              padding: EdgeInsets.symmetric(
                  vertical: 7, horizontal: showLabel ? 11 : 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: color),
                if (showLabel) ...[
                  const SizedBox(width: 7),
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.55,
                          fontSize: 11,
                          color: color))
                ],
              ]),
            ),
          ),
        ));
  }
}
