import 'dart:ui' show AppExitResponse;
import 'package:flutter/material.dart';
import '../../features/authentication/application/auth_service.dart';
import '../../features/settings/backup_restore/application/backup_runtime.dart';
import '../../features/settings/backup_restore/presentation/backup_exit_dialog.dart';

class BackupExitGuard extends StatefulWidget {
  const BackupExitGuard(
      {super.key, required this.child, required this.navigator});
  final Widget child;
  final GlobalKey<NavigatorState> navigator;
  static bool _prompting = false;

  static Future<bool> confirm(BuildContext context) async {
    if (_prompting) return false;
    _prompting = true;
    try {
      if (AuthService().currentUserId == null) return true;
      final backup = await BackupRuntime.instance.coordinator();
      if (backup.restorePending) return true;
      if (!context.mounted) return false;
      return await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (_) => BackupExitDialog(controller: backup)) ??
          false;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
            content: Text(
                'Could not open backup settings. Check storage and try again.')));
      }
      return false;
    } finally {
      _prompting = false;
    }
  }

  @override
  State<BackupExitGuard> createState() => _BackupExitGuardState();
}

class _BackupExitGuardState extends State<BackupExitGuard> {
  late final AppLifecycleListener _listener;
  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onExitRequested: _request);
  }

  Future<AppExitResponse> _request() async {
    final target = widget.navigator.currentState?.overlay?.context;
    if (target == null) return AppExitResponse.cancel;
    return await BackupExitGuard.confirm(target)
        ? AppExitResponse.exit
        : AppExitResponse.cancel;
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
