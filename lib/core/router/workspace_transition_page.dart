import 'package:go_router/go_router.dart';

import '../../theme/workspace_motion.dart';

class WorkspaceTransitionPage extends CustomTransitionPage<void> {
  const WorkspaceTransitionPage({
    required super.key,
    required super.child,
  }) : super(
          transitionDuration: WorkspaceMotion.duration,
          reverseTransitionDuration: WorkspaceMotion.duration,
          transitionsBuilder: WorkspaceMotion.build,
        );
}
