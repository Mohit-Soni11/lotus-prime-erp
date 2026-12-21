part of 'top_bar.dart';

extension _TopBarActions on _TopBarState {
  Widget _toolbar(BuildContext context, double width) {
    final narrow = width < LotusLayout.narrow;
    final wide = width >= 980;
    return Material(
        color: LotusColors.ink,
        child: Container(
          height: LotusLayout.header,
          padding: EdgeInsets.symmetric(horizontal: LotusLayout.inset(width)),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: LotusColors.outline))),
          child: Row(children: [
            if (width > 675) ...[
              const Icon(Icons.space_dashboard_rounded,
                  color: LotusColors.gold, size: 21),
              const SizedBox(width: 10)
            ],
            Expanded(
                flex: narrow ? 1 : 2,
                child: Semantics(
                    header: true,
                    child: ListenableBuilder(
                        listenable: SyncRuntime.instance,
                        builder: (context, _) {
                          final sync = SyncRuntime.instance;
                          final label = sync.error != null
                              ? 'Sync pending'
                              : sync.enabled && sync.busy
                                  ? 'Syncing'
                                  : AuthService().offline
                                      ? 'Offline'
                                      : '';
                          return Text(
                              label.isEmpty
                                  ? 'Dashboard'
                                  : 'Dashboard · $label',
                              style: width < 420
                                  ? LotusType.section
                                  : LotusType.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis);
                        }))),
            if (narrow)
              IconButton(
                  onPressed: widget.onSearch,
                  tooltip: 'Search (Ctrl+K)',
                  icon: const Icon(Icons.search_rounded,
                      color: LotusColors.label))
            else
              Expanded(flex: 4, child: _searchButton(wide)),
            SizedBox(width: narrow ? 0 : 14),
            if (width >= 760)
              FilledButton.icon(
                  onPressed: () => widget.onNavChange('New Sale'),
                  style: FilledButton.styleFrom(
                      backgroundColor: LotusColors.gold,
                      foregroundColor: LotusColors.canvas),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('New Sale'))
            else
              IconButton.filled(
                  onPressed: () => widget.onNavChange('New Sale'),
                  tooltip: 'New Sale',
                  style: IconButton.styleFrom(
                      backgroundColor: LotusColors.gold,
                      foregroundColor: LotusColors.canvas),
                  icon: const Icon(Icons.add_rounded)),
            SizedBox(width: narrow ? 4 : 14),
            PendingBackupButton(
              pending: BackupRuntime.instance.pendingUploads,
              onPressed: () => context.push(RoutePaths.settingsBackupRestore),
            ),
            SizedBox.square(
                dimension: 44,
                child: NotificationBellButton(
                    unreadCount:
                        _cachedNotifications.where((n) => !n.isRead).length,
                    onPressed: () => _showNotifications(context))),
            SizedBox(width: narrow ? 4 : 14),
            _profile(wide),
          ]),
        ));
  }

  Widget _searchButton(bool wide) => Material(
        color: LotusColors.canvas,
        shape: const RoundedRectangleBorder(
            borderRadius: LotusLayout.radius,
            side: BorderSide(color: LotusColors.outline)),
        child: InkWell(
          borderRadius: LotusLayout.radius,
          onTap: widget.onSearch,
          child: SizedBox(
              height: LotusLayout.control,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  const Icon(Icons.search_rounded,
                      color: LotusColors.heading, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(
                          wide
                              ? 'Search customers, invoices, Girvi…'
                              : 'Search',
                          style: LotusType.caption.copyWith(
                              fontSize: 14,
                              color: LotusColors.heading,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis)),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                          color: LotusColors.panel,
                          borderRadius: BorderRadius.circular(6)),
                      child: const Text('Ctrl K',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13))),
                ]),
              )),
        ),
      );

  Widget _profile(bool wide) {
    final user = widget.currentUser;
    final role = UserRole.fromString(user.role).label;
    return Semantics(
        button: true,
        label: 'Account menu, ${user.name}, $role',
        child: WorkspaceCardMotion(
          radius: LotusLayout.radius,
          accent: LotusColors.gold,
          child: Material(
            key: _profileKey,
            color: LotusColors.panel,
            shape: RoundedRectangleBorder(
                borderRadius: LotusLayout.radius,
                side: BorderSide(
                    color: LotusColors.gold.withValues(alpha: .75),
                    width: 1.3)),
            child: InkWell(
              onTap: _showProfileMenu,
              hoverColor: LotusColors.gold.withValues(alpha: .12),
              borderRadius: LotusLayout.radius,
              child: Container(
                height: 50,
                padding: EdgeInsets.symmetric(horizontal: wide ? 10 : 5),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(
                      radius: 17,
                      backgroundColor: LotusColors.gold,
                      child: FittedBox(
                          child: Text(user.initials,
                              style: DashboardPalette.body))),
                  if (wide) ...[
                    const SizedBox(width: 10),
                    ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 132),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                  child: Text(user.name,
                                      style: DashboardPalette.body
                                          .copyWith(color: Colors.white),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis)),
                              Flexible(
                                  child: Text(role,
                                      style: DashboardPalette.caption.copyWith(
                                          color: LotusColors.goldLight),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis)),
                            ])),
                    const SizedBox(width: 8),
                    const Icon(Icons.expand_more_rounded,
                        size: 18, color: LotusColors.gold),
                  ],
                ]),
              ),
            ),
          ),
        ));
  }
}
