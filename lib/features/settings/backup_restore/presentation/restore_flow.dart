part of 'backup_restore_screen.dart';

extension _RestoreFlow on _BackupRestoreScreenState {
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
      String? verifiedSubject;
      try {
        preview = await controller.inspect(source);
      } on BackupKeyRequired {
        if (!mounted) return;
        final candidates = <String>[];
        if (controller.companyDriveConnected) {
          try {
            final subject = controller.drive.auth.subject;
            final keys = await controller.automaticKeys();
            if (subject != null &&
                controller.companyDriveConnected &&
                controller.drive.auth.subject == subject) {
              verifiedSubject = subject;
              candidates.addAll(keys);
            }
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
          verifiedSubject = null;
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
      final review = await RestoreReview.read(
          controller.locations, preview, source,
          verifiedSubject: verifiedSubject);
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
      controller.requireLatestRestore(preview.createdAt, preview.id);
      if (!mounted) return;
      var allowReplace = false;
      var confirmedDifference = false;
      final needsReview = review.differs;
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
                                  if (review.currentBills > review.savedBills)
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
          sourceDate: preview.createdAt,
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
}
