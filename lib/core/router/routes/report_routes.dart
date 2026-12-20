part of '../app_router.dart';

List<RouteBase> reportRoutes() => [
      workspaceRoute(
        path: RoutePaths.reportDayBook,
        rootNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => DayBookScreen(
          initialAction: state.uri.queryParameters['action'],
          exitAfterClose: state.uri.queryParameters['exitAfterClose'] == 'true',
          closingPeriod: state.extra is BusinessDayClosingPeriod
              ? state.extra as BusinessDayClosingPeriod
              : null,
          initialDate:
              DateTime.tryParse(state.uri.queryParameters['date'] ?? ''),
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.reportSales,
        builder: (context, state) => SalesReportScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.reportPurchase,
        builder: (context, state) => const CustomerMetalPurchaseLedgerScreen(
          title: 'Metal Purchase Report',
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerMetalCheckoutReport,
        builder: (context, state) => const CustomerMetalCheckoutReportScreen(),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerMetalPurchaseVoucher,
        builder: (context, state) {
          final voucherId = int.tryParse(
            state.pathParameters['voucherId'] ?? '',
          );
          if (voucherId == null) {
            return const CustomerMetalPurchaseLedgerScreen();
          }
          return CustomerMetalPurchaseVoucherDetailScreen(
            voucherId: voucherId,
            onBack: () => _goBackOr(
              context,
              RoutePaths.reportPurchase,
            ),
          );
        },
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.reportGst,
        builder: (context, state) => GstReportHubScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.billingSetup,
        builder: (context, state) => const BillingSetupWorkspaceScreen(),
      ),
      GoRoute(
        path: '${RoutePaths.settingsMetalCostAnalyser}/audit',
        redirect: (context, state) => RoutePaths.settingsMetalCostAnalyser,
      ),
    ];
