import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../authentication/application/auth_session_controller.dart';
import '../application/sync_runtime.dart';

class CloudSyncDialog extends StatefulWidget {
  const CloudSyncDialog({super.key, this.transfer = false});
  final bool transfer;
  @override
  State<CloudSyncDialog> createState() => _CloudSyncDialogState();
}

class _CloudSyncDialogState extends State<CloudSyncDialog> {
  final runtime = SyncRuntime.instance;
  bool transferring = false;
  late bool confirm = widget.transfer && !runtime.needsReview;
  bool reviewed = false;
  Future<void> _send({bool transfer = false}) async {
    if (runtime.busy || transferring) return;
    setState(() => transferring = transfer);
    try {
      await runtime.send(
          enable: !runtime.enabled,
          release: transfer,
          approveRestore: reviewed);
    } catch (_) {
      if (!transfer) return;
      if (mounted) {
        await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialog) => AlertDialog(
                  title: const Text('Transfer needs verification'),
                  content: Text(
                      '${runtime.error ?? 'Connection interrupted.'} Sign in on this PC again before starting another bill.'),
                  actions: [
                    FilledButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Sign out safely'))
                  ],
                ));
      }
    } finally {
      if (transfer) {
        if (mounted) Navigator.pop(context);
        await AuthSessionController.instance.signOut();
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: runtime,
      builder: (context, _) {
        final busy = runtime.busy || transferring;
        final enabled = runtime.enabled;
        final time = runtime.lastSent;
        final error = runtime.error;
        return PopScope(
            canPop: !busy,
            child: AlertDialog(
              icon: Icon(
                  error != null
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_sync_outlined,
                  size: 34),
              title: Text(confirm
                  ? 'Transfer billing to another PC?'
                  : 'Company cloud sync'),
              content: SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        if (confirm)
                          const Text(
                              'Finish all bills first. Lotus ERP will verify your Google Drive copy and recent changes, stop billing here and sign you out. Use the same owner login and Google account on the next PC.'),
                        if (!confirm && !enabled)
                          const Text(
                              'Connect the owner’s Google Drive in Backup & Restore first. Drive stores the encrypted company copy and attachments. Firebase stores recent changes, sync keys and billing access. Keep a separate backup and its recovery key.'),
                        if (runtime.needsReview)
                          CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: reviewed,
                              onChanged: busy
                                  ? null
                                  : (value) =>
                                      setState(() => reviewed = value == true),
                              title: const Text(
                                  'I checked the restored stock, bills and payments. Replace the cloud copy with this PC’s records, even if older.')),
                        if (!confirm && enabled && !runtime.needsReview) ...[
                          Text('Billing is active on this PC',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(time == null
                              ? 'Checking local records…'
                              : 'Last successful sync · ${DateFormat('d MMM, h:mm:ss a').format(time)}'),
                          const SizedBox(height: 12),
                          const Text(
                              'Saved transactions queue automatically. This PC renews billing access online. Use Transfer billing for a planned move.'),
                          if (runtime.deadline != null) ...[
                            const Divider(),
                            Text(
                                'Offline billing until ${DateFormat('d MMM, h:mm:ss a').format(runtime.deadline!)}'),
                            const Text(
                                'A longer reservation delays lost laptop recovery. Enable Windows Hello separately to sign in offline.'),
                            TextButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => runtime.renew(reserveDay: true),
                                icon: const Icon(Icons.schedule),
                                label: const Text(
                                    'Reserve offline billing for 24 hours')),
                          ],
                        ],
                        if (!confirm) ...[
                          const SizedBox(height: 14),
                          const Text(
                              'One active billing PC per company. Keep a separate backup and its recovery key.'),
                        ],
                        if (error != null) ...[
                          const SizedBox(height: 12),
                          Text(error,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))
                        ],
                        if (busy) ...[
                          const SizedBox(height: 16),
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          Text(transferring
                              ? 'Verifying transfer…'
                              : 'Syncing records…')
                        ],
                      ]))),
              actions: [
                TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            if (confirm) {
                              setState(() => confirm = false);
                            } else {
                              Navigator.pop(context);
                            }
                          },
                    child: Text(confirm ? 'Back' : 'Close')),
                if (enabled && !confirm && !runtime.needsReview)
                  OutlinedButton(
                      onPressed:
                          busy ? null : () => setState(() => confirm = true),
                      child: const Text('Transfer billing')),
                FilledButton(
                    onPressed: busy || (runtime.needsReview && !reviewed)
                        ? null
                        : () => _send(transfer: confirm),
                    child: Text(runtime.needsReview
                        ? 'Replace cloud copy'
                        : confirm
                            ? 'Transfer and sign out'
                            : enabled
                                ? 'Sync now'
                                : 'Enable cloud sync'))
              ],
            ));
      });
}
