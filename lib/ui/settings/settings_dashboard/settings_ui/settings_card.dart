import 'package:flutter/material.dart';
import '../../../../theme/lotus_tokens.dart';
import '../../../../theme/dashboard/dashboard_palette.dart';
import '../../../../models/setting/settings_model.dart';
import '../../../shared/workspace_card_motion.dart';

class SettingsCard extends StatelessWidget {
  final SettingsModel item;
  final VoidCallback onTap;
  const SettingsCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = Color.lerp(item.accentColor, Colors.black, .32)!;
    final tint = Color.alphaBlend(
        item.accentColor.withValues(alpha: .14), DashboardPalette.surface);
    final tail = Icon(Icons.arrow_forward_rounded, color: accent, size: 23);
    final screen = MediaQuery.sizeOf(context);
    final roomy = screen.width >= 1200 && screen.height >= 900;
    final icon = Container(
        decoration: BoxDecoration(
            color: tint,
            borderRadius: LotusLayout.radius,
            border: Border.all(color: accent.withValues(alpha: .5))),
        padding: EdgeInsets.all(roomy ? 14 : 11),
        child: Icon(item.icon, color: accent, size: roomy ? 29 : 25));
    final description = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: DashboardPalette.section),
          const SizedBox(height: 6),
          Text(item.subtitle,
              style: DashboardPalette.body.copyWith(height: 1.42)),
        ]);
    final horizontal = item.category == SettingsCategory.system &&
        MediaQuery.sizeOf(context).width >= 720;
    return WorkspaceCardMotion(
        accent: accent,
        child: Material(
          color: DashboardPalette.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
              borderRadius: LotusLayout.cardRadius,
              side:
                  BorderSide(color: accent.withValues(alpha: .74), width: 1.5)),
          child: Ink(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                  DashboardPalette.surface,
                  Color.alphaBlend(item.accentColor.withValues(alpha: .105),
                      DashboardPalette.surface)
                ])),
            child: InkWell(
              onTap: onTap,
              hoverColor: accent.withValues(alpha: .07),
              focusColor: accent.withValues(alpha: .14),
              child: Padding(
                  padding: EdgeInsets.all(roomy ? 26 : 20),
                  child: horizontal
                      ? Row(children: [
                          icon,
                          const SizedBox(width: 18),
                          Expanded(child: description),
                          const SizedBox(width: 10),
                          tail
                        ])
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Row(children: [icon, const Spacer(), tail]),
                              SizedBox(height: roomy ? 26 : 16),
                              description,
                            ])),
            ),
          ),
        ));
  }
}
