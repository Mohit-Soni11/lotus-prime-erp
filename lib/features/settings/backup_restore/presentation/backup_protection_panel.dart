import 'dart:io';
import '../../../company_sync/application/sync_runtime.dart';
import '../../../company_sync/presentation/cloud_sync_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/backup_cipher.dart';
import '../application/backup_coordinator.dart';
import 'mobile_recovery_dialog.dart';
import 'emergency_file_dialog.dart';
import '../../../finance/ledger/data/ledger_reconciliation.dart';

class BackupProtectionPanel extends StatelessWidget {
  const BackupProtectionPanel(
      {super.key, required this.controller, required this.run});
  final BackupCoordinator controller;
  final Future<void> Function(Future<void> Function()) run;

  Future<void> _export(BuildContext context) async {
    final saved = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => EmergencyFileDialog(exportFrom: controller));
    if (saved == 'saved' && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Emergency recovery file saved and verified.')));
    }
  }

  String get _status {
    if (!controller.companyDriveConnected) {
      return 'Connect the company Google account to resume automatic recovery.';
    }
    if (controller.settings?.googleDriveEnabled != true) {
      return 'Drive backup is off. Local recovery is available.';
    }
    return switch (controller.recoveryState) {
      RecoveryState.active =>
        'Active · Use the same Lotus ERP and Google accounts on another PC.',
      RecoveryState.checking => 'Verifying account recovery in the background…',
      RecoveryState.pending => 'Recovery will be checked after online sign-in.',
      RecoveryState.retry =>
        'Recovery pending. Check your connection. Lotus ERP will retry automatically.',
    };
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
              Text('Account & recovery',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(_status),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 8, children: [
                if (controller.recoveryMobile case final String number)
                  OutlinedButton.icon(
                      onPressed: controller.busy && !controller.backgroundBackup
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              builder: (dialog) => AlertDialog(
                                      title: const Text(
                                          'Registered recovery mobile'),
                                      content: Text(number),
                                      actions: [
                                        TextButton(
                                            onPressed: () =>
                                                Navigator.pop(dialog),
                                            child: const Text('Close'))
                                      ])),
                      icon: const Icon(Icons.phone_android),
                      label:
                          Text('View mobile · ••••••${number.substring(6)}')),
                if (controller.companyDriveConnected)
                  OutlinedButton(
                      onPressed: controller.busy ||
                              controller.restorePending ||
                              controller.recoveryState == RecoveryState.checking
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              builder: (_) =>
                                  MobileRecoveryDialog(controller: controller)),
                      child: const Text('Change mobile')),
                if (controller.companyDriveConnected &&
                    controller.recoveryState == RecoveryState.retry)
                  TextButton(
                      onPressed: () => controller.ensureRecovery(retry: true),
                      child: const Text('Retry recovery check')),
                if (Platform.isWindows)
                  ListenableBuilder(
                      listenable: SyncRuntime.instance,
                      builder: (context, _) {
                        final sync = SyncRuntime.instance;
                        return OutlinedButton.icon(
                          icon: Icon(sync.error != null
                              ? Icons.cloud_off_outlined
                              : Icons.sync),
                          label: Text(sync.needsReview
                              ? 'Review sync'
                              : sync.error != null
                                  ? 'Sync pending'
                                  : 'Company sync'),
                          onPressed:
                              controller.busy || controller.restorePending
                                  ? null
                                  : () => showDialog<void>(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (_) => const CloudSyncDialog()),
                        );
                      }),
                FilledButton.tonalIcon(
                    onPressed: controller.busy
                        ? null
                        : () => run(() => _review(context)),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Check records'))
              ]),
              ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Advanced recovery'),
                  children: [
                    ListTile(
                        title: const Text('Export emergency recovery file'),
                        subtitle:
                            const Text('For offline restore on another PC'),
                        leading: const Icon(Icons.save_alt),
                        enabled: !controller.busy && !controller.restorePending,
                        onTap: () => _export(context)),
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
    {bool allowMobile = false,
    ValueChanged<bool>? onProjectImport,
    bool preferProject = false}) async {
  final form = GlobalKey<FormState>();
  var projectImport = preferProject;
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
                        ? 'Automatic unlock is unavailable for this copy. Use your earlier recovery mobile with the same Google account, a recovery file or the original key.'
                        : 'Choose your emergency recovery file below or enter the original key. For Google recovery, sign in online.'),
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
                    onPressed: () async {
                      final key = await showDialog<String>(
                          context: dialog,
                          barrierDismissible: false,
                          builder: (_) => const EmergencyFileDialog());
                      if (key != null && dialog.mounted) {
                        Navigator.pop(dialog, key);
                      }
                    },
                    child: const Text('Use recovery file')),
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
