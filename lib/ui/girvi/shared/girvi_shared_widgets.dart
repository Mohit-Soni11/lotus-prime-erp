// =============================================================================
// FILE        : girvi_shared_widgets.dart
// MODULE      : Girvi / Pawn
// LAYER       : UI / Shared Components
// NOTE        : All shared widgets in one file. In your project split into:
//               girvi_app_bar.dart, girvi_section_card.dart,
//               girvi_field_widgets.dart, girvi_ticket_card.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../theme/girvi/girvi_theme.dart';
import '../../../models/girvi/girvi_loan_model.dart';
part 'girvi_shared_inputs.dart';
part 'girvi_shared_selection.dart';

// =============================================================================
// 1. GIRVI APP BAR
// =============================================================================

class GirviAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String screenTitle;
  final String screenSubtitle;
  final VoidCallback onBack;
  final IconData moduleIcon;
  final List<Widget>? actions;

  const GirviAppBar({
    super.key,
    required this.screenTitle,
    required this.screenSubtitle,
    required this.onBack,
    this.moduleIcon = GirviIcons.moduleIcon,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: GirviStyles.shellDecoration,
      child: SafeArea(
        bottom: false,
        child: Row(children: [
          _HoverBackButton(onTap: onBack),
          const SizedBox(width: 20),
          _VertDivider(),
          const SizedBox(width: 20),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  GirviColors.goldGradientStart,
                  GirviColors.brandGold,
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: GirviColors.brandGold.withValues(alpha: 0.42),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              moduleIcon,
              color: GirviColors.cardBg,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          Text(
            screenTitle.toUpperCase(),
            style: GirviStyles.shellTitle.copyWith(
              fontSize: 18,
              letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          if (actions != null) ...[
            ...actions!,
            const SizedBox(width: 12),
          ],
          const _RadarBadge(),
        ]),
      ),
    );
  }
}

class _HoverBackButton extends StatefulWidget {
  final VoidCallback onTap;
  const _HoverBackButton({required this.onTap});
  @override
  State<_HoverBackButton> createState() => _HoverBackButtonState();
}

class _HoverBackButtonState extends State<_HoverBackButton> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _hovered ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: GirviColors.shellBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    _hovered ? GirviColors.brandGold : GirviColors.shellBorder,
                width: _hovered ? 1.5 : 1.0,
              ),
              boxShadow: [
                if (_hovered)
                  BoxShadow(
                    color: GirviColors.brandGold.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: Icon(
              GirviIcons.backArrow,
              color:
                  _hovered ? GirviColors.brandGold : GirviColors.shellTextTitle,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 32,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              GirviColors.shellBorder,
              Colors.transparent
            ],
          ),
        ),
      );
}

class _RadarBadge extends StatefulWidget {
  const _RadarBadge();
  @override
  State<_RadarBadge> createState() => _RadarBadgeState();
}

class _RadarBadgeState extends State<_RadarBadge>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _ac;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ac = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive) {
      _ac.stop();
    } else if (s == AppLifecycleState.resumed) {
      _ac.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ac.dispose();
    super.dispose();
  }

  Widget _wave(double delay, double size) => AnimatedBuilder(
        animation: _ac,
        builder: (_, __) {
          final v = (_ac.value + delay) % 1.0;
          return Opacity(
            opacity: 1.0 - v,
            child: Transform.scale(
              scale: 1.0 + v * 1.5,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: GirviColors.onlineGreen.withValues(alpha: 0.5),
                      width: 1.5),
                ),
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 14,
          height: 14,
          child: Stack(alignment: Alignment.center, children: [
            _wave(0.0, 14),
            _wave(0.5, 14),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: GirviColors.onlineGreen,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: GirviColors.onlineGreen,
                    blurRadius: 6,
                    spreadRadius: 1,
                  )
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: GirviColors.onlineGreen.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: GirviColors.onlineGreen.withValues(alpha: 0.2)),
          ),
          child: Text(GirviStrings.systemOnline,
              style: GoogleFonts.inter(
                  color: GirviColors.onlineGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
        ),
      ]);
}
