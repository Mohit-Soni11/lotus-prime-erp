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
  BackupCoordinator? _temporary;
  bool _waitingForGoogle = false;

  Future<BackupCoordinator> _driveForOwner() async {
    await AuthService()
        .backupAuthorization(freshOwner: widget.verifiedOwnerId!);
    final controller = await BackupRuntime.instance.coordinator();
    if (!controller.drive.auth.connected) {
      _temporary = controller;
      if (mounted) setState(() => _waitingForGoogle = true);
      controller.drive.auth.onBrowserApproval = () {
        if (mounted) {
          setState(() {
            _waitingForGoogle = false;
            _phase = 'Checking Google Drive access…';
          });
        }
      };
    }
    return controller;
  }

  Future<void> _cancel() async {
    if (_phase != null) {
      if (_waitingForGoogle) _temporary?.drive.auth.cancelSignIn();
      return;
    }
    setState(() => _phase = 'Closing recovery…');
    try {
      await _temporary?.drive.auth.forgetLocalConnection();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Could not clear the temporary connection. Retry closing recovery.';
          _phase = null;
        });
      }
    }
  }

  String? _error;
  bool _staged = false;
  ProjectBackupRecovery? _project;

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

  String _date(DateTime date) =>
      DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());

  BackupRecord? _latestDrive;
  Future<BackupRecord?> _choose(List<BackupRecord> records) async {
    if (!mounted) return null;
    _latestDrive = BackupRecord.latest(records);
    return showDialog<BackupRecord>(
        context: context,
        builder: (_) => DriveRecoveryPicker(records: records));
  }

  Future<List<String>?> _keys(
      {required bool googleOpen, BackupRecord? selected}) async {
    if (!mounted) return null;
    final uid = widget.verifiedOwnerId;
    final project = _project?.record;
    var projectImport = project != null &&
        selected != null &&
        project.id == selected.id &&
        project.sha256 == selected.sha256;
    final input = await requestBackupKey(context,
        allowMobile: uid != null,
        preferProject: projectImport,
        onProjectImport: kReleaseMode && uid != null && Platform.isWindows
            ? (value) => projectImport = value
            : null);
    if (!mounted || input == null) return null;
    if (uid == null || !MobileRecovery.isNumber(input)) return [input];
    setState(
        () => _phase = 'Checking mobile recovery with the owner accounts…');
    final session = await AuthService().backupAuthorization(freshOwner: uid);
    final service = (await _driveForOwner()).drive;
    final mobile = MobileRecovery(service, session);
    Future<List<String>> unlock() =>
        projectImport ? mobile.unlockProject(input) : mobile.unlock(input);
    if (googleOpen) return unlock();
    return CompanyRecovery.withVerifiedDrive(service, session.email, unlock,
        retainVerified: true);
  }

  Future<({List<String> keys, String subject})?> _automatic(
      BackupCoordinator controller) async {
    final session = await AuthService()
        .backupAuthorization(freshOwner: widget.verifiedOwnerId!);
    if (!mounted) return null;
    setState(() => _phase = 'Checking recovery for the verified owner…');
    final subject = controller.drive.auth.subject;
    if (subject == null || !controller.drive.auth.connected) return null;
    try {
      final keys =
          await MobileRecovery(controller.drive, session).restoreKeys();
      if (keys.isNotEmpty && controller.drive.auth.subject == subject) {
        return (keys: keys, subject: subject);
      }
    } catch (_) {
      // Older links and emergency recovery files are independent of this lookup.
    }
    return null;
  }

  Future<String?> _legacyProjectNumber() {
    var number = '';
    return showDialog<String>(
        context: context,
        builder: (dialog) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                  title: const Text('Older project backup'),
                  content: TextField(
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10)
                    ],
                    decoration: const InputDecoration(
                        labelText: 'Registered mobile number',
                        helperText:
                            'Automatic recovery unavailable. Enter 10 digits.'),
                    onChanged: (value) => update(() => number = value),
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: MobileRecovery.isNumber(number)
                            ? () => Navigator.pop(dialog, number)
                            : null,
                        child: const Text('Verify'))
                  ],
                )));
  }

  Future<void> _recover(bool drive, {ProjectBackupRecovery? project}) async {
    if (_phase != null) return;
    setState(() {
      _phase = 'Checking workspace…';
      _error = null;
    });
    File? file;
    String? automaticSubject;
    BackupRecord? selectedRecord;
    var automatic = false;
    List<String>? keys;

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
        final controller = await _driveForOwner();
        if (!mounted) return;
        final session = await AuthService()
            .backupAuthorization(freshOwner: widget.verifiedOwnerId!);
        final match = await CompanyRecovery.withVerifiedDrive(
            controller.drive, session.email, () => _automatic(controller),
            retainVerified: true);
        if (!mounted) return;
        automaticSubject = match?.subject;
        automatic = match != null;
        keys = match?.keys ?? const [];
        selectedRecord = project.record;
      } else if (drive) {
        final controller = await _driveForOwner();
        if (!mounted) return;
        file = await CompanyRecovery.fromDrive(controller.drive, widget.email!,
            (records) async {
          final selected = await _choose(records);
          if (selected == null || !mounted) return null;
          selectedRecord = selected;
          final match = await _automatic(controller);
          automaticSubject = match?.subject;
          automatic = match != null;
          keys =
              match?.keys ?? await _keys(googleOpen: true, selected: selected);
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
          final active = widget.verifiedOwnerId == null
              ? null
              : await BackupRuntime.instance.coordinator();
          final match = active == null ? null : await _automatic(active);
          automaticSubject = match?.subject;
          automatic = match != null;
          keys = match?.keys ??
              await _keys(googleOpen: active?.drive.auth.connected == true);
        }
      }
      if (file == null || keys == null || !mounted) {
        return;
      }
      setState(() => _phase = 'Checking owner, records and documents…');
      final source = file;
      Future<({RecoveryPreview value, String key})> verify(
              List<String> candidates) =>
          openWithRecoveryKeys(
              candidates,
              (key) => recovery.preview(source, key,
                  ownerId: widget.verifiedOwnerId,
                  verifiedSubject: automaticSubject));
      late final ({RecoveryPreview value, String key}) opened;
      try {
        opened = await verify(keys!);
      } on BackupKeyRequired {
        if (!mounted) return;
        if (project != null) {
          final number = await _legacyProjectNumber();
          if (number == null || !mounted) return;
          final controller = await _driveForOwner();
          opened = await project.open(
              recovery, controller.drive, widget.verifiedOwnerId!, number);
        } else {
          if (!automatic) rethrow;
          automaticSubject = null;
          final earlier =
              await _keys(googleOpen: true, selected: selectedRecord);
          if (earlier == null || !mounted) return;
          opened = await verify(earlier);
        }
      }
      final preview = opened.value;
      final key = opened.key;
      if (selectedRecord != null &&
          (selectedRecord!.id != preview.id ||
              selectedRecord!.sha256 != preview.review.digest)) {
        throw const FormatException(
            'The selected backup changed. Select it again.');
      }
      final known = _latestDrive;
      if (known != null && known.createdAt.isAfter(preview.created)) {
        throw StateError(
            'Drive has a newer backup. Review the latest backup to keep later payments and stock changes.');
      }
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
                                'Only records in this file will be restored. Check the date and balances. Lotus ERP will check ownership online after restart.'),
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
      if (widget.verifiedOwnerId != null) {
        await AuthService().prepareRestoreRestart();
      }
      if (widget.verifiedOwnerId != null &&
          (drive || project != null || automatic)) {
        final controller = await BackupRuntime.instance.coordinator();
        final subject = controller.drive.auth.subject;
        if (subject != null) {
          try {
            await controller.rememberRestoredDrive(subject);
          } catch (_) {
            // The staged copy is usable even if Drive preferences cannot be saved.
          }
        }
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
      _temporary?.drive.auth.onBrowserApproval = null;
      _waitingForGoogle = false;
      if (mounted) setState(() => _phase = null);
      if (drive && project == null && file != null && await file.exists()) {
        await file.delete();
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: _phase == null && !_staged && _temporary == null,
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
                          'Review with your verified Google account. Older backups may need your registered mobile number.'),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                          icon: const Icon(Icons.computer_outlined),
                          label: const Text('Review project backup'),
                          onPressed: _phase != null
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
                      _phase == null || _waitingForGoogle ? _cancel : null,
                  child: Text(
                      _waitingForGoogle ? 'Cancel Google sign-in' : 'Cancel')),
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
