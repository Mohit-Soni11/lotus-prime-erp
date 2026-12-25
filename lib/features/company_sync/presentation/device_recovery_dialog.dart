import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../authentication/application/auth_service.dart';
import '../../authentication/domain/cloud_auth_gateway.dart';
import '../data/realtime_store.dart';
import '../data/sync_drive.dart';

class DeviceRecoveryDialog extends StatefulWidget {
  const DeviceRecoveryDialog(
      {super.key, required this.email, required this.auth});
  final String email;
  final AuthService auth;
  @override
  State<DeviceRecoveryDialog> createState() => _DeviceRecoveryDialogState();
}

class _DeviceRecoveryDialogState extends State<DeviceRecoveryDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  bool? _confirmedFreeze;
  String? _error;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_busy && widget.auth.recovery != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _timer?.cancel();
    super.dispose();
  }

  bool get _needsPassword =>
      widget.auth.recovery is! DriveRestoreRequired ||
      !widget.auth.canResumeLogin(widget.email);

  Future<void> _submit(bool freeze) async {
    if (_busy ||
        _confirmedFreeze != freeze ||
        (_needsPassword && _password.text.isEmpty)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final complete = await widget.auth
          .recoverDevice(widget.email, _password.text, freeze: freeze);
      if (complete && mounted) Navigator.pop(context, true);
    } catch (e) {
      _error = e is SyncFailure
          ? e.message
          : e is CloudAuthException
              ? e.message
              : 'Recovery paused. Check internet, free disk space and the latest company version. Sign in again.';
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _confirmedFreeze = null;
          _password.clear();
        });
      }
    }
  }

  String _date(int millis) => DateFormat('d MMM yyyy, h:mm:ss a')
      .format(DateTime.fromMillisecondsSinceEpoch(millis));
  @override
  Widget build(BuildContext context) {
    final head = widget.auth.recovery?.head;
    if (head == null) return const SizedBox.shrink();
    final left = head.until - DateTime.now().millisecondsSinceEpoch;
    final transfer = widget.auth.recovery is DriveRestoreRequired;
    final fromDrive = DriveReference.matches(head.chain.first);
    final waiting = !transfer && left > 0;
    final freeze = waiting && !head.frozen;
    return PopScope(
        canPop: !_busy,
        child: AlertDialog(
            icon: Icon(
                transfer
                    ? Icons.cloud_download_outlined
                    : Icons.phonelink_lock_outlined,
                size: 36),
            title: Text(transfer
                ? 'Business data found'
                : head.frozen
                    ? 'Previous laptop locked'
                    : 'Recover a lost or broken laptop'),
            content: SizedBox(
                width: 475,
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(widget.email,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(head.savedAt == 0
                          ? 'Legacy copy. Last sync time is unavailable.'
                          : 'Latest cloud copy · ${_date(head.savedAt)}'),
                      const Divider(),
                      if (fromDrive && !waiting)
                        const Text(
                            'Use the same Google account. Lotus ERP will verify the Drive copy and apply recent synced changes before restarting.'),
                      if (!transfer && !head.frozen)
                        const Text(
                            'For a planned move, cancel and use Transfer billing on the previous laptop.'),
                      if (waiting) ...[
                        const SizedBox(height: 10),
                        Text(
                            'Recovery available after ${_date(head.until)} · ${(left / 1000).ceil()} seconds remaining.'),
                        Text(head.frozen
                            ? 'Previous offline access must expire first. You can close this window and sign in later.'
                            : 'Locking stops further cloud uploads and renewals from the previous laptop. Its offline access must expire first.'),
                      ],
                      const SizedBox(height: 12),
                      if (!transfer)
                        const Text(
                            'Only synced records can be recovered. Reconcile any later sales, payments and physical stock before issuing bills. Keep the old device offline and preserve its files.'),
                      if (!transfer && head.until == 0)
                        const Text(
                            'An older version may still allow offline sales. Retire it before taking control.'),
                      if (!waiting || freeze) ...[
                        CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _confirmedFreeze == freeze,
                            onChanged: _busy
                                ? null
                                : (v) => setState(() => _confirmedFreeze =
                                    v == true ? freeze : null),
                            title: Text(transfer
                                ? 'Restore this company and move billing to this PC.'
                                : freeze
                                    ? 'Stop the previous laptop from syncing.'
                                    : 'I have stopped billing on the old laptop and will verify stock and receipts before selling.')),
                        if (_needsPassword)
                          TextField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: true,
                              enableSuggestions: false,
                              autocorrect: false,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                  labelText: 'Confirm owner password')),
                      ],
                      if (_busy) ...[
                        const LinearProgressIndicator(),
                        if (fromDrive && !freeze)
                          const Text(
                              'Check your browser for Google sign-in. Keep Lotus ERP open while the records are verified.'),
                      ],
                      if (_error != null)
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                    ]))),
            actions: [
              TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              if (!waiting || freeze)
                FilledButton(
                    onPressed: _busy ||
                            _confirmedFreeze != freeze ||
                            (_needsPassword && _password.text.isEmpty)
                        ? null
                        : () => _submit(freeze),
                    child: Text(transfer
                        ? 'Restore business data'
                        : freeze
                            ? 'Lock previous laptop'
                            : 'Recover and take control')),
            ]));
  }
}
