import 'package:flutter/material.dart';

/// Shared by declarative workspaces and local detail screens.
class WorkspaceMotion extends PageTransitionsBuilder {
  const WorkspaceMotion();
  static const duration = Duration(milliseconds: 260);
  static PageRouteBuilder<T> route<T>(
          {required RoutePageBuilder pageBuilder}) =>
      PageRouteBuilder<T>(
          pageBuilder: pageBuilder,
          transitionsBuilder: build,
          transitionDuration: duration,
          reverseTransitionDuration: duration);
  @override
  Duration get transitionDuration => duration;
  @override
  Duration get reverseTransitionDuration => duration;
  @override
  Widget buildTransitions<T>(
          PageRoute<T> route,
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child) =>
      build(context, animation, secondaryAnimation, child);

  static Widget build(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final progress = animation.drive(CurveTween(curve: Curves.easeInOutCubic));
    return FadeTransition(
        opacity: progress,
        child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(.012, 0), end: Offset.zero)
                    .animate(progress),
            child: child));
  }
}
