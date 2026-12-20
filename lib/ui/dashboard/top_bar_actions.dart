part of 'top_bar.dart';

extension _TopBarActions on _TopBarState {
  // --- Sub-Widgets (Branding, SearchBar, Actions) Same as before ---
  // (Assuming you have the buildBranding, buildAdvancedSearchBar, buildActions from your previous file.
  //  I kept the structure same, just logic updated above.)

  Widget _buildBranding() {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
              color: TopBarColors.sidebarLabelBg,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4))
              ]),
          child: const Icon(TopBarIcons.dashboard,
              color: TopBarColors.accentGold, size: 22),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("DASHBOARD",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Row(
              children: [
                FadeTransition(
                  opacity: _pulseAnimation,
                  child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: TopBarColors.systemOnline,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: TopBarColors.systemOnline, blurRadius: 6)
                          ])),
                ),
                const SizedBox(width: 8),
                const Text("System Online",
                    style: TextStyle(
                        color: TopBarColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            )
          ],
        )
      ],
    );
  }

  Widget _buildAdvancedSearchBar() {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        key: _searchBarKey,
        height: 50,
        constraints: const BoxConstraints(maxWidth: 600),
        decoration: BoxDecoration(
            color: TopBarColors.searchBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2)),
            ]),
        child: Row(
          children: [
            Material(
              color: Colors.transparent,
              child: PopupMenuButton<SearchScope>(
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                color: TopBarColors.background,
                onSelected: _onScopeChanged,
                itemBuilder: (context) => SearchScope.values
                    .map((scope) => PopupMenuItem(
                        value: scope,
                        child: Text(scope.label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))))
                    .toList(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(selectedScope.label,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                      const SizedBox(width: 6),
                      const Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.white54, size: 18),
                    ],
                  ),
                ),
              ),
            ),
            Container(
                width: 1,
                height: 20,
                color: Colors.white.withValues(alpha: 0.1)),
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15),
                cursorColor: TopBarColors.accentGold,
                keyboardType: _keyboardType,
                inputFormatters: _inputFormatters,
                decoration: InputDecoration(
                  hintText: _searchHintText,
                  hintStyle: TextStyle(
                      color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  isDense: true,
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _onSearchChanged(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                      color: TopBarColors.accentGold,
                      borderRadius: BorderRadius.circular(11),
                      gradient: const LinearGradient(
                          colors: [Color(0xFFD4AF37), Color(0xFFF9A825)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight)),
                  child: const Icon(TopBarIcons.search,
                      color: Colors.black, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, bool isDesktop) {
    return Row(
      children: [
        if (isDesktop)
          ElevatedButton(
            onPressed: () => widget.onNavChange("New Sale"),
            style: ElevatedButton.styleFrom(
                backgroundColor: TopBarColors.accentGold,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                shadowColor: TopBarColors.accentGold.withValues(alpha: 0.5),
                elevation: 8,
                minimumSize: const Size(0, 46)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(TopBarIcons.newSale, color: Colors.black, size: 18),
                SizedBox(width: 8),
                Text("NEW SALE",
                    style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ],
            ),
          ),
        const SizedBox(width: 20),
        AnimatedBuilder(
          animation: _bellController,
          builder: (context, child) {
            double offset = 0;
            if (_bellController.isAnimating) {
              offset = 4 *
                  (1 - _bellController.value) *
                  (0.5 - (0.5 - _bellController.value).abs()).sign;
            }
            return Transform.translate(offset: Offset(offset, 0), child: child);
          },
          child: NotificationBellButton(
            unreadCount: _cachedNotifications.where((n) => !n.isRead).length,
            onPressed: () => _showNotifications(context),
          ),
        ),
        const SizedBox(width: 20),
        _buildProfileCard(context),
      ],
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    bool isOwner = widget.currentUser.role == UserRole.owner.name;
    Color primaryColor =
        isOwner ? TopBarColors.accentGold : const Color(0xFF64B5F6);
    String roleDisplay = UserRole.fromString(widget.currentUser.role).label;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: AnimatedBuilder(
        animation: _profileGlowController,
        builder: (context, child) {
          double glowOpacity = 0.1 + (0.2 * _profileGlowController.value);
          double spread = 2 * _profileGlowController.value;

          return InkWell(
            onTap: () => _showProfileMenu(),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              key: _profileKey,
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  color: const Color(0xFF1A1D24),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  boxShadow: [
                    BoxShadow(
                        color: primaryColor.withValues(alpha: glowOpacity),
                        blurRadius: 12,
                        spreadRadius: spread)
                  ]),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(colors: [
                                  primaryColor,
                                  Colors.transparent
                                ]))),
                        CircleAvatar(
                            radius: 17,
                            backgroundColor: const Color(0xFF1A1D24),
                            child: CircleAvatar(
                                radius: 15,
                                backgroundColor: primaryColor,
                                child: Text(widget.currentUser.initials,
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900)))),
                        Positioned(
                            bottom: 1,
                            right: 1,
                            child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                    color: const Color(0xFF00E676),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: const Color(0xFF1A1D24),
                                        width: 1.5))))
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.currentUser.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              height: 1.0)),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              primaryColor,
                              primaryColor.withValues(alpha: 0.7)
                            ]),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                  color: primaryColor.withValues(alpha: 0.4),
                                  blurRadius: 4)
                            ]),
                        child: Text(roleDisplay,
                            style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                height: 1.0)),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.keyboard_arrow_down_rounded,
                      color: Colors.white54, size: 18),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
