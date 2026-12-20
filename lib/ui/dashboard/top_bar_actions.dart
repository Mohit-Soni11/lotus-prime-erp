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
                    child: Text('Dashboard',
                        style:
                            width < 420 ? LotusType.section : LotusType.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis))),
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
                      color: LotusColors.muted, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(
                          wide
                              ? 'Search customers, invoices, Girvi…'
                              : 'Search',
                          style: LotusType.caption.copyWith(fontSize: 13),
                          overflow: TextOverflow.ellipsis)),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                          color: LotusColors.panel,
                          borderRadius: BorderRadius.circular(6)),
                      child: const Text('Ctrl K', style: LotusType.caption)),
                ]),
              )),
        ),
      );

  Widget _profile(bool wide) {
    final user = widget.currentUser;
    final role = UserRole.fromString(user.role).label;
    return Tooltip(
        message: '§{user.name} · §role',
        child: InkWell(
          key: _profileKey,
          onTap: _showProfileMenu,
          borderRadius: LotusLayout.radius,
          child: SizedBox(
              height: 48,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    alignment: Alignment.center,
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: LotusColors.raised,
                        border: Border.all(color: LotusColors.outline)),
                    child: Text(user.initials,
                        style:
                            LotusType.label.copyWith(color: LotusColors.gold))),
                if (wide) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 124),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(user.name,
                                style: LotusType.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(role,
                                style: LotusType.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)
                          ])),
                  const SizedBox(width: 6),
                  const Icon(Icons.expand_more_rounded,
                      size: 16, color: LotusColors.muted),
                ],
              ])),
        ));
  }
}
