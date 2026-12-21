import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../application/backup_runtime.dart';
import '../application/company_recovery.dart';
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
    return showDialog<BackupRecord>(
        context: context,
        builder: (_) => DriveRecoveryPicker(records: records));
  }

  Future<void> _recover(bool drive) async {
    if (_phase != null) return;
    setState(() {
      _phase = 'Checking workspace…';
      _error = null;
    });
    File? file;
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
        file = await CompanyRecovery.fromDrive(
            controller.drive, widget.email!, _choose);
      } else {
        final selection = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: const ['lotusbackup'],
            dialogTitle: 'Select encrypted Lotus ERP backup');
        final path = selection?.files.single.path;
        if (path != null) file = File(path);
      }
      if (file == null || !mounted) return;
      final key = await requestBackupKey(context);
      if (key == null || !mounted) return;
      setState(() => _phase = 'Checking owner, records and documents…');
      final preview =
          await recovery.preview(file, key, ownerId: widget.verifiedOwnerId);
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
                    const Text(
                        'You need the original backup recovery key. A password reset cannot replace it. Restoring a local file works offline. The first sign-in requires internet.'),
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
            if (!_staged && widget.verifiedOwnerId != null)
              OutlinedButton(
                  onPressed: _phase != null ? null : () => _recover(true),
                  child: const Text('Google Drive')),
            FilledButton(
                onPressed: _phase != null ? null : () => _recover(false),
                child: Text(_staged ? 'Restart' : 'Local backup')),
          ]));
}
