part of '../app_router.dart';

List<RouteBase> standaloneStockRoutes() => [
      workspaceRoute(
        rootNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.stockAdd,
        builder: (context, _) => AddStockHubScreen(
          onBack: () => _goBackOr(context, RoutePaths.dashboard),
        ),
      ),
    ];
