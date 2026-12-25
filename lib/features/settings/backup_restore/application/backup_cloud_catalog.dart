part of 'backup_coordinator.dart';

extension BackupHistoryRefresh on BackupCoordinator {
  /// A page visit must not block a backup or overwrite a newer catalog.
  Future<void> checkDriveHistory() async {
    if (_disposed ||
        busy ||
        restorePending ||
        checkingHistory ||
        !companyDriveConnected) {
      return;
    }
    final revision = _operationVersion;
    final subject = drive.auth.subject;
    final owner = ownerAuth?.currentUserId;
    bool current() =>
        !_disposed &&
        !busy &&
        !restorePending &&
        _operationVersion == revision &&
        companyDriveConnected &&
        drive.auth.subject == subject &&
        ownerAuth?.currentUserId == owner;
    _historyRevision = revision;
    historyWarning = null;
    _emit();
    try {
      await requireOwner().timeout(const Duration(seconds: 20));
      if (!current()) return;
      await _requireCompanyDrive();
      if (current()) await _refreshInventory(current: current);
    } catch (_) {
      if (current()) {
        historyWarning =
            'Drive history could not refresh. Showing saved records. Retry with Refresh in Backups & Recovery.';
      }
    } finally {
      if (_historyRevision == revision) {
        _historyRevision = null;
        _emit();
      }
    }
  }
}

extension _BackupCloudCatalog on BackupCoordinator {
  /// A Drive-only job may have staged a second archive during an outage.
  /// Reconcile it only with the immediately preceding, verified recovery point.
  Future<BackupRecord?> _reusePendingCopy(BackupRecord staged) async {
    if (staged.localRequested ||
        staged.contentId == null ||
        staged.localPath == null) {
      return null;
    }
    final index = records.indexWhere((r) => r.id == staged.id);
    if (index < 0 || index + 1 >= records.length) return null;
    final prior = records[index + 1];
    if (prior.contentId != staged.contentId ||
        prior.localPath != null ||
        prior.driveId == null) {
      return null;
    }
    final confirmed = await drive.confirm(prior, await drive.list());
    if (confirmed == null) return null;
    final source = File(staged.localPath!);
    if (!await source.exists() ||
        await backupFileHash(source) != staged.sha256) {
      throw StateError(
          'The staged copy changed. Keep it for review and create a new backup.');
    }
    final finalized =
        await _finalizeDriveBackup(staged.uploaded(confirmed.driveId!));
    if (finalized.localPath != null) {
      throw StateError('Could not remove redundant temporary backup.');
    }
    final next = [
      for (final r in records)
        if (r.id != staged.id) (r.id == prior.id ? confirmed : r)
    ];
    await store.replaceCatalog(next);
    records = next;
    lastDriveCheck = DateTime.now();
    return confirmed;
  }

  Future<void> _loadQuota() async {
    final subject = drive.auth.subject;
    final revision = _operationVersion;
    ({int used, int? limit})? quota;
    try {
      quota = await drive.quota().timeout(const Duration(seconds: 5));
    } catch (_) {
      // A missing quota estimate does not invalidate an acknowledged upload.
      return;
    }
    if (_disposed ||
        revision != _operationVersion ||
        subject != drive.auth.subject ||
        !drive.auth.connected) {
      return;
    }
    storage = quota;
    _emit();
  }

  Future<BackupRecord?> _confirmedPrevious(BackupRecord? latest) async {
    if (latest == null ||
        latest.localPath != null ||
        latest.contentId == null ||
        latest.driveId == null) {
      return null;
    }
    try {
      final checked = await drive.confirm(latest, await drive.list());
      if (checked != null) {
        lastDriveCheck = DateTime.now();
        unawaited(_loadQuota());
      }
      return checked;
    } catch (_) {
      // Keep a verified local retry copy if the network is down.
      return null;
    }
  }

  Future<void> _refreshInventory({bool Function()? current}) async {
    final remote = await drive.list().timeout(const Duration(seconds: 15),
        onTimeout: () => throw StateError(
            'Drive history took too long. Local backups are available. Refresh to retry.'));
    if (current?.call() == false) return;
    final indexed = {for (final r in remote) r.id: r};
    final reconciled = <BackupRecord>[];
    var missing = 0;
    for (final local in records) {
      final candidate = indexed[local.id];
      if (candidate != null &&
          candidate.sha256 == local.sha256 &&
          candidate.size == local.size) {
        final confirmed = await drive
            .confirm(local, [candidate]).timeout(const Duration(seconds: 15));
        if (current?.call() == false) return;
        if (confirmed != null) {
          reconciled.add(confirmed);
          continue;
        }
      }
      if (local.driveId == null) {
        reconciled.add(local);
        continue;
      }
      missing++;
      if (local.localPath != null) {
        reconciled.add(
            local.rotationGroup != null || !settings!.googleDriveEnabled
                ? local.localOnly
                : local.uploadFailed(
                    'Drive copy missing. Upload this local copy again.'));
      }
    }
    if (current?.call() == false) return;
    final commit = _commitHistory(reconciled, remote, missing);
    _catalogCommit = commit;
    try {
      await commit;
    } finally {
      _catalogCommit = null;
    }
    if (current?.call() != false) unawaited(_loadQuota());
  }

  Future<void> _commitHistory(List<BackupRecord> reconciled,
      List<BackupRecord> remote, int missing) async {
    await store.replaceCatalog(reconciled);
    if (missing > 0) {
      error =
          '$missing previously listed Drive copies could not be verified. Check your account and create a fresh backup.';
    }
    records = reconciled;
    cloudRecords = remote;
    lastDriveCheck = DateTime.now();
  }

  Future<void> _retireReplacedVersion(String fileId, String newId) async {
    bool replaced(BackupRecord r) =>
        r.driveId == fileId && r.id != newId && r.rotationGroup != null;
    if (records.any(replaced)) {
      final next = <BackupRecord>[
        for (final item in records)
          if (!replaced(item))
            item
          else if (item.localPath != null)
            item.localOnly
      ];
      await store.replaceCatalog(next);
      records = next;
    }
    cloudRecords = cloudRecords.where((r) => !replaced(r)).toList();
  }
}
