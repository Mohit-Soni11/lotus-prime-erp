import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/core/router/workspace_route.dart';
import 'package:lotus_erp/ui/startup/bootstrap_failure_app.dart';

void main() {
  testWidgets(
      'unavailable drive can be retried once at a time in a small window',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 240));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var retries = 0;
    final pending = Completer<void>();
    await tester.pumpWidget(BootstrapFailureApp(
        errorMessage: 'Business data is unavailable. ' * 10,
        onRetry: () {
          retries++;
          return pending.future;
        }));
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(retries, 1);
    expect(find.text('Checking drive…'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (pattern, parameter, fallback) in [
    (RoutePaths.customerProfile, 'id', RoutePaths.customerList),
    (RoutePaths.supplierProfile, 'id', RoutePaths.supplierList),
    (RoutePaths.girviAccountDetail, 'loanId', RoutePaths.girviList),
    (
      RoutePaths.customerMetalPurchaseVoucher,
      'voucherId',
      RoutePaths.reportPurchase
    ),
  ]) {
    testWidgets('invalid $pattern links return to their directory',
        (tester) async {
      final opened = <int>[];
      final router = GoRouter(initialLocation: fallback, routes: [
        GoRoute(path: fallback, builder: (_, __) => Text(fallback)),
        recordRoute(
            path: pattern,
            parameter: parameter,
            fallback: fallback,
            builder: (_, state, id) {
              opened.add(id);
              return Text('Record $id ${state.uri.queryParameters['source']}');
            }),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      for (final raw in ['bad', '-2', '0', '0x10', '9999999999999999999999']) {
        router.go(pattern.replaceFirst(':$parameter', raw));
        await tester.pumpAndSettle();
        expect(find.text(fallback), findsOneWidget);
        expect(opened, isEmpty);
      }
      router.go('${pattern.replaceFirst(':$parameter', '42')}?source=test');
      await tester.pumpAndSettle();
      expect(find.text('Record 42 test'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
