import 'sidebar_backup_card.dart';
import 'package:lotus_erp/ui/shared/lotus_animated_size.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../constants/app_routes.dart';
import '../../../core/router/workspace_navigation.dart';
import '../../../theme/lotus_tokens.dart';
import '../../../theme/sidebar/sidebar_theme.dart';

class CustomSidebar extends StatefulWidget {
  final String? activePageRouteId;
  final ValueChanged<String>? onPageSelected;
  final VoidCallback? onExitApp;
  final bool drawer;
  const CustomSidebar(
      {super.key,
      this.activePageRouteId,
      this.onPageSelected,
      this.onExitApp,
      this.drawer = false});
  @override
  State<CustomSidebar> createState() => _CustomSidebarState();
}

class _CustomSidebarState extends State<CustomSidebar> {
  bool _collapsed = false;
  String? _expanded;
  String get _active =>
      widget.activePageRouteId ??
      RouteMapper.toRouteId(GoRouterState.of(context).matchedLocation);

  void _navigate(String routeId) {
    if (widget.drawer) Scaffold.maybeOf(context)?.closeDrawer();
    if (widget.onPageSelected != null) {
      widget.onPageSelected!(routeId);
      return;
    }
    if (routeId == AppRoutes.exitAppRoute) {
      widget.onExitApp?.call();
      return;
    }
    if (routeId != _active) {
      WorkspaceNavigation.open(context, RouteMapper.toPath(routeId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = _collapsed ? LotusLayout.rail : LotusLayout.sidebar;
    return AnimatedContainer(
      width: widget.drawer ? null : width,
      duration: LotusLayout.transition(context),
      curve: Curves.easeOutCubic,
      child: Material(
          color: LotusColors.canvas,
          child: SafeArea(
              child: ClipRect(
                  child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: widget.drawer ? null : width,
            maxWidth: widget.drawer ? null : width,
            child: Column(children: [
              _header(),
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                      children: [
                    _link(AppRoutes.dashboardRoute, SidebarIcons.dashboard),
                    const SizedBox(height: 14),
                    if (!_collapsed)
                      Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 8, 10),
                          child: Text('WORKSPACES',
                              style: LotusType.caption.copyWith(
                                  color: LotusColors.gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5))),
                    for (final item in SidebarMenu.menuItems) _group(item),
                    const SizedBox(height: 16),
                    SidebarBackupCard(
                        collapsed: _collapsed,
                        onTap: () {
                          if (widget.drawer) {
                            Scaffold.maybeOf(context)?.closeDrawer();
                          }
                          context.push(RoutePaths.settingsBackupRestore);
                        }),
                  ])),
              const Divider(height: 1, color: LotusColors.outline),
              Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    _link(AppRoutes.settingsRoute, SidebarIcons.settings),
                    _link(AppRoutes.exitAppRoute, SidebarIcons.logout),
                  ])),
            ]),
          )))),
    );
  }

  Widget _header() => Container(
      height: LotusLayout.header,
      padding:
          EdgeInsets.only(left: _collapsed ? 0 : 18, right: _collapsed ? 0 : 8),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: LotusColors.outline))),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (!_collapsed) ...[
          const Icon(Icons.spa_outlined, size: 29, color: LotusColors.gold),
          const SizedBox(width: 10),
          Expanded(
              child: Text('LOTUS ERP',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LotusType.section.copyWith(letterSpacing: 1.1))),
        ],
        IconButton(
            tooltip: widget.drawer
                ? 'Close menu'
                : _collapsed
                    ? 'Expand sidebar'
                    : 'Collapse sidebar',
            onPressed: () {
              if (widget.drawer) {
                Scaffold.of(context).closeDrawer();
                return;
              }
              setState(() => _collapsed = !_collapsed);
            },
            icon: Icon(
                widget.drawer
                    ? Icons.close_rounded
                    : _collapsed
                        ? SidebarIcons.expand
                        : SidebarIcons.collapse,
                color: LotusColors.heading)),
      ]));

  Widget _group(SidebarItem group) {
    final active = group.subItems.any((e) => e.routeId == _active);
    final open = _expanded == group.title;
    if (_collapsed) {
      return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: PopupMenuButton<String>(
            tooltip: group.title,
            offset: const Offset(54, -40),
            onSelected: _navigate,
            itemBuilder: (_) => [
              for (final entry in group.subItems)
                PopupMenuItem(
                    value: entry.routeId, child: Text(entry.displayTitle))
            ],
            child: SizedBox(
                height: 46,
                child: Icon(group.icon,
                    size: 21,
                    color: active ? LotusColors.gold : LotusColors.heading)),
          ));
    }
    return Column(children: [
      Semantics(
          expanded: open,
          child: _tile(
              title: group.title,
              icon: group.icon,
              active: active || open,
              action: () =>
                  setState(() => _expanded = open ? null : group.title),
              trailing: AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: LotusLayout.transition(context),
                  child: const Icon(Icons.expand_more_rounded,
                      size: 17, color: LotusColors.heading)))),
      LotusAnimatedSize(
          alignment: Alignment.topCenter,
          curve: Curves.easeOutCubic,
          duration: LotusLayout.transition(context),
          child: open
              ? Padding(
                  padding: const EdgeInsets.only(left: 14, bottom: 4),
                  child: Column(children: [
                    for (final entry in group.subItems)
                      _tile(
                          title: entry.displayTitle,
                          active: entry.routeId == _active,
                          action: () => _navigate(entry.routeId)),
                  ]))
              : const SizedBox(width: double.infinity)),
    ]);
  }

  Widget _link(String id, IconData icon) => _tile(
      title: AppRoutes.getTitle(id),
      icon: icon,
      active: _active == id,
      action: () => _navigate(id));

  Widget _tile(
      {required String title,
      IconData? icon,
      required bool active,
      required VoidCallback action,
      Widget? trailing}) {
    final color = active ? LotusColors.gold : LotusColors.heading;
    final tile = Semantics(
        button: true,
        selected: active,
        child: Material(
          color: active
              ? LotusColors.gold.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: LotusLayout.radius,
          child: InkWell(
              onTap: action,
              borderRadius: LotusLayout.radius,
              child: Container(
                constraints: BoxConstraints(minHeight: icon == null ? 40 : 46),
                padding: EdgeInsets.symmetric(
                    horizontal: _collapsed ? 0 : 12, vertical: 8),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon ?? Icons.circle,
                      size: icon == null ? 5 : 20,
                      color: active ? color : LotusColors.heading),
                  if (!_collapsed) ...[
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(title,
                            style: LotusType.label.copyWith(
                                color: color,
                                fontSize: icon == null ? 13 : 14,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w700))),
                    if (trailing != null) trailing,
                  ],
                ]),
              )),
        ));
    return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: _collapsed ? Tooltip(message: title, child: tile) : tile);
  }
}
