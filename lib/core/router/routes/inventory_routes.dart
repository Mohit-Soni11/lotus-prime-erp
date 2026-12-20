part of '../app_router.dart';

List<RouteBase> inventoryRoutes() => [
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockInventory,
        builder: (context, state) => InventoryScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
          initialMetalLabel: state.uri.queryParameters['metal'],
          initialBatchCode: state.uri.queryParameters['batch'],
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockSummary,
        builder: (context, state) => StockSummaryScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockActivity,
        builder: (context, state) => StockActivityScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockSearch,
        builder: (context, state) => StockSearchScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      GoRoute(
        path: RoutePaths.stockValuation,
        redirect: (context, state) => RoutePaths.settingsMetalCostAnalyser,
      ),
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockTransfer,
        builder: (context, state) => StockTransferScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
      workspaceRoute(
        path: RoutePaths.stockLowAlert,
        rootNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => LowStockAlertScreen(
          initialMetalType: switch (
              state.uri.queryParameters['metal']?.toLowerCase()) {
            'gold' => 'Gold',
            'silver' => 'Silver',
            _ => null,
          },
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
    ];
