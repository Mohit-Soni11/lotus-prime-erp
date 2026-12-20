import 'dart:async';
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
      SystemStatus.online => ('SYSTEM ONLINE', const Color(0xFF64F4A3), null),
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
                if (icon == null)
                  _OnlineDot(color: color)
                else
                  Icon(icon, size: 16, color: color),
                if (showLabel) ...[
                  const SizedBox(width: 7),
                  Text(label,
                      style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontWeight: FontWeight.w800,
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

// Rest between pulses so the header does not schedule frames continuously.
class _OnlineDot extends StatefulWidget {
  const _OnlineDot({required this.color});
  final Color color;
  @override
  State<_OnlineDot> createState() => _OnlineDotState();
}

class _OnlineDotState extends State<_OnlineDot> {
  Timer? _timer;
  bool _lit = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (!enabled) {
      _timer?.cancel();
      _timer = null;
      _lit = true;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: 930),
          (_) => setState(() => _lit = !_lit));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: AnimatedOpacity(
          key: const ValueKey('system-online-dot'),
          duration: LotusLayout.transition(context, milliseconds: 540),
          curve: Curves.easeInOut,
          opacity: _lit ? 1 : .42,
          child: Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: widget.color.withValues(alpha: .42),
                        blurRadius: 7,
                        spreadRadius: 1)
                  ]))));
}
