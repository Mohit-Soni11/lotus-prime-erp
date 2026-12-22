import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/backup_cipher.dart';
import '../application/backup_coordinator.dart';
import 'mobile_recovery_dialog.dart';
import '../../../finance/ledger/data/ledger_reconciliation.dart';

class BackupProtectionPanel extends StatelessWidget {
  const BackupProtectionPanel(
      {super.key, required this.controller, required this.run});
  final BackupCoordinator controller;
  final Future<void> Function(Future<void> Function()) run;

  Future<void> _showKey(BuildContext context) async {
    final key = await controller.revealRecoveryKey();
    if (!context.mounted) return;
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const Text('Your backup recovery key'),
              content: SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text(
                            'Keep this key in a password manager or another safe place away from the backup. Anyone with the key and the file can read your records.'),
                        const SizedBox(height: 16),
                        SelectableText(key,
                            style: const TextStyle(
                                fontFamily: 'monospace', fontSize: 17)),
                        const SizedBox(height: 16),
                        const Text(
                            'Keep this for offline recovery or if you lose access to either account. A password reset alone cannot open a backup.'),
                      ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Close'))
              ],
            ));
  }

  Future<void> _review(BuildContext context) async {
    final report = await controller.reviewLedger();
    if (!context.mounted) return;
    await showDialog<void>(
        context: context,
        builder: (dialog) => LedgerReviewDialog(report: report));
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 16),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Recovery on another PC',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(controller.companyDriveConnected
                  ? 'Set up mobile recovery once per backup key. Use it online with the same owner and Google accounts. Keep your original key for offline recovery.'
                  : 'Connect your owner Google account to set up mobile recovery. Keep your original recovery key for offline recovery.'),
              const SizedBox(height: 12),
              Wrap(spacing: 12, runSpacing: 8, children: [
                FilledButton.icon(
                    onPressed: !controller.companyDriveConnected ||
                            controller.busy ||
                            controller.restorePending
                        ? null
                        : () => showDialog<void>(
                            context: context,
                            barrierDismissible: false,
                            builder: (_) =>
                                MobileRecoveryDialog(controller: controller)),
                    icon: const Icon(Icons.phonelink_lock_outlined),
                    label: const Text('Set up mobile recovery')),
                OutlinedButton.icon(
                    onPressed: controller.busy || controller.restorePending
                        ? null
                        : () => run(() => _showKey(context)),
                    icon: const Icon(Icons.key),
                    label: const Text('View recovery key')),
                FilledButton.tonalIcon(
                    onPressed: controller.busy || controller.restorePending
                        ? null
                        : () => run(() => _review(context)),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Check records')),
              ])
            ])),
      );
}

class LedgerReviewDialog extends StatelessWidget {
  const LedgerReviewDialog({super.key, required this.report});
  final LedgerReview report;
  @override
  Widget build(BuildContext context) {
    final groups = report.findings.entries.toList();
    return AlertDialog(
        title: Text(report.count == 0
            ? 'No mismatches detected'
            : '${report.count} items to review'),
        content: SizedBox(
            width: 580,
            height: 400,
            child: ListView.builder(
              itemCount: groups.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                          'Read-only check of both databases. Compare flagged references with original receipts and stock records before making corrections.\n\n'
                          '${report.records.entries.map((e) => "${e.key.replaceAll('_', ' ')}  ${e.value}").join("   ·   ")}'));
                }
                final group = groups[i - 1];
                return ExpansionTile(
                    title: Text('${group.key} (${group.value.length})'),
                    children: [
                      SizedBox(
                          height: (group.value.length * 44.0)
                              .clamp(44.0, 190.0)
                              .toDouble(),
                          child: ListView.builder(
                              primary: false,
                              itemCount: group.value.length,
                              itemBuilder: (_, j) => Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: SelectableText(group.value[j]))))
                    ]);
              },
            )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'))
        ]);
  }
}

Future<String?> requestBackupKey(BuildContext context,
    {bool allowMobile = false, ValueChanged<bool>? onProjectImport}) async {
  final form = GlobalKey<FormState>();
  var projectImport = false;
  String value = '';
  return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
              title: const Text('Unlock backup'),
              content: SizedBox(
                  width: 430,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(allowMobile
                        ? 'Enter the 10-digit number used during mobile recovery setup, or paste the original backup key. Mobile recovery requires the same Google account and internet.'
                        : 'Enter the original backup recovery key. For mobile recovery, sign in online with the owner account and connect Google Drive.'),
                    const SizedBox(height: 16),
                    Form(
                        key: form,
                        child: TextFormField(
                            obscureText: true,
                            autocorrect: false,
                            enableSuggestions: false,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(64)
                            ],
                            onChanged: (text) => value = text.trim(),
                            validator: (text) {
                              final entry = (text ?? '').trim();
                              if (allowMobile &&
                                  RegExp(r'^[0-9]{10}$').hasMatch(entry)) {
                                return null;
                              }
                              try {
                                BackupCipher.validate(entry);
                                return null;
                              } on BackupKeyRequired {
                                return allowMobile
                                    ? 'Use the enrolled 10 digits or the 44-character backup key. Your login password cannot unlock a backup.'
                                    : 'Paste the original 44-character backup key. Your login password cannot unlock a backup.';
                              }
                            },
                            decoration: InputDecoration(
                                errorMaxLines: 4,
                                labelText: allowMobile
                                    ? 'Mobile number or recovery key'
                                    : 'Backup recovery key',
                                border: const OutlineInputBorder()))),
                    if (allowMobile && onProjectImport != null)
                      StatefulBuilder(
                          builder: (context, update) => CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: projectImport,
                                title: const Text(
                                    'I set up mobile recovery in the project app'),
                                subtitle: const Text(
                                    'Use only for an earlier project backup with the same owner and Google account.'),
                                onChanged: (value) {
                                  update(() => projectImport = value ?? false);
                                  onProjectImport(projectImport);
                                },
                              ))
                  ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate()) {
                        Navigator.pop(dialog, value);
                      }
                    },
                    child: const Text('Verify'))
              ]));
}
