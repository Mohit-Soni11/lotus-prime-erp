import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../constants/app_routes.dart';
import '../../theme/lotus_tokens.dart';
import 'sidebar/custom_sidebar.dart';
import 'application_exit_flow.dart';
import '../../features/business_day/data/business_day_repository.dart';
import '../../core/logging/app_logger.dart';

class AppShell extends StatefulWidget {
  final Widget child;

  const AppShell({
    super.key,
    required this.child,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _exitInProgress = false;

  @override
  void initState() {
    super.initState();
    _recordBusinessOpening();
  }

  Future<void> _recordBusinessOpening() async {
    try {
      await BusinessDayRepository.standard().activeDay(DateTime.now());
    } catch (error) {
      AppLogger.error('Business opening could not be recorded: $error');
    }
  }

  Future<void> _exitBusinessDay() async {
    if (_exitInProgress) return;
    _exitInProgress = true;
    try {
      await ApplicationExitFlow.run(context);
    } finally {
      _exitInProgress = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final shell =
        location == RoutePaths.dashboard || location == RoutePaths.settings;
    final drawer = shell &&
        MediaQuery.sizeOf(context).width < LotusLayout.drawerBreakpoint;
    return Scaffold(
      backgroundColor: LotusColors.canvas,
      drawer: drawer
          ? Drawer(
              backgroundColor: LotusColors.canvas,
              child: CustomSidebar(drawer: true, onExitApp: _exitBusinessDay))
          : null,
      appBar: drawer
          ? AppBar(
              title: const Text('LOTUS ERP', style: LotusType.section),
              toolbarHeight: 48,
              centerTitle: true)
          : null,
      body: Row(children: [
        if (shell && !drawer) ...[
          CustomSidebar(onExitApp: _exitBusinessDay),
          const VerticalDivider(width: 1, color: LotusColors.outline)
        ],
        // GoRouter owns the shell Navigator and its page transitions.
        Expanded(child: ClipRect(child: widget.child)),
      ]),
    );
  }
}
