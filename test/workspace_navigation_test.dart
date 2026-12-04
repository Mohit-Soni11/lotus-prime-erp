import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/core/router/app_back_navigation.dart';
import 'package:lotus_erp/core/router/workspace_navigation.dart';
import 'package:lotus_erp/core/router/workspace_transition_page.dart';

void main() {
  testWidgets('back returns to the mounted dashboard through the transition',
      (tester) async {
    var dashboardMounts = 0;
    final router = GoRouter(
      initialLocation: RoutePaths.dashboard,
      routes: [
        ShellRoute(
          pageBuilder: (context, state, child) => WorkspaceTransitionPage(
            key: state.pageKey,
            child: child,
          ),
          routes: [
            GoRoute(
              path: RoutePaths.dashboard,
              builder: (context, state) => _DashboardProbe(
                onMount: () => dashboardMounts++,
              ),
            ),
          ],
        ),
        GoRoute(
          path: RoutePaths.girviNew,
          pageBuilder: (context, state) => WorkspaceTransitionPage(
            key: state.pageKey,
            child: Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => WorkspaceNavigation.backTo(
                    context,
                    RoutePaths.dashboard,
                  ),
                  child: const Text('Back to Dashboard'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(dashboardMounts, 1);

    await tester.tap(find.text('Open Pledge'));
    await tester.pumpAndSettle();
    expect(find.text('Back to Dashboard'), findsOneWidget);

    await tester.tap(find.text('Back to Dashboard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Open Pledge'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(dashboardMounts, 1);
  });

  testWidgets('Bank Book back animates over the mounted dashboard',
      (tester) async {
    var dashboardMounts = 0;
    final router = GoRouter(
      initialLocation: RoutePaths.dashboard,
      routes: [
        ShellRoute(
          pageBuilder: (context, state, child) => WorkspaceTransitionPage(
            key: state.pageKey,
            child: child,
          ),
          routes: [
            GoRoute(
              path: RoutePaths.dashboard,
              builder: (context, state) => _DashboardProbe(
                onMount: () => dashboardMounts++,
                openPath: RoutePaths.financeBankBook,
                openLabel: 'Open Bank Book',
              ),
            ),
          ],
        ),
        GoRoute(
          path: RoutePaths.financeBankBook,
          pageBuilder: (context, state) => WorkspaceTransitionPage(
            key: state.pageKey,
            child: Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () =>
                      AppBackNavigation.backOr(context, RoutePaths.dashboard),
                  child: const Text('Back from Bank Book'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(dashboardMounts, 1);

    await tester.tap(find.text('Open Bank Book'));
    await tester.pumpAndSettle();
    expect(find.text('Back from Bank Book'), findsOneWidget);

    await tester.tap(find.text('Back from Bank Book'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Open Bank Book'), findsOneWidget);
    expect(dashboardMounts, 1);
    await tester.pumpAndSettle();
    expect(find.text('Back from Bank Book'), findsNothing);
  });
}

class _DashboardProbe extends StatefulWidget {
  const _DashboardProbe({
    required this.onMount,
    this.openPath = RoutePaths.girviNew,
    this.openLabel = 'Open Pledge',
  });

  final VoidCallback onMount;
  final String openPath;
  final String openLabel;

  @override
  State<_DashboardProbe> createState() => _DashboardProbeState();
}

class _DashboardProbeState extends State<_DashboardProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => WorkspaceNavigation.open(
            context,
            widget.openPath,
          ),
          child: Text(widget.openLabel),
        ),
      ),
    );
  }
}
