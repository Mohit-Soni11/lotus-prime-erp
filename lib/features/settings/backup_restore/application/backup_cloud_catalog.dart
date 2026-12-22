part of 'backup_coordinator.dart';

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
    try {
      storage = await drive.quota().timeout(const Duration(seconds: 5));
    } catch (_) {
      // A missing quota estimate does not invalidate an acknowledged upload.
      storage = null;
    }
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
        await _loadQuota();
      }
      return checked;
    } catch (_) {
      // Keep a verified local retry copy if the network is down.
      return null;
    }
  }

  Future<void> _refreshInventory() async {
    final remote = await drive.list().timeout(const Duration(seconds: 15),
        onTimeout: () => throw StateError(
            'Drive history took too long. Local backups are available. Refresh to retry.'));
    final indexed = {for (final r in remote) r.id: r};
    final reconciled = <BackupRecord>[];
    var missing = 0;
    for (final local in records) {
      final candidate = indexed[local.id];
      if (candidate != null &&
          candidate.sha256 == local.sha256 &&
          candidate.size == local.size) {
        final confirmed = await drive.confirm(local, [candidate]);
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
    if (missing > 0) {
      error =
          '$missing previously listed Drive copies could not be verified. Check your account and create a fresh backup.';
    }
    await store.replaceCatalog(reconciled);
    records = reconciled;
    cloudRecords = remote;
    lastDriveCheck = DateTime.now();
    await _loadQuota();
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
