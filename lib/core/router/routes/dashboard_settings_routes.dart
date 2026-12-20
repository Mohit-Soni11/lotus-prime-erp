part of '../app_router.dart';

List<RouteBase> dashboardSettingsRoutes() => [
      workspaceRoute(
        path: RoutePaths.settingsBackupRestore,
        rootNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => BackupRestoreScreen(
          onBack: () => _goBackOr(context, RoutePaths.settings),
        ),
      ),
      workspaceRoute(
        path: RoutePaths.metalRateMaster,
        rootNavigatorKey: _rootNavigatorKey,
        builder: (context, _) => MetalRateHubScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      GoRoute(
        path: RoutePaths.dashboard,
        builder: (context, state) => DashboardScreen(
          onNavigate: (routeId) => WorkspaceNavigation.open(
            context,
            RouteMapper.toPath(routeId),
          ),
          onOpenCustomer: (customerId) =>
              context.push<void>(PaymentStatusNavigation.customer(customerId)),
          onOpenInvoice: (billId, customerId) => context.push<void>(
            PaymentStatusNavigation.invoice(billId, customerId),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.settings,
        builder: (context, state) => SettingsScreen(
          onNavigate: (routeId) =>
              WorkspaceNavigation.open(context, RouteMapper.toPath(routeId)),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.printTemplates,
        builder: (context, state) => const PrintTemplatesScreen(),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.settingsMetalCostAnalyser,
        builder: (context, state) => MetalValuationDeskScreen(
          onBack: () => _goBackOr(context, RoutePaths.settings),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: '${RoutePaths.settingsMetalCostAnalyser}/metal/:metal',
        builder: (context, state) => MetalValuationGradeScreen(
          metalType: state.pathParameters['metal'] ?? '',
          onBack: () => context.go(RoutePaths.settingsMetalCostAnalyser),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path:
            '${RoutePaths.settingsMetalCostAnalyser}/metal/:metal/batch/:batch',
        builder: (context, state) {
          final metal = state.pathParameters['metal'] ?? '';
          return MetalValuationBatchDetailScreen(
            metalType: metal,
            batchCode: state.pathParameters['batch'] ?? '',
            onBack: () => context.go(
              '${RoutePaths.settingsMetalCostAnalyser}/metal/$metal',
            ),
          );
        },
      ),
    ];
