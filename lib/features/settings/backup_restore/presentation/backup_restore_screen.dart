import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../application/backup_coordinator.dart';
import '../application/backup_runtime.dart';
import '../application/mobile_recovery.dart';
import '../application/windows_backup_task.dart';
import '../data/backup_archive_service.dart';
import '../data/restore_review.dart';
import '../data/backup_file_safety.dart';
import '../domain/backup_record.dart';
import 'backup_destination_panels.dart';
import 'backup_protection_panel.dart';
import 'restore_comparison.dart';
import '../data/backup_cipher.dart';
import 'backup_history_panel.dart';
import '../data/backup_folder_catalog.dart';
import 'backup_folder_browser.dart';
import 'backup_restore_source_dialog.dart';
import 'backup_schedule_panel.dart';
import 'backup_workspace_app_bar.dart';
import 'backup_workspace_theme.dart';
import 'backup_workspace_status.dart';
import 'google_recovery_password_dialog.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, required this.onBack, this.controller});
  final VoidCallback onBack;
  final BackupCoordinator? controller;
  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  late Future<BackupCoordinator> _loading = _load();
  String? _notice;
  bool _noticeError = false;

  Future<void> _connectGoogleForBackupAndRecovery(BackupCoordinator controller,
      {required bool connectDrive}) async {
    if (controller.recoveryLinker == null) {
      await _action(() => controller.connectGoogle(),
          success: 'Google Drive backup connected.');
      return;
    }
    if (connectDrive && !controller.drive.auth.configured) {
      _showNotice('Google Drive is unavailable in this build.', error: true);
      return;
    }
    if (connectDrive && controller.ownerAuth != null) {
      final user = await controller.ownerAuth!.getUserDetails();
      if (!mounted) return;
      if (user != null &&
          await controller.ownerAuth!.isRecoveryLinkedToGoogle()) {
        if (!mounted) return;
        await _action(() => controller.reconnectOwnerDrive(),
            success: 'Company Google Drive connected.');
        return;
      }
    }
    if (!mounted) return;
    var enableBackup = false;
    final password = await showGoogleRecoveryPasswordDialog(context,
        onEnableBackup: connectDrive && !controller.settings!.googleDriveEnabled
            ? (enabled) => enableBackup = enabled
            : null);
    if (password == null || !mounted) return;
    await _action(
        () => connectDrive
            ? controller.connectGoogle(
                recoveryPassword: password, enableBackup: enableBackup)
            : controller.linkConnectedGoogleForRecovery(password),
        success: enableBackup || controller.settings!.googleDriveEnabled
            ? 'Google Drive backup enabled. Select Back Up Now to verify a new copy.'
            : 'Google account connected. Select Enable Drive backup to include it in backups.');
  }

  void _showNotice(String? message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _notice = message;
      _noticeError = error;
    });
  }

  String _errorMessage(Object error) => error
      .toString()
      .replaceFirst('Bad state: ', '')
      .replaceFirst('FormatException: ', '');

  List<BackupRecord> _recoveryRecords(BackupCoordinator controller) {
    final byId = <String, BackupRecord>{
      for (final record in controller.records)
        record.id:
            record.id == controller.uploadingId && record.cloudError != null
                ? record.localOnly
                : record,
    };
    for (final cloudRecord in controller.cloudRecords) {
      final saved = byId[cloudRecord.id];
      if (saved == null) {
        byId[cloudRecord.id] = cloudRecord;
      }
    }
    final records = byId.values.toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return records;
  }

  Future<BackupCoordinator> _load() async {
    final controller =
        widget.controller ?? await BackupRuntime.instance.coordinator();
    try {
      await controller.refreshCompanyConnection();
    } catch (_) {
      _showNotice(
          'Could not check the Google account. Local backup is still available. Reopen settings to retry.',
          error: true);
      return controller;
    }
    if (widget.controller == null &&
        controller.companyDriveConnected &&
        !controller.busy &&
        !controller.restorePending) {
      // Show cached local history immediately, while checking live Drive status.
      unawaited(controller.checkDriveHistory().whenComplete(() async {
        if (controller.settings?.googleDriveEnabled == true) {
          await controller.ensureRecovery();
        }
      }));
    }
    return controller;
  }

  Future<void> _action(Future<void> Function() action,
      {String? success}) async {
    _showNotice(null);
    try {
      await action();
      if (success != null && (await _loading).error == null) {
        _showNotice(success);
      }
    } catch (error) {
      if ((await _loading).error == null) {
        _showNotice(_errorMessage(error), error: true);
      }
    }
  }

  Future<void> _pickLocal(BackupCoordinator controller) async {
    final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['lotusbackup'],
        dialogTitle: 'Select Lotus ERP Backup');
    final path = result?.files.single.path;
    if (path != null) await _restore(controller, file: File(path));
  }

  Future<void> _restore(BackupCoordinator controller,
      {File? file, BackupRecord? record, bool browse = false}) async {
    _showNotice(null);
    VerifiedBackup? preview;
    File? downloaded;
    try {
      BackupRestoreSource? restoreSource;
      if (file == null) {
        restoreSource = await selectBackupRestoreSource(context, record!,
            googleDriveConnected: controller.companyDriveConnected,
            browse: browse);
        if (restoreSource == null || !mounted) return;
      }
      final source = file ??
          (restoreSource == BackupRestoreSource.local
              ? File(record!.localPath!)
              : downloaded = await controller.download(record!));
      String? recoveryKey;
      try {
        preview = await controller.inspect(source);
      } on BackupKeyRequired {
        if (!mounted) return;
        final candidates = <String>[];
        if (controller.companyDriveConnected) {
          try {
            candidates.addAll(await controller.automaticKeys());
          } catch (_) {
            // An offline emergency file can still open an older copy.
          }
        }
        try {
          final result = await openWithRecoveryKeys(candidates,
              (key) => controller.inspect(source, recoveryKey: key));
          preview = result.value;
          recoveryKey = result.key;
        } on BackupKeyRequired {
          if (!mounted) return;
          final input = await requestBackupKey(context,
              allowMobile: controller.companyDriveConnected);
          if (input == null || !mounted) return;
          final keys =
              MobileRecovery.isNumber(input) && controller.companyDriveConnected
                  ? await controller.mobileKeys(input)
                  : [input];
          final opened = await openWithRecoveryKeys(
              keys, (key) => controller.inspect(source, recoveryKey: key));
          preview = opened.value;
          recoveryKey = opened.key;
        }
      }
      if (!mounted) return;
      final review =
          await RestoreReview.read(controller.locations, preview, source);
      if (record != null &&
          (record.id != preview.id || record.sha256 != review.digest)) {
        throw const FormatException(
            'The selected copy has changed. Select the original backup or refresh Drive.');
      }
      if (browse) {
        if (!mounted) return;
        final business = controller.locations.resources
            .singleWhere((r) => r.id == 'business');
        final catalog = BackupFolderCatalog(preview.resourcePath(business));
        final created = preview.createdAt;
        final issues = [
          ...(preview.manifest['missingIssuedDocuments'] as List? ?? [])
              .cast<String>(),
          ...(preview.manifest['missingMedia'] as List? ?? []).cast<String>()
        ];
        await showDialog<void>(
            context: context,
            builder: (dialogContext) => Theme(
                data: BackupWorkspaceTheme.of(dialogContext),
                child: BackupFolderBrowser(
                    catalog: catalog, created: created, missing: issues)));
        return;
      }
      final newer = _recoveryRecords(controller)
          .any((r) => r.createdAt.isAfter(preview!.createdAt));
      if (!mounted) return;
      var allowReplace = false;
      var confirmedDifference = false;
      final needsReview = newer || review.differs;
      final approved = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => Theme(
              data: BackupWorkspaceTheme.of(dialogContext),
              child: StatefulBuilder(
                  builder: (context, update) => AlertDialog(
                        title: const Text('Restore This Backup?'),
                        content: SizedBox(
                            width: 520,
                            child: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(review.company),
                                  RestoreComparison(review: review),
                                  if (newer ||
                                      review.currentBills > review.savedBills)
                                    const Text(
                                        'Newer records may be available. Cancel to select a more recent backup.',
                                        style: TextStyle(
                                            color: BackupWorkspaceTheme.amber)),
                                  Text(
                                      'Created: ${DateFormat('d MMM yyyy, h:mm a').format(preview!.createdAt.toLocal())}'),
                                  const SizedBox(height: 8),
                                  Text(
                                      'Source: ${restoreSource == BackupRestoreSource.googleDrive ? 'Google Drive' : 'Local Backup'}'),
                                  const SizedBox(height: 8),
                                  Text(
                                      '${preview.fileCount} files verified · Databases checked'),
                                  if ((preview.manifest['missingMedia']
                                              as List? ??
                                          [])
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                        '${(preview.manifest['missingMedia'] as List).length} linked media files were missing when this backup was created and cannot be restored.',
                                        style: const TextStyle(
                                            color: BackupWorkspaceTheme.amber)),
                                  ],
                                  if ((preview.manifest[
                                                  'missingIssuedDocuments']
                                              as List? ??
                                          [])
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                        '${(preview.manifest['missingIssuedDocuments'] as List).length} original invoice PDFs were missing or unreadable when this backup was created. They cannot be restored from it.',
                                        style: const TextStyle(
                                            color: BackupWorkspaceTheme.amber)),
                                    const SizedBox(height: 4),
                                    Text(
                                        (preview.manifest[
                                                    'missingIssuedDocuments']
                                                as List)
                                            .take(5)
                                            .join('\n'),
                                        style: const TextStyle(
                                            color: BackupWorkspaceTheme.amber)),
                                    if ((preview.manifest[
                                                    'missingIssuedDocuments']
                                                as List)
                                            .length >
                                        5)
                                      Text(
                                          '...and ${(preview.manifest['missingIssuedDocuments'] as List).length - 5} more',
                                          style: const TextStyle(
                                              color:
                                                  BackupWorkspaceTheme.amber)),
                                  ],
                                  if (!preview.manifest.containsKey(
                                      'missingIssuedDocuments')) ...[
                                    const SizedBox(height: 10),
                                    const Text(
                                        'This older backup was created before invoice PDF completeness checks. Confirm its original PDFs before restoring.',
                                        style: TextStyle(
                                            color: BackupWorkspaceTheme.amber)),
                                  ],
                                  const SizedBox(height: 16),
                                  const Text(
                                      'This replaces the current business records, shop settings, photos and documents with this backup.'),
                                  const SizedBox(height: 12),
                                  const Text(
                                      'A verified recovery backup of your current data will be kept locally before anything is replaced.'),
                                  const SizedBox(height: 12),
                                  const Text(
                                      'Lotus ERP will reopen. Sign in using your current company password.'),
                                  if (needsReview)
                                    TextField(
                                      enableSuggestions: false,
                                      autocorrect: false,
                                      decoration: const InputDecoration(
                                          labelText:
                                              'Type RESTORE to replace different records'),
                                      onChanged: (value) => update(() =>
                                          confirmedDifference =
                                              value == 'RESTORE'),
                                    ),
                                  CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      value: allowReplace,
                                      title: const Text(
                                          'I understand that payments, stock changes and other entries after this snapshot will not carry over.'),
                                      onChanged: (value) => update(
                                          () => allowReplace = value ?? false)),
                                ]))),
                        actions: [
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel')),
                          FilledButton.icon(
                              onPressed: allowReplace &&
                                      (!needsReview || confirmedDifference)
                                  ? () => Navigator.pop(dialogContext, true)
                                  : null,
                              icon: const Icon(Icons.restore_rounded, size: 18),
                              label: const Text('Restore Backup'))
                        ],
                      ))));
      if (approved != true) return;
      await controller.prepareRestore(source,
          recoveryKey: recoveryKey,
          expectedId: preview.id,
          currentFingerprint: review.current.fingerprint,
          expectedHash: review.digest);
      await deleteBackupEntity(preview.directory.path);
      preview = null;
      if (downloaded != null && await downloaded.exists()) {
        await downloaded.delete();
        downloaded = null;
      }
      await BackupRuntime.instance.restartForRestore();
    } catch (error) {
      if (controller.error == null) {
        _showNotice(_errorMessage(error), error: true);
      }
    } finally {
      if (preview != null) await deleteBackupEntity(preview.directory.path);
      if (downloaded != null && await downloaded.exists()) {
        await downloaded.delete();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: BackupWorkspaceTheme.of(context),
      child: FutureBuilder<BackupCoordinator>(
          future: _loading,
          builder: (context, snapshot) {
            final controller = snapshot.data;
            if (controller == null) {
              return Scaffold(
                  appBar: BackupWorkspaceAppBar(onBack: widget.onBack),
                  body: Center(
                      child: snapshot.hasError
                          ? Column(mainAxisSize: MainAxisSize.min, children: [
                              const Text(
                                  'Backup settings could not be loaded.'),
                              const SizedBox(height: 14),
                              FilledButton(
                                  onPressed: () =>
                                      setState(() => _loading = _load()),
                                  child: const Text('Retry')),
                            ])
                          : const CircularProgressIndicator()));
            }
            return AnimatedBuilder(
                animation: controller,
                builder: (context, _) {
                  // Saving a preference is intentionally non-disruptive: the
                  // destination selection remains visually stable while it is
                  // persisted, instead of dimming the complete workspace.
                  final savingSettings = controller.busy &&
                      controller.phase == 'Saving backup settings';
                  final enabled = !controller.restorePending &&
                      (!controller.busy || savingSettings);
                  return PopScope(
                      canPop: !controller.restorePending,
                      child: Scaffold(
                        appBar: BackupWorkspaceAppBar(
                            onBack: controller.restorePending
                                ? null
                                : widget.onBack,
                            busy: controller.busy &&
                                !savingSettings &&
                                !controller.backgroundBackup),
                        body: SingleChildScrollView(
                            padding: EdgeInsets.all(
                                MediaQuery.sizeOf(context).width < 600
                                    ? 16
                                    : 24),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  BackupWorkspaceOverview(
                                      controller: controller,
                                      onBackup: () => _action(
                                          controller.backupNow,
                                          success: controller
                                                  .settings!.googleDriveEnabled
                                              ? controller
                                                      .settings!.localEnabled
                                                  ? 'Local and Google Drive copies verified.'
                                                  : 'Google Drive backup verified.'
                                              : 'Local backup created and verified.')),
                                  if (controller.keyProvider != null)
                                    BackupProtectionPanel(
                                        controller: controller, run: _action),
                                  if (controller.busy && !savingSettings) ...[
                                    const SizedBox(height: 16),
                                    LinearProgressIndicator(
                                        value: controller.progress == 0
                                            ? null
                                            : controller.progress),
                                    const SizedBox(height: 8),
                                    Row(children: [
                                      Expanded(
                                          child: Text(controller
                                                  .backgroundBackup
                                              ? '${controller.phase} · Working in the background'
                                              : controller.phase)),
                                      if (controller.signingIn)
                                        TextButton(
                                            onPressed: controller.cancelSignIn,
                                            child: const Text('Cancel Sign-in'))
                                    ])
                                  ],
                                  if (controller.error != null ||
                                      _notice != null) ...[
                                    const SizedBox(height: 16),
                                    BackupWorkspaceNotice(
                                        message: controller.error ?? _notice!,
                                        error: controller.error != null ||
                                            _noticeError)
                                  ],
                                  if (controller.records.isNotEmpty &&
                                      controller
                                              .records.first.missingMediaCount >
                                          0) ...[
                                    const SizedBox(height: 16),
                                    BackupWorkspaceNotice(
                                        message:
                                            'Records saved. Missing original PDFs or linked files: ${controller.records.first.missingMediaCount}. Attach the originals and back up again.',
                                        actionLabel: 'Review files',
                                        action: !enabled || controller.busy
                                            ? null
                                            : () => _restore(controller,
                                                record:
                                                    controller.records.first,
                                                browse: true),
                                        error: true),
                                  ],
                                  if (controller.restorePending) ...[
                                    const SizedBox(height: 16),
                                    BackupWorkspaceNotice(
                                        message:
                                            'Restore is prepared. If Lotus ERP did not reopen automatically, retry opening it here.',
                                        error: true,
                                        actionLabel: 'Retry Reopen',
                                        action: () => _action(BackupRuntime
                                            .instance.restartForRestore))
                                  ],
                                  const SizedBox(height: 20),
                                  BackupDestinationPanels(
                                      controller: controller,
                                      onChooseFolder: () => _action(() async {
                                            final folder = await FilePicker
                                                .platform
                                                .getDirectoryPath(
                                                    dialogTitle:
                                                        'Choose Local Backup Folder');
                                            if (folder != null) {
                                              await controller.saveSettings(
                                                  controller.settings!.copyWith(
                                                      localFolder: folder));
                                            }
                                          }),
                                      onOpenFolder: () => _action(() async {
                                            final directory = Directory(
                                                controller
                                                    .settings!.localFolder);
                                            await directory.create(
                                                recursive: true);
                                            if (!await launchUrl(
                                                directory.uri)) {
                                              throw StateError(
                                                  'Could not open the backup folder.');
                                            }
                                          }),
                                      recoveryLinked: controller.recoveryLinked,
                                      recoveryAvailable:
                                          controller.recoveryLinker != null,
                                      onConnectGoogle: () =>
                                          _connectGoogleForBackupAndRecovery(controller,
                                              connectDrive: true),
                                      onLinkRecovery: () =>
                                          _connectGoogleForBackupAndRecovery(
                                              controller,
                                              connectDrive: false),
                                      onDisconnectGoogle: () =>
                                          _action(controller.disconnectGoogle),
                                      onLocalEnabled: (value) => _action(() =>
                                          controller.saveSettings(controller.settings!
                                              .copyWith(localEnabled: value))),
                                      onDriveEnabled: (value) =>
                                          _action(() => controller.saveSettings(controller.settings!.copyWith(googleDriveEnabled: value)))),
                                  const SizedBox(height: 20),
                                  if (controller.settings!.googleDriveEnabled)
                                    SwitchListTile.adaptive(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 12),
                                      title: const Text(
                                          'Keep three scheduled Drive backups'),
                                      subtitle: const Text(
                                          'After three complete scheduled copies, replace the oldest with the next changed backup. Existing archives, manual backups and local files are kept.'),
                                      value: controller.settings!.rotateDrive,
                                      onChanged: enabled
                                          ? (v) => _action(() => controller
                                              .saveSettings(controller.settings!
                                                  .copyWith(rotateDrive: v)))
                                          : null,
                                    ),
                                  BackupSchedulePanel(
                                      schedule: controller.settings!.schedule,
                                      enabled: enabled ||
                                          controller.backgroundBackup,
                                      canSave: !controller.busy,
                                      localEnabled:
                                          controller.settings!.localEnabled,
                                      googleDriveEnabled: controller
                                          .settings!.googleDriveEnabled,
                                      localFolder:
                                          controller.settings!.localFolder,
                                      onSave: (schedule) => _action(
                                          () => controller.saveSettings(
                                              controller.settings!.copyWith(
                                                  schedule: schedule)),
                                          success: 'Backup schedule saved.')),
                                  const SizedBox(height: 20),
                                  if (WindowsBackupTask.supported &&
                                      controller.keyProvider != null)
                                    SwitchListTile(
                                      title: const Text(
                                          'Back up when Lotus ERP is closed'),
                                      subtitle: const Text(
                                          'Windows Task Scheduler checks every five minutes while you are signed into Windows. Uses the destinations above, including Drive retries after logout.'),
                                      value: controller.runsWhenClosed,
                                      onChanged: enabled
                                          ? (value) => _action(() => controller
                                              .setBackgroundSchedule(value))
                                          : null,
                                    ),
                                  BackupHistoryPanel(
                                      records: _recoveryRecords(controller),
                                      allowSelection:
                                          controller.backgroundBackup,
                                      refreshing: controller.checkingHistory,
                                      connected:
                                          controller.companyDriveConnected,
                                      enabled: enabled,
                                      onRefreshCloud: () =>
                                          _action(controller.checkDriveHistory),
                                      onPickLocal: () => _pickLocal(controller),
                                      onBrowse: (record) => _restore(controller,
                                          record: record, browse: true),
                                      onRestore: (record) =>
                                          _restore(controller, record: record),
                                      onRetryUpload: (record) => _action(
                                          () => controller.retryUpload(record),
                                          success:
                                              'Backup uploaded to Google Drive.')),
                                ])),
                      ));
                });
          }));
}
