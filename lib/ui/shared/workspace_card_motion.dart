import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';

/// Hover feedback is painted outside the child's layout so adjacent cards stay aligned.
class WorkspaceCardMotion extends StatefulWidget {
  const WorkspaceCardMotion(
      {super.key,
      required this.child,
      this.radius = LotusLayout.cardRadius,
      this.accent = LotusColors.goldInk});
  final Widget child;
  final BorderRadius radius;
  final Color accent;
  @override
  State<WorkspaceCardMotion> createState() => _WorkspaceCardMotionState();
}

class _WorkspaceCardMotionState extends State<WorkspaceCardMotion> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: LotusLayout.transition(context),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0,
              _hover && !MediaQuery.disableAnimationsOf(context) ? -2 : 0, 0),
          decoration: BoxDecoration(borderRadius: widget.radius, boxShadow: [
            BoxShadow(
                color: widget.accent.withValues(alpha: _hover ? 0.15 : 0),
                blurRadius: 14,
                offset: const Offset(0, 5)),
          ]),
          foregroundDecoration: BoxDecoration(
              borderRadius: widget.radius,
              border: Border.all(
                  color: widget.accent.withValues(alpha: _hover ? 0.8 : 0),
                  width: 1.6)),
          child: widget.child,
        ),
      );
}
