import 'package:flutter/material.dart';
import '../../../../theme/lotus_tokens.dart';
import '../../../../models/setting/settings_model.dart';

class SettingsCard extends StatefulWidget {
  final SettingsModel item;
  final VoidCallback onTap;
  const SettingsCard({super.key, required this.item, required this.onTap});

  @override
  State<SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<SettingsCard> {
  bool _hover = false;
  bool _focused = false;
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final active = _hover || _focused;
    final accent = Color.lerp(item.accentColor, Colors.white, 0.28)!;
    final duration = LotusLayout.transition(context);
    return Semantics(
        button: true,
        child: AnimatedContainer(
          duration: duration,
          decoration: BoxDecoration(
              borderRadius: LotusLayout.cardRadius,
              color: active ? LotusColors.panel : LotusColors.ink,
              border: Border.all(color: active ? accent : LotusColors.outline)),
          child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onTap,
                onHover: (v) => setState(() => _hover = v),
                onFocusChange: (v) => setState(() => _focused = v),
                borderRadius: LotusLayout.cardRadius,
                child: Padding(
                    padding: const EdgeInsets.all(17),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          DecoratedBox(
                              decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: LotusLayout.radius),
                              child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Icon(item.icon,
                                      color: accent, size: 21))),
                          const Spacer(),
                          AnimatedSlide(
                              duration: duration,
                              offset:
                                  active ? const Offset(0.15, 0) : Offset.zero,
                              child: Icon(Icons.arrow_forward_rounded,
                                  color: active ? accent : LotusColors.muted,
                                  size: 19)),
                        ]),
                        const SizedBox(height: 13),
                        Text(item.title, style: LotusType.section),
                        const SizedBox(height: 5),
                        Text(item.subtitle,
                            style: LotusType.caption
                                .copyWith(fontSize: 13, height: 1.4)),
                      ],
                    )),
              )),
        ));
  }
}
