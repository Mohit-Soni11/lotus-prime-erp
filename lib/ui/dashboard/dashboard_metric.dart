import 'package:flutter/material.dart';
import '../../theme/dashboard/dashboard_palette.dart';
import '../../theme/lotus_tokens.dart';

class DashboardMetric extends StatelessWidget {
  const DashboardMetric({
    super.key,
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.detail,
    this.onTap,
    this.loading = false,
  });
  final IconData icon;
  final MetricTone tone;
  final String label, value, detail;
  final VoidCallback? onTap;
  final bool loading;

  static double heightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return 168.0 + (scale - 1.1).clamp(0.0, 1.0) * 74;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final compact = box.maxWidth < 198;
        final inset = compact ? 12.0 : 16.0;
        final accent = tone.ink;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final height = heightFor(context);
        final showIcon = box.maxWidth >= 24 + 33 + 86 * scale;
        return Material(
          shape: RoundedRectangleBorder(
              borderRadius: LotusLayout.cardRadius,
              side:
                  BorderSide(width: 1.4, color: accent.withValues(alpha: .60))),
          color: tone.tint,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
                gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(tone.tint, DashboardPalette.surface, .46)!,
                tone.tint
              ],
            )),
            child: InkWell(
              onTap: onTap,
              hoverColor: accent.withValues(alpha: .06),
              focusColor: accent.withValues(alpha: .13),
              child: SizedBox(
                  height: height,
                  child: Stack(children: [
                    Positioned(
                        right: -34,
                        top: -36,
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent.withValues(alpha: .08)),
                            child: const SizedBox.square(dimension: 118))),
                    Positioned(
                        right: -42,
                        bottom: -65,
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: accent.withValues(alpha: .06),
                                    width: 15)),
                            child: const SizedBox.square(dimension: 145))),
                    Padding(
                        padding: EdgeInsets.all(inset),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: Align(
                                    alignment: Alignment.topLeft,
                                    child: Row(children: [
                                      Expanded(
                                          child: Text(label,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  color: DashboardPalette.ink,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: compact ? 13 : 15,
                                                  height: 1.2))),
                                      if (showIcon) ...[
                                        const SizedBox(width: 4),
                                        DecoratedBox(
                                            decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: .65),
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                            child: SizedBox.square(
                                                dimension: compact ? 29 : 36,
                                                child: Icon(icon,
                                                    size: compact ? 17 : 20,
                                                    color: accent))),
                                      ]
                                    ]))),
                            if (loading)
                              LinearProgressIndicator(
                                  minHeight: 2, color: accent)
                            else
                              FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(value,
                                      style: LotusType.amount.copyWith(
                                          color: DashboardPalette.ink,
                                          fontWeight: FontWeight.w800,
                                          fontSize: compact ? 27 : 31))),
                            Expanded(
                                child: Align(
                                    alignment: Alignment.bottomLeft,
                                    child: Tooltip(
                                        message: detail,
                                        child: Text(detail,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: DashboardPalette.ink,
                                                fontSize: compact ? 12.5 : 14,
                                                height: 1.28,
                                                fontWeight:
                                                    FontWeight.w700))))),
                          ],
                        )),
                  ])),
            ),
          ),
        );
      });
}
