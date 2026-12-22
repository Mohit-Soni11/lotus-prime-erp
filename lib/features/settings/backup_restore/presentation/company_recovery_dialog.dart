import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../data/backup_cipher.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../application/backup_runtime.dart';
import '../application/backup_coordinator.dart';
import '../application/company_recovery.dart';
import '../application/mobile_recovery.dart';
import '../application/project_backup_recovery.dart';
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
  ProjectBackupRecovery? _project;
  final _number = TextEditingController();
  @override
  void initState() {
    super.initState();
    if (widget.verifiedOwnerId != null) {
      _findProject();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _phase == null) _recover(true);
      });
    }
  }

  Future<void> _findProject() async {
    try {
      final project = await ProjectBackupRecovery.discover();
      if (mounted && project != null) setState(() => _project = project);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not verify the project backup list. You can still select a local or Drive file.');
      }
    }
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  String _date(DateTime date) =>
      DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());

  Future<BackupRecord?> _choose(List<BackupRecord> records) async {
    if (!mounted) return null;
    return showDialog<BackupRecord>(
        context: context,
        builder: (_) =>
            DriveRecoveryPicker(records: records, latestFirst: true));
  }

  Future<List<String>?> _keys({required bool googleOpen}) async {
    if (!mounted) return null;
    final uid = widget.verifiedOwnerId;
    var projectImport = false;
    final input = await requestBackupKey(context,
        allowMobile: uid != null,
        onProjectImport: kReleaseMode && uid != null && Platform.isWindows
            ? (value) => projectImport = value
            : null);
    if (!mounted || input == null) return null;
    if (uid == null || !MobileRecovery.isNumber(input)) return [input];
    setState(
        () => _phase = 'Checking mobile recovery with the owner accounts…');
    final session = await AuthService().backupAuthorization(freshOwner: uid);
    final service = (await BackupRuntime.instance.coordinator()).drive;
    final mobile = MobileRecovery(service, session);
    Future<List<String>> unlock() =>
        projectImport ? mobile.unlockProject(input) : mobile.unlock(input);
    if (googleOpen) return unlock();
    return CompanyRecovery.withVerifiedDrive(service, session.email, unlock);
  }

  Future<void> _recover(bool drive, {ProjectBackupRecovery? project}) async {
    if (_phase != null) return;
    setState(() {
      _phase = 'Checking workspace…';
      _error = null;
    });
    File? file;
    BackupCoordinator? temporary;
    String? automaticSubject;
    var automatic = false;
    List<String>? keys;
    ({RecoveryPreview value, String key})? imported;
    try {
      if (_staged) {
        await BackupRuntime.instance.restartForRestore();
        return;
      }
      final recovery = await CompanyRecovery.open();
      if (!mounted) return;
      setState(() => _phase = drive || project != null
          ? 'Choose the verified Google account in your browser…'
          : 'Select your backup…');
      if (project != null) {
        file = project.file;
        final controller = await BackupRuntime.instance.coordinator();
        if (!mounted) return;
        if (!controller.drive.auth.connected) temporary = controller;
        imported = await project.open(
            recovery, controller.drive, widget.verifiedOwnerId!, _number.text);
      } else if (drive) {
        final controller = await BackupRuntime.instance.coordinator();
        if (!controller.drive.auth.connected) temporary = controller;
        file = await CompanyRecovery.fromDrive(controller.drive, widget.email!,
            (records) async {
          final selected = await _choose(records);
          if (selected == null) return null;
          final session = await AuthService().backupAuthorization(freshOwner: widget.verifiedOwnerId!);
          setState(() => _phase = 'Checking recovery for the verified owner…');
          try {
            keys = await MobileRecovery(controller.drive, session).ownerKeys();
          } catch (_) {
            // The local emergency file and earlier mobile links remain usable.
          }
          automatic = keys?.isNotEmpty == true;
          if (automatic) {
            automaticSubject = controller.drive.auth.subject;
            if (automaticSubject == null) throw StateError('Verify the owner Google account again.');
          } else {
            keys = await _keys(googleOpen: true);
          }
          if (keys == null || !mounted) return null;
          setState(
              () => _phase = 'Downloading and verifying your Drive backup…');
          return selected;
        }, retainVerified: true);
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
      if (file == null || (keys == null && imported == null) || !mounted) {
        return;
      }
      setState(() => _phase = 'Checking owner, records and documents…');
      final source = file;
      Future<({RecoveryPreview value, String key})> verify(List<String> candidates) =>
          openWithRecoveryKeys(candidates,
              (key) => recovery.preview(source, key, ownerId: widget.verifiedOwnerId,
                  verifiedSubject: automaticSubject));
      late final ({RecoveryPreview value, String key}) opened;
      try {
        opened = imported ?? await verify(keys!);
      } on BackupKeyRequired {
        if (!automatic || !mounted) rethrow;
        automaticSubject = null;
        final earlier = await _keys(googleOpen: true);
        if (earlier == null || !mounted) return;
        opened = await verify(earlier);
      }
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
      if (widget.verifiedOwnerId != null) {
        await AuthService()
            .backupAuthorization(freshOwner: widget.verifiedOwnerId!);
        if (!mounted) return;
      }
      setState(() => _phase = 'Preparing recovery…');
      await recovery.stage(file, key, preview);
      _staged = true;
      if ((drive || project != null) && temporary != null) {
        final subject = temporary.drive.auth.subject;
        if (subject != null) await temporary.rememberRestoredDrive(subject);
      }
      await BackupRuntime.instance.restartForRestore();
    } on BackupKeyRequired {
      if (mounted) {
        setState(() => _error =
            'This copy could not be unlocked. Select a backup created with the enrolled key, or enter the original backup key. Your login password cannot open the file.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is FileSystemException
            ? 'Check the backup file and available disk space.'
            : error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (!_staged && temporary != null && temporary.drive.auth.connected) {
        await temporary.drive.auth.forgetLocalConnection();
      }
      if (mounted) setState(() => _phase = null);
      if (drive && project == null && file != null && await file.exists()) {
        await file.delete();
      }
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
                        ? 'Use your emergency recovery file or original key offline. Sign in to use Google recovery.'
                        : 'Use your company Google account to review the latest backup. Earlier copies may need your registered mobile number or an emergency recovery file.'),
                    if (_project != null && !_staged) ...[
                      const Divider(height: 24),
                      Text('Project backup on this PC',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(_date(_project!.record.createdAt)),
                      const SizedBox(height: 6),
                      const Text(
                          'Use the saved Windows key and your original Google account. Enter the owner number saved in the backup. You can review the records before restoring.'),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _number,
                          enabled: _phase == null,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10)
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                              labelText: 'Registered mobile number',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                          icon: const Icon(Icons.computer_outlined),
                          label: const Text('Review project backup'),
                          onPressed: _phase != null ||
                                  !MobileRecovery.isNumber(_number.text)
                              ? null
                              : () => _recover(false, project: _project)),
                    ],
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
