import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../application/backup_coordinator.dart';
import '../../../company_sync/application/sync_runtime.dart';

class BackupExitDialog extends StatefulWidget {
  const BackupExitDialog(
      {super.key, required this.controller, this.logout = false});
  final bool logout;
  final BackupCoordinator controller;
  @override
  State<BackupExitDialog> createState() => _BackupExitDialogState();
}

class _BackupExitDialogState extends State<BackupExitDialog> {
  String? _folder;
  String? _notice;
  bool _running = false;
  bool _confirmIncomplete = false;
  bool _driveFailed = false;
  bool _confirmLocalExit = false;

  late bool _checking;
  bool _showProgress = false;
  Timer? _delay;
  String get _action => widget.logout ? 'Log out' : 'Close';

  @override
  void initState() {
    super.initState();
    // Window close, Exit Application and logout use the same saved snapshot.
    // A pending Google sign-in must keep its cancel button accessible.
    _checking = !widget.controller.signingIn;
    if (_checking) {
      _delay = Timer(const Duration(milliseconds: 350), () {
        if (mounted && _checking) setState(() => _showProgress = true);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkLatest());
    }
  }

  void _whenIdle() {
    final c = widget.controller;
    if (c.busy && !c.signingIn) return;
    c.removeListener(_whenIdle);
    _checkLatest();
  }

  Future<void> _checkLatest() async {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    final c = widget.controller;
    // A scheduled backup may already be saving the last edit.
    if (c.busy && !c.signingIn) {
      c.addListener(_whenIdle);
      return;
    }
    final current = !c.signingIn && await c.isLogoutBackupCurrent();
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    if (c.busy && !c.signingIn) {
      c.addListener(_whenIdle);
      return;
    }
    _delay?.cancel();
    if (current || c.restorePending) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _checking = false);
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    widget.controller.removeListener(_whenIdle);
    super.dispose();
  }

  Future<void> _chooseFolder() async {
    final path = await FilePicker.platform
        .getDirectoryPath(dialogTitle: 'Choose a folder for this backup');
    if (!mounted || path == null) return;
    setState(() {
      _folder = path;
      _notice = null;
      _driveFailed = false;
      _confirmIncomplete = false;
      _confirmLocalExit = false;
    });
  }

  Future<void> _save(bool upload) async {
    if (_running) return;
    setState(() {
      _running = true;
      _notice = null;
    });
    try {
      final record = await widget.controller
          .backupForExit(uploadNow: upload, folder: _folder);
      if (!mounted) return;
      if (record.missingMediaCount > 0 && !_confirmIncomplete) {
        _notice =
            'Records saved. Missing original documents or photos: ${record.missingMediaCount}. Cancel to check them or confirm ${widget.logout ? "logout" : "closing"} with the available records.';
        _confirmIncomplete = true;
        return;
      }
      if (upload && record.driveId == null) {
        _driveFailed = true;
        _notice =
            'Local copy verified. Drive is pending. Retry now or ${_action.toLowerCase()} with your local copy.';
        return;
      }
      if (!_confirmLocalExit && !await SyncRuntime.instance.flushBeforeExit()) {
        _confirmLocalExit = true;
        _notice =
            'Local backup verified. Company sync is pending. ${widget.logout ? "Logging out" : "Closing"} keeps billing on this PC. Sign in here again to retry before transferring.';
        return;
      }
      if (!await widget.controller.isLogoutBackupCurrent(justSaved: record)) {
        _notice =
            'The latest records could not be confirmed in this backup. Check your files and retry before ${widget.logout ? "logging out" : "closing"}.';
        return;
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        _notice = error is StateError
            ? error.message
            : 'Could not verify a local backup. Check free space and folder access, then retry or choose another folder.';
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (_checking) {
      if (!_showProgress) return const SizedBox.shrink();
      return AlertDialog(
        title: const Text('Checking latest backup'),
        content: const SizedBox(width: 340, child: LinearProgressIndicator()),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'))
        ],
      );
    }
    final drive = c.settings!.googleDriveEnabled;
    return ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final busy = _running || c.busy;
          return PopScope(
              canPop: !_running,
              child: AlertDialog(
                icon: const Icon(Icons.backup_outlined, size: 32),
                title: Text(widget.logout
                    ? 'Back up and log out'
                    : 'Back up and close'),
                content: SizedBox(
                    width: 460,
                    child: SingleChildScrollView(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                          if (widget.logout)
                            const Padding(
                                padding: EdgeInsets.only(bottom: 10),
                                child: Text(
                                    'Back up your latest changes before logging out.')),
                          const Text(
                              'Save any unfinished bill first. This backup includes saved records only.'),
                          const SizedBox(height: 16),
                          Text(_folder ?? c.settings!.localFolder,
                              style: Theme.of(context).textTheme.bodyMedium),
                          Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                  onPressed: busy ? null : _chooseFolder,
                                  icon: const Icon(Icons.folder_open),
                                  label: const Text(
                                      'Change folder for this backup'))),
                          Text(drive
                              ? 'Local only will queue any pending Drive upload for the next connected session.'
                              : 'Google Drive backup is off. Keep a second copy and an emergency recovery file away from this PC.'),
                          if (c.pendingUploads > 0)
                            Text('Pending Drive backups: ${c.pendingUploads}'),
                          if (_notice != null) ...[
                            const SizedBox(height: 12),
                            Text(_notice!,
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.error))
                          ],
                          if (busy) ...[
                            const SizedBox(height: 16),
                            LinearProgressIndicator(value: c.progress),
                            Text(c.phase),
                            if (c.signingIn)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: c.cancelSignIn,
                                  icon: const Icon(Icons.close_rounded),
                                  label: const Text('Cancel Google sign-in'),
                                ),
                              )
                          ]
                        ]))),
                actions: [
                  TextButton(
                      onPressed: _running
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(c.signingIn && !widget.logout
                          ? 'Keep app open'
                          : 'Cancel')),
                  if (drive)
                    OutlinedButton(
                        onPressed: busy ? null : () => _save(true),
                        child: Text(_driveFailed
                            ? 'Retry Drive'
                            : 'Local + Drive & $_action')),
                  FilledButton(
                      onPressed: busy ? null : () => _save(false),
                      child: Text(_confirmLocalExit
                          ? '$_action with local backup'
                          : _confirmIncomplete
                              ? '$_action with available records'
                              : 'Local Backup & $_action'))
                ],
              ));
        });
  }
}
