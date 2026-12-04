import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/core/router/app_back_navigation.dart';
import 'package:lotus_erp/core/router/workspace_navigation.dart';
import 'package:lotus_erp/core/router/workspace_transition_page.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_source_navigation.dart';

void main() {
  testWidgets('invoice back returns to Cash Book, then dashboard',
      (tester) async {
    var dashboardMounts = 0;
    var cashBookMounts = 0;
    final router = GoRouter(initialLocation: RoutePaths.dashboard, routes: [
      GoRoute(
        path: RoutePaths.dashboard,
        pageBuilder: (context, state) => WorkspaceTransitionPage(
          key: state.pageKey,
          child: _MountProbe(
              onMount: () => dashboardMounts++,
              child: Scaffold(
                body: TextButton(
                  onPressed: () => WorkspaceNavigation.open(
                      context, RoutePaths.financeCashLedger),
                  child: const Text('Open Cash Book'),
                ),
              )),
        ),
      ),
      GoRoute(
        path: RoutePaths.financeCashLedger,
        pageBuilder: (context, state) => WorkspaceTransitionPage(
          key: state.pageKey,
          child: _MountProbe(
              onMount: () => cashBookMounts++,
              child: Scaffold(
                body: Column(children: [
                  TextButton(
                    onPressed: () => BankBookSourceNavigation.openLocation(
                        context,
                        BankBookSourceNavigation.salesInvoiceLocation(
                            'INV-42')),
                    child: const Text('Open cash invoice'),
                  ),
                  TextButton(
                    onPressed: () =>
                        AppBackNavigation.backOr(context, RoutePaths.dashboard),
                    child: const Text('Back from Cash Book'),
                  ),
                ]),
              )),
        ),
      ),
      GoRoute(
        path: RoutePaths.salesInvoiceCenter,
        pageBuilder: (context, state) => WorkspaceTransitionPage(
          key: state.pageKey,
          child: Scaffold(
              body: Column(children: [
            Text('Invoice ${state.uri.queryParameters['billNo']}'),
            TextButton(
              onPressed: () =>
                  AppBackNavigation.backOr(context, RoutePaths.dashboard),
              child: const Text('Back from invoice'),
            ),
          ])),
        ),
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Cash Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open cash invoice'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice INV-42'), findsOneWidget);
    await tester.tap(find.text('Back from invoice'));
    await tester.pumpAndSettle();
    expect(find.text('Open cash invoice'), findsOneWidget);
    expect(cashBookMounts, 1);
    await tester.tap(find.text('Back from Cash Book'));
    await tester.pumpAndSettle();
    expect(find.text('Open Cash Book'), findsOneWidget);
    expect(dashboardMounts, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
  });
}

class _MountProbe extends StatefulWidget {
  const _MountProbe({required this.onMount, required this.child});
  final VoidCallback onMount;
  final Widget child;

  @override
  State<_MountProbe> createState() => _MountProbeState();
}

class _MountProbeState extends State<_MountProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
