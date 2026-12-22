import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../application/backup_runtime.dart';
import '../application/company_recovery.dart';
import '../application/mobile_recovery.dart';
import '../../../authentication/application/auth_service.dart';
import '../domain/backup_record.dart';
import 'backup_protection_panel.dart';
import 'drive_recovery_picker.dart';

class CompanyRecoveryDialog extends StatefulWidget {
  const CompanyRecoveryDialog({super.key, this.verifiedOwnerId, this.email});
  final String? verifiedOwnerId;
  final String? email;
  @override
  State<CompanyRecoveryDialog> createState() => _CompanyRecoveryDialogState();
}

class _CompanyRecoveryDialogState extends State<CompanyRecoveryDialog> {
  String? _phase;
  String? _error;
  bool _staged = false;
  String _date(DateTime date) =>
      DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());

  Future<BackupRecord?> _choose(List<BackupRecord> records) async {
    if (!mounted) return null;
    final selected = await showDialog<BackupRecord>(
        context: context,
        builder: (_) =>
            DriveRecoveryPicker(records: records, latestFirst: true));
    if (mounted && selected != null) {
      setState(() => _phase = 'Downloading and verifying your Drive backup…');
    }
    return selected;
  }

  Future<List<String>?> _keys({required bool googleOpen}) async {
    if (!mounted) return null;
    final uid = widget.verifiedOwnerId;
    final input = await requestBackupKey(context, allowMobile: uid != null);
    if (!mounted || input == null) return null;
    if (uid == null || !MobileRecovery.isNumber(input)) return [input];
    setState(
        () => _phase = 'Checking mobile recovery with the owner accounts…');
    final session = await AuthService().backupAuthorization(freshOwner: uid);
    final service = (await BackupRuntime.instance.coordinator()).drive;
    Future<List<String>> unlock() =>
        MobileRecovery(service, session).unlock(input);
    if (googleOpen) return unlock();
    return CompanyRecovery.withVerifiedDrive(service, session.email, unlock);
  }

  Future<void> _recover(bool drive) async {
    if (_phase != null) return;
    setState(() {
      _phase = 'Checking workspace…';
      _error = null;
    });
    File? file;
    List<String>? keys;
    try {
      if (_staged) {
        await BackupRuntime.instance.restartForRestore();
        return;
      }
      final recovery = await CompanyRecovery.open();
      if (!mounted) return;
      setState(() => _phase = drive
          ? 'Choose the verified Google account in your browser…'
          : 'Select your backup…');
      if (drive) {
        final controller = await BackupRuntime.instance.coordinator();
        file = await CompanyRecovery.fromDrive(controller.drive, widget.email!,
            (records) async {
          final selected = await _choose(records);
          if (selected == null) return null;
          keys = await _keys(googleOpen: true);
          if (keys == null || !mounted) return null;
          setState(
              () => _phase = 'Downloading and verifying your Drive backup…');
          return selected;
        });
      } else {
        final selection = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: const ['lotusbackup'],
            dialogTitle: 'Select encrypted Lotus ERP backup');
        final path = selection?.files.single.path;
        if (path != null) {
          file = File(path);
          keys = await _keys(googleOpen: false);
        }
      }
      if (file == null || keys == null || !mounted) return;
      setState(() => _phase = 'Checking owner, records and documents…');
      final source = file;
      final opened = await openWithRecoveryKeys(
          keys!,
          (key) =>
              recovery.preview(source, key, ownerId: widget.verifiedOwnerId));
      final preview = opened.value;
      final key = opened.key;
      if (!mounted) return;
      final approved = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
                  title: Text(preview.review.company),
                  content: SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Backup from ${_date(preview.created)}'),
                            const Divider(),
                            for (final item in {
                              'Invoices': preview.review.savedBills,
                              ...preview.review.saved.totals,
                              'Missing attachments': preview.missing
                            }.entries)
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(children: [
                                    Expanded(child: Text(item.key)),
                                    Text(NumberFormat('#,##,##0.##', 'en_IN')
                                        .format(item.value))
                                  ])),
                            const Divider(),
                            const Text(
                                'Only records in this file will be restored. Check the date and balances. Sign in online after restart to verify ownership.'),
                          ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const Text('Restore and restart'))
                  ]));
      if (approved != true || !mounted) return;
      setState(() => _phase = 'Preparing recovery…');
      await recovery.stage(file, key, preview);
      _staged = true;
      await BackupRuntime.instance.restartForRestore();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is FileSystemException
            ? 'Check the backup file and available disk space.'
            : error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _phase = null);
      if (drive && file != null && await file.exists()) await file.delete();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: _phase == null && !_staged,
      child: AlertDialog(
          icon: const Icon(Icons.restore_rounded),
          title: const Text('Recover company'),
          content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.verifiedOwnerId == null
                        ? 'Restore an encrypted local backup on an empty PC.'
                        : 'Account verified. No local company is linked on this PC.'),
                    const SizedBox(height: 10),
                    Text(widget.verifiedOwnerId == null
                        ? 'Use the original key for offline recovery. To use an enrolled mobile number, sign in online first.'
                        : 'Use your enrolled mobile number with the same Google account or enter the original recovery key. A password reset alone cannot unlock a backup.'),
                    if (_phase != null) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                      Text(_phase!)
                    ],
                    if (_error != null)
                      Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                  ]))),
          actions: [
            if (!_staged)
              TextButton(
                  onPressed:
                      _phase != null ? null : () => Navigator.pop(context),
                  child: const Text('Cancel')),
            if (!_staged && widget.verifiedOwnerId != null) ...[
              OutlinedButton(
                  onPressed: _phase != null ? null : () => _recover(false),
                  child: const Text('Local backup')),
              FilledButton.icon(
                  icon: const Icon(Icons.cloud_download_outlined),
                  onPressed: _phase != null ? null : () => _recover(true),
                  label: const Text('Find my Drive backup')),
            ] else
              FilledButton(
                  onPressed: _phase != null ? null : () => _recover(false),
                  child: Text(_staged ? 'Restart' : 'Local backup')),
          ]));
}
