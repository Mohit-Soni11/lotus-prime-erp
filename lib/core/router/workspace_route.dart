import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'workspace_transition_page.dart';

/// Opens workspaces above the shell without resizing the dashboard beneath.
GoRoute workspaceRoute({
  required String path,
  required GlobalKey<NavigatorState> rootNavigatorKey,
  required Widget Function(BuildContext, GoRouterState) builder,
}) =>
    GoRoute(
      path: path,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => WorkspaceTransitionPage(
        key: state.pageKey,
        child: builder(context, state),
      ),
    );

/// Invalid record links return to their directory before building a detail view.
GoRoute recordRoute({
  required String path,
  required String parameter,
  required String fallback,
  GlobalKey<NavigatorState>? rootNavigatorKey,
  required Widget Function(BuildContext, GoRouterState, int) builder,
}) {
  int? recordId(GoRouterState state) {
    final value =
        int.tryParse(state.pathParameters[parameter] ?? '', radix: 10);
    return value != null && value > 0 ? value : null;
  }

  return GoRoute(
    path: path,
    parentNavigatorKey: rootNavigatorKey,
    redirect: (_, state) => recordId(state) == null ? fallback : null,
    pageBuilder: (context, state) => WorkspaceTransitionPage(
      key: state.pageKey,
      child: builder(context, state, recordId(state)!),
    ),
  );
}
