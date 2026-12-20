import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/dashboard/topbar/topbar_theme.dart';
import '../../models/dashboard/user_profile.dart';
import '../../logic/dashboard/dashboard_repository.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/notifications/presentation/notification_center_screen.dart';
import '../../features/notifications/presentation/notification_view_state.dart';
import '../../features/notifications/presentation/widgets/notification_bell_button.dart';
import '../../core/router/notification_navigation.dart';
import '../../models/dashboard/search_result.dart';
import '../../constants/enums.dart';
import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';
part 'top_bar_actions.dart';

class TopBar extends StatefulWidget {
  final Function(String) onNavChange;
  final UserProfile currentUser;
  final DashboardRepository repository;

  const TopBar({
    super.key,
    required this.onNavChange,
    required this.currentUser,
    required this.repository,
  });

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> with TickerProviderStateMixin {
  // --- STATE ---
  SearchScope selectedScope = SearchScope.all;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  // ðŸ”¥ SENIOR UPGRADE: Debounce Timer (Performance Saver)
  Timer? _debounce;

  // KEYS
  final GlobalKey _searchBarKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  List<NotificationItem> _cachedNotifications = [];
  StreamSubscription? _notifSubscription;
  Set<String> _lastUnreadKeys = {};
  Object? _notificationError;
  bool _notificationsOpen = false;
  final _notificationStorage = PageStorageBucket();
  final _notificationViewState = NotificationViewState();

  String _searchHintText = "Search here...";
  TextInputType _keyboardType = TextInputType.text;
  List<TextInputFormatter>? _inputFormatters;

  // --- ANIMATIONS ---
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _bellController;
  late AnimationController _profileGlowController;

  @override
  void initState() {
    super.initState();

    // 1. System Pulse (Online Indicator)
    _pulseController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController);

    // 2. Bell Animation
    _bellController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));

    // 3. Premium Profile Glow
    _profileGlowController =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat(reverse: true);

    _onScopeChanged(selectedScope);

    // Listener for Search
    _searchController.addListener(_onSearchChanged);

    // Focus Listener to close overlay
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        Future.delayed(
            const Duration(milliseconds: 200), () => _removeOverlay());
      }
    });

    // Real-time Notifications
    _notifSubscription = widget.repository.notificationsStream.listen((data) {
      if (mounted) {
        final unreadKeys = {
          for (final item in data)
            if (!item.isRead)
              '${item.eventKey ?? 'message:${item.id}'}:${item.title}:${item.desc}',
        };
        final hasNew = unreadKeys.difference(_lastUnreadKeys).isNotEmpty;
        _lastUnreadKeys = unreadKeys;
        setState(() {
          _cachedNotifications = data;
          _notificationError = null;
          if (hasNew) {
            _bellController.forward(from: 0);
          }
        });
      }
    }, onError: (Object error) {
      if (mounted) setState(() => _notificationError = error);
    });

    widget.repository.loadNotifications(widget.currentUser.role);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _pulseController.dispose();
    _bellController.dispose();
    _profileGlowController.dispose();
    _notifSubscription?.cancel();
    _debounce?.cancel(); // âœ… Clean up timer
    _removeOverlay();
    super.dispose();
  }

  // ==========================================
  // ðŸ”¥ SEARCH LOGIC (Optimized)
  // ==========================================
  void _onSearchChanged() {
    // 1. Agar debounce timer chal raha hai, to cancel karo
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    // 2. Naya timer shuru karo (500ms wait)
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_searchController.text.trim().isNotEmpty) {
        _showOverlay(); // Show Loading immediately
        _updateSearchResults(_searchController.text);
      } else {
        _removeOverlay();
      }
    });
  }

  void _updateSearchResults(String query) async {
    // Safety check
    if (!mounted) return;

    List<SearchResult> results = await widget.repository
        .searchUniversal(query, selectedScope, limit: 10);

    if (mounted && _overlayEntry != null) {
      // Refresh Overlay with Data
      _overlayEntry!.markNeedsBuild();
      _showOverlay(results: results, isLoading: false);
    }
  }

  void _showOverlay({List<SearchResult>? results, bool isLoading = true}) {
    // Remove existing to avoid duplicates
    _removeOverlay();

    final renderBox =
        _searchBarKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 55),
          child: Material(
            elevation: 10,
            borderRadius: BorderRadius.circular(16),
            color: Colors.transparent,
            child: _buildGlassOverlay(results ?? [], isLoading),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  Widget _buildGlassOverlay(List<SearchResult> results, bool isLoading) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
              color: TopBarColors.background.withValues(alpha: 0.95),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 10))
              ]),
          constraints: const BoxConstraints(maxHeight: 400),
          child: isLoading
              ? const SizedBox(
                  height: 100,
                  child: Center(
                      child: CircularProgressIndicator(
                          color: TopBarColors.accentGold)))
              : results.isEmpty
                  ? _buildNoResultsFound()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shrinkWrap: true,
                      itemCount: results.length,
                      separatorBuilder: (c, i) => Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.05)),
                      itemBuilder: (context, index) {
                        final item = results[index];
                        return ListTile(
                          hoverColor: Colors.white.withValues(alpha: 0.05),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: TopBarColors.accentGold
                                  .withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(_getIconForType(item.type),
                                color: TopBarColors.accentGold, size: 18),
                          ),
                          title: Text(item.title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14)),
                          subtitle: Text(item.subtitle,
                              style: const TextStyle(
                                  color: TopBarColors.textSecondary,
                                  fontSize: 12)),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded,
                              color: Colors.grey, size: 12),
                          onTap: () {
                            _searchController.clear();
                            _removeOverlay();
                            _searchFocusNode.unfocus();
                            // Navigate Logic Here if needed
                          },
                        );
                      },
                    ),
        ),
      ),
    );
  }

  Widget _buildNoResultsFound() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, color: Colors.white.withValues(alpha: 0.3)),
          const SizedBox(width: 10),
          Text("No results found",
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
        ],
      ),
    );
  }

  void _onScopeChanged(SearchScope value) {
    setState(() {
      selectedScope = value;
      if (value == SearchScope.mobile) {
        _searchHintText = "Enter Mobile Number...";
        _keyboardType = TextInputType.number;
        _inputFormatters = [FilteringTextInputFormatter.digitsOnly];
      } else {
        _searchHintText = "Search ${value.label}...";
        _keyboardType = TextInputType.text;
        _inputFormatters = [];
      }
    });
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'customer':
        return Icons.person;
      case 'invoice':
        return Icons.receipt_long;
      case 'loan':
        return Icons.diamond_outlined;
      default:
        return Icons.search;
    }
  }

  Future<void> _showNotifications(BuildContext context) async {
    if (_notificationsOpen) return;
    _notificationsOpen = true;
    try {
      widget.repository.loadNotifications(widget.currentUser.role);
      await NotificationNavigation.showCenter(
        context,
        onReturn: () =>
            widget.repository.loadNotifications(widget.currentUser.role),
        builder: (dialogContext) => PageStorage(
          bucket: _notificationStorage,
          child: NotificationCenterScreen(
            stream: widget.repository.notificationsStream,
            initialItems: _cachedNotifications,
            initialError: _notificationError,
            viewState: _notificationViewState,
            onMarkAllRead: () =>
                widget.repository.markAllRead(widget.currentUser.role),
            onClearMessages: widget.repository.clearNotifications,
            onRefresh: () =>
                widget.repository.loadNotifications(widget.currentUser.role),
            onMarkRead: widget.repository.markNotificationRead,
            onSelect: (item) => Navigator.pop(dialogContext, item),
          ),
        ),
      );
    } finally {
      _notificationsOpen = false;
    }
  }

  void _showProfileMenu() async {
    final RenderBox? button =
        _profileKey.currentContext?.findRenderObject() as RenderBox?;
    final OverlayState overlay = Overlay.of(context);

    if (button == null) return;

    final RenderBox overlayBox =
        overlay.context.findRenderObject() as RenderBox;

    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlayBox),
        button.localToGlobal(button.size.bottomRight(Offset.zero),
            ancestor: overlayBox),
      ),
      Offset.zero & overlayBox.size,
    );

    final String? selectedValue = await showMenu<String>(
      context: context,
      position: position,
      color: TopBarColors.sidebarLabelBg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      elevation: 10,
      items: [
        const PopupMenuItem(
            value: "logout",
            child: Row(children: [
              Icon(Icons.logout, color: TopBarColors.notificationRed),
              SizedBox(width: 10),
              Text("Logout", style: TextStyle(color: Colors.white))
            ])),
      ],
    );

    if (selectedValue == "logout") {
      await AuthSessionController.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      bool isDesktop = constraints.maxWidth > 900;

      return ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
          child: Container(
            height: TopBarStyles.height + 10,
            decoration: BoxDecoration(
              color: TopBarColors.background.withValues(alpha: 0.85),
              border: Border(
                  bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08), width: 1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildBranding(),
                Expanded(
                    child: Center(
                  child: isDesktop
                      ? _buildAdvancedSearchBar()
                      : InkWell(
                          onTap: () {
                            // Mobile Search Trigger
                            // Implement mobile specific search dialog if needed
                            _onSearchChanged();
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: TopBarColors.accentGold
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12)),
                            child: const Icon(TopBarIcons.search,
                                color: TopBarColors.accentGold),
                          ),
                        ),
                )),
                const SizedBox(width: 20),
                _buildActions(context, isDesktop),
              ],
            ),
          ),
        ),
      );
    });
  }
}
