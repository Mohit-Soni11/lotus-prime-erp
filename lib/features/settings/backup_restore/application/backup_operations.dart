part of 'backup_coordinator.dart';

extension _BackupOperations on BackupCoordinator {
  Future<void> _reloadConnection() async {
    await drive.auth.load();
    if (ownerAuth != null && ownerAuth!.currentUserId == null) return;
    final linked = await recoveryLinker?.isLinked(drive.auth.subject) ?? false;
    var disconnected = false;
    if (ownerAuth != null && ownerAuth!.currentUserId == null) return;
    if (recoveryLinker != null && !linked && drive.auth.connected) {
      resetProtection();
      await drive.auth.forgetLocalConnection();
      historyWarning = null;
      cloudRecords = [];
      storage = null;
      lastDriveCheck = null;
      disconnected = true;
    }
    if (recoveryLinked == linked) {
      if (disconnected) _emit();
      return;
    }
    recoveryLinked = linked;
    _emit();
  }

  Future<BackupRecord> _saveBackup(
      {bool closing = false,
      bool scheduled = false,
      bool deferDrive = false,
      String? overrideFolder}) async {
    late BackupRecord saved;
    await _operation('Creating a verified local backup', () async {
      final destination = settings!;
      final keepLocal = closing || destination.localEnabled;
      if (keepLocal) {
        await (requireLocalOwner ?? requireOwner)();
      } else {
        await requireOwner();
      }
      if (!keepLocal && !destination.googleDriveEnabled) {
        throw StateError('Select a backup destination first.');
      }
      // Drive-only jobs need an eligible account before staging a copy.
      // A second destination must never prevent a requested local backup.
      if (!keepLocal) await _requireCompanyDrive();
      final folder = overrideFolder ?? destination.localFolder;
      locations.validateDestination(folder);
      final values = await preferences.read();
      final key = await keyProvider?.call();
      final latest = records.firstOrNull;
      final verified = keepLocal ? null : await _confirmedPrevious(latest);
      var record = await Isolate.run(CreateLocalBackupJob(
              locations, folder, values,
              previous: latest?.localPath != null &&
                      (keepLocal || !latest!.localRequested)
                  ? latest
                  : null,
              verifiedDrive: verified,
              key: key)
          .call);
      final reused = record.id == latest?.id;
      if (!reused || record.localPath != null) {
        record = record.withLocalPreference(keepLocal,
            scheduled: reused ? null : scheduled,
            group: !reused && key != null
                ? 'latest-v1-${Hmac(sha256, utf8.encode(key)).convert(utf8.encode('lotus-current-backup-v1'))}'
                : null);
      }
      // Persist upload intent before network I/O so a crash can be retried.
      if (destination.googleDriveEnabled &&
          record.localPath != null &&
          (!deferDrive || record.driveId == null)) {
        record =
            record.uploadFailed('Cloud backup pending. Local copy verified.');
      }
      final uploadNow = destination.googleDriveEnabled &&
          !deferDrive &&
          record.localPath != null;
      if (uploadNow) {
        _uploadingId = record.id;
        phase = 'Local copy verified. Preparing Google Drive upload…';
      }
      record = await store.publish(record);
      settings = destination.copyWith(
          schedule: destination.schedule.completed(DateTime.now()));
      await store.saveSettings(settings!);
      records = await store.records();
      _emit();
      if (uploadNow) {
        try {
          if (keepLocal && requireLocalOwner != null) {
            await (requireUploadOwner ?? requireOwner)();
          }
          await _requireCompanyDrive();
          record = await _upload(record);
        } catch (_) {
          if (record.driveId == null) {
            record = record.uploadFailed(companyDriveConnected
                ? 'Local backup verified. Google Drive upload will retry.'
                : 'Local backup verified. Reconnect the company Google account to upload it.');
          }
          error = record.cloudError;
          _cloudRetryAfter = DateTime.now().add(const Duration(minutes: 5));
        }
        if (record.driveId == null) {
          cloudRecords = cloudRecords.where((r) => r.id != record.id).toList();
        }
        await store.put(record);
        record = await _finalizeDriveBackup(record);
        await store.put(record);
        records = await store.records();
        if (record.driveId != null) {
          cloudRecords = [
            record.withoutLocalCopy(),
            ...cloudRecords.where((item) => item.id != record.id)
          ];
        }
      }
      saved = record;
    });
    return saved;
  }

  Future<BackupRecord> _upload(BackupRecord record) async {
    phase = 'Uploading backup to Google Drive';
    progress = 0;
    _emit();
    final existing = await _reusePendingCopy(record);
    if (existing != null) return existing;
    final id = await drive.upload(record, onProgress: _updateProgress);
    if (record.rotationGroup != null) {
      await _retireReplacedVersion(id, record.id);
    }
    lastDriveCheck = DateTime.now();
    historyWarning = null;
    unawaited(_loadQuota());
    return record.uploaded(id);
  }

  Future<BackupRecord> _finalizeDriveBackup(BackupRecord record) async {
    final path = record.localPath;
    if (record.localRequested || record.driveId == null || path == null) {
      return record;
    }
    if (p.basename(path) != record.name ||
        !record.name.startsWith('Lotus-ERP-') ||
        !(record.rolling && BackupRecord.managedName(record.name)) &&
            !record.name.endsWith('-${record.id}.lotusbackup')) {
      throw StateError('The temporary backup path is invalid.');
    }
    try {
      await requireNoLinks(path);
      final file = File(path);
      if (await file.exists()) {
        if (await backupFileHash(file) != record.sha256) {
          throw StateError('Staged backup changed after upload.');
        }
        await file.delete();
      }
      return record.withoutLocalCopy();
    } catch (_) {
      error =
          'Google Drive backup is verified, but the temporary local copy could not be removed.';
      return record;
    }
  }

  Future<void> _scheduled(DateTime now) async {
    if (!initialized || busy || restorePending || settings == null) return;
    if (!settings!.localEnabled && !settings!.googleDriveEnabled) return;
    if (settings!.schedule.isDue(now)) {
      try {
        await _saveBackup(scheduled: true);
      } catch (_) {/* The next tick retries a missed backup. */}
      return;
    }
    if (settings!.googleDriveEnabled &&
        drive.auth.connected &&
        (_cloudRetryAfter == null || !now.isBefore(_cloudRetryAfter!))) {
      final pending = _uploadQueue
          .where((record) =>
              record.localPath != null &&
              record.cloudError != null &&
              record.driveId == null)
          .toList();
      if (pending.isNotEmpty) {
        // Start with the most recent copy and rotate past unavailable media.
        final last = pending.indexWhere((r) => r.id == _lastFailedUpload);
        _cloudRetryAfter = now.add(const Duration(minutes: 5));
        // A short-lived background worker can't remember missing drives
        // between runs. Prefer a reachable copy even on a cold start.
        var next = pending[(last + 1) % pending.length];
        for (var offset = 1; offset <= pending.length; offset++) {
          final candidate = pending[(last + offset) % pending.length];
          if (await File(candidate.localPath!).exists()) {
            next = candidate;
            break;
          }
        }
        if (busy || restorePending || !settings!.googleDriveEnabled) return;
        try {
          await retryUpload(next);
          _lastFailedUpload = null;
        } catch (_) {
          _lastFailedUpload = next.id;
        }
      }
    }
  }

  Future<void> _requireCompanyDrive() async {
    if (!drive.auth.connected) {
      throw StateError('Connect your company Google account first.');
    }
    final linker = recoveryLinker;
    if (linker != null && !await linker.isLinked(drive.auth.subject)) {
      throw StateError(
          'The connected Google account does not belong to this company. Reconnect the company email in Backup & Restore.');
    }
  }

  void _updateProgress(double value) {
    progress = value;
    _emit();
  }

  Future<void> _operation(String label, Future<void> Function() action) async {
    if (busy) {
      throw StateError(
          'Another backup operation is running. Wait for it to finish.');
    }
    if (restorePending) {
      throw StateError('Restart Lotus ERP to complete the prepared restore.');
    }
    _operationVersion++;
    busy = true;
    phase = label;
    error = null;
    progress = null;
    _emit();
    try {
      // Network reads never hold the operations lock. Only the short atomic
      // catalog write must finish before the next operation uses its records.
      final commit = _catalogCommit;
      if (commit != null) await commit;
      final refreshing = _refreshingConnection;
      if (refreshing != null) {
        try {
          await refreshing;
        } catch (_) {
          // An unavailable Google account must not block a local backup.
        }
      }
      await action();
    } catch (exception) {
      error = exception
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('FormatException: ', '');
      rethrow;
    } finally {
      _uploadingId = null;
      busy = false;
      signingIn = false;
      progress = null;
      phase = '';
      _emit();
    }
  }
}
