import '../../theme/dashboard/dashboard_palette.dart';
import '../shared/workspace_card_motion.dart';
import '../layout/backup_exit_guard.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import '../../constants/app_routes.dart';
import '../../features/settings/backup_restore/application/backup_runtime.dart';
import '../../features/settings/backup_restore/presentation/pending_backup_button.dart';
import '../../features/company_sync/application/sync_runtime.dart';
import '../../features/authentication/application/auth_service.dart';
import '../../theme/lotus_tokens.dart';
import 'package:flutter/material.dart';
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
  void didUpdateWidget(TopBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.role != widget.currentUser.role) {
      widget.repository.loadNotifications(widget.currentUser.role);
    }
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
      unawaited(BackupRuntime.instance.checkReminder());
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
            onBackup: BackupRuntime.instance.backUpFromReminder,
            onRefresh: () async {
              await BackupRuntime.instance.checkReminder(refresh: true);
              await widget.repository
                  .loadNotifications(widget.currentUser.role);
            },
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

    final anchor = button.localToGlobal(
      button.size.bottomRight(Offset.zero) + const Offset(0, 6),
      ancestor: overlayBox,
    );
    final selectedValue = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
          anchor & Size.zero, Offset.zero & overlayBox.size),
      constraints: const BoxConstraints(minWidth: 152, maxWidth: 220),
      menuPadding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: LotusColors.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: LotusColors.outline),
      ),
      elevation: 8,
      items: const [
        PopupMenuItem<String>(
          value: 'logout',
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.logout_rounded, color: LotusColors.critical, size: 20),
              SizedBox(width: 12),
              Text('Logout',
                  style: TextStyle(
                    color: LotusColors.heading,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  )),
            ],
          ),
        ),
      ],
    );

    if (selectedValue == "logout" &&
        mounted &&
        await BackupExitGuard.confirm(context, logout: true)) {
      await AuthSessionController.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _toolbar(context, box.maxWidth));
}
