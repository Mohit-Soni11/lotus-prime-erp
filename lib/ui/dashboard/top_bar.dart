import '../../theme/dashboard/dashboard_palette.dart';
import '../shared/workspace_card_motion.dart';
import 'dart:async';
import 'dart:io';
import 'package:go_router/go_router.dart';
import '../../constants/app_routes.dart';
import '../../features/settings/backup_restore/application/backup_runtime.dart';
import '../../features/settings/backup_restore/presentation/pending_backup_button.dart';
import '../../features/company_sync/presentation/cloud_sync_dialog.dart';
import '../../features/company_sync/application/sync_runtime.dart';
import '../auth/widgets/offline_access_dialog.dart';
import '../../features/authentication/application/auth_service.dart';
import '../../theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
import '../../theme/dashboard/topbar/topbar_theme.dart';
import '../../models/dashboard/user_profile.dart';
import '../../logic/dashboard/dashboard_repository.dart';
import '../../features/notifications/domain/notification_item.dart';
import '../../features/notifications/presentation/notification_center_screen.dart';
import '../../features/notifications/presentation/notification_view_state.dart';
import '../../features/notifications/presentation/widgets/notification_bell_button.dart';
import '../../core/router/notification_navigation.dart';
import '../../constants/enums.dart';
import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';
part 'top_bar_actions.dart';

class TopBar extends StatefulWidget {
  final Function(String) onNavChange;
  final UserProfile currentUser;
  final DashboardRepository repository;
  final VoidCallback onSearch;

  const TopBar({
    super.key,
    required this.onNavChange,
    required this.currentUser,
    required this.repository,
    required this.onSearch,
  });

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  final GlobalKey _profileKey = GlobalKey();
  List<NotificationItem> _cachedNotifications = [];
  StreamSubscription? _notifSubscription;

  Object? _notificationError;
  bool _notificationsOpen = false;
  final _notificationStorage = PageStorageBucket();
  final _notificationViewState = NotificationViewState();

  @override
  void initState() {
    super.initState();
    _notifSubscription = widget.repository.notificationsStream.listen((data) {
      if (mounted) {
        setState(() {
          _cachedNotifications = data;
          _notificationError = null;
        });
      }
    }, onError: (Object error) {
      if (mounted) setState(() => _notificationError = error);
    });

    widget.repository.loadNotifications(widget.currentUser.role);
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    super.dispose();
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
        if (Platform.isWindows)
          PopupMenuItem(
              value: 'cloud',
              child: Text(
                  SyncRuntime.instance.error != null
                      ? 'Cloud sync · Pending'
                      : 'Company cloud sync',
                  style: const TextStyle(color: Colors.white))),
        if (Platform.isWindows && !AuthService().offline)
          const PopupMenuItem(
              value: 'offline',
              child: Text('Windows Hello offline access',
                  style: TextStyle(color: Colors.white))),
        if (SyncRuntime.instance.enabled)
          const PopupMenuItem(
              value: 'transfer',
              child: Text('Transfer billing and sign out',
                  style: TextStyle(color: Colors.white))),
        const PopupMenuItem(
            value: "logout",
            child: Row(children: [
              Icon(Icons.logout, color: TopBarColors.notificationRed),
              SizedBox(width: 10),
              Text("Logout", style: TextStyle(color: Colors.white))
            ])),
      ],
    );

    if ((selectedValue == 'cloud' || selectedValue == 'transfer') && mounted) {
      await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) =>
              CloudSyncDialog(transfer: selectedValue == 'transfer'));
    }
    if (selectedValue == 'offline' && mounted) {
      final updated = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const OfflineAccessDialog());
      if (updated == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Offline access updated for this Windows account.')));
      }
    }
    if (selectedValue == "logout") {
      await AuthSessionController.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _toolbar(context, box.maxWidth));
}
