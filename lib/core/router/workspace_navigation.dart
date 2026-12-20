import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../constants/app_routes.dart';

/// Keep the sidebar and the originating dashboard or settings page mounted
/// while full-window workspaces animate above them.
abstract final class WorkspaceNavigation {
  static void open(BuildContext context, String location) {
    final path = Uri.parse(location).path;
    if (path == RoutePaths.dashboard || path == RoutePaths.settings) {
      context.go(location);
    } else {
      context.push<void>(location);
    }
  }

  static void backTo(BuildContext context, String fallbackPath) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackPath);
    }
  }
}
