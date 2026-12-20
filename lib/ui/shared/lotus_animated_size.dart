import 'package:flutter/material.dart';

/// A disabled transition must not restart an animation during layout.
class LotusAnimatedSize extends StatelessWidget {
  const LotusAnimatedSize({
    super.key,
    required this.duration,
    required this.child,
    this.alignment = Alignment.center,
    this.curve = Curves.easeOutCubic,
  });
  final Duration duration;
  final Widget child;
  final AlignmentGeometry alignment;
  final Curve curve;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || duration == Duration.zero) {
      return child;
    }
    return AnimatedSize(
        duration: duration, alignment: alignment, curve: curve, child: child);
  }
}
