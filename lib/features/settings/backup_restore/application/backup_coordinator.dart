import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../../../core/storage/app_temporary_files.dart';
import '../data/backup_archive_service.dart';
import '../data/backup_file_safety.dart';
import '../data/backup_locations.dart';
import '../data/backup_restore_service.dart';
import '../data/backup_store.dart';
import '../data/google_drive_backup_service.dart';
import '../domain/backup_record.dart';
import 'backup_isolate_jobs.dart';
import '../../../finance/ledger/data/ledger_reconciliation.dart';
import 'google_recovery_linker.dart';
import '../../../authentication/application/auth_service.dart';
import 'mobile_recovery.dart';
import '../../../authentication/domain/cloud_auth_gateway.dart';
import 'windows_backup_task.dart';

part 'backup_cloud_catalog.dart';
part 'drive_connection.dart';
part 'owner_protection.dart';

class BackupCoordinator extends ChangeNotifier {
  BackupCoordinator(
      {required this.locations,
      required this.store,
      required this.preferences,
      required this.drive,
      required this.restore,
      required this.requireOwner,
      this.requireLocalOwner,
      this.requireRestoreOwner,
      this.requireUploadOwner,
      this.recoveryLinker,
      this.ownerAuth,
      this.recoveryFactory = MobileRecovery.new,
      this.keyProvider});
  final Future<String> Function()? keyProvider;
  final AuthService? ownerAuth;
  final MobileRecovery Function(GoogleDriveBackupService, CloudSession)
      recoveryFactory;
  RecoveryState recoveryState = RecoveryState.pending;
  bool _provisioning = false;
  (String, String)? _checkedBinding;
  DateTime? _checkAfter;

  Future<void> changeRecoveryMobile(String number, String password) async {
    await _operation('Updating recovery mobile', () async {
      await requireOwner();
      await _requireCompanyDrive();
      final account = ownerAuth ?? AuthService();
      final subject = drive.auth.subject;
      if (subject == null ||
          !MobileRecovery.isNumber(number) ||
          password.isEmpty) {
        throw StateError('Check the mobile number and owner password.');
      }
      final profile = await account.getUserDetails();
      final session = await account.backupAuthorization(password: password);
      final service = recoveryFactory(drive, session);
      final key = await keyProvider!();
      await service.enableOwnerRecovery(key, linkedSubject: subject);
      await service.enroll(number, key, linkedSubject: subject);
      if (profile == null ||
          profile['uid'] != account.currentUserId ||
          subject != drive.auth.subject) {
        throw StateError('Company changed. Sign in again.');
      }
      final result = await account.updateProfile(
          name: profile['name'] as String, mobile: number);
      if (!result.isSuccess) throw StateError(result.message);
      resetProtection();
    });
    await ensureRecovery(retry: true);
  }

  Future<List<String>> mobileKeys(String number) async {
    List<String>? result;
    await _operation('Checking mobile recovery', () async {
      await requireOwner();
      await _requireCompanyDrive();
      final session = await (ownerAuth ?? AuthService()).backupAuthorization();
      result = await recoveryFactory(drive, session).unlock(number);
    });
    return result!;
  }

  Future<String> revealRecoveryKey() async {
    await requireOwner();
    return keyProvider!();
  }

  final BackupLocations locations;
  final BackupStore store;
  final BusinessPreferences preferences;
  final GoogleDriveBackupService drive;
  final BackupRestoreService restore;
  final Future<void> Function() requireOwner;
  final Future<void> Function()? requireLocalOwner;
  final Future<void> Function()? requireRestoreOwner;
  final Future<void> Function()? requireUploadOwner;
  // The catalog retains the retry marker until the upload is durable, even
  // while the UI shows this record as actively transferring.
  String? _uploadingId;
  String? get uploadingId => _uploadingId;
  bool get uploading => _uploadingId != null;
  bool get backgroundBackup => busy && background;
  Iterable<BackupRecord> get _uploadQueue {
    final current = records.firstOrNull;
    // A complete managed snapshot supersedes earlier pending snapshots.
    if (current != null && current.rolling && current.missingMediaCount == 0) {
      return [current];
    }
    return records;
  }

  int get pendingUploads => _uploadQueue
      .where((entry) =>
          entry.id != _uploadingId &&
          entry.cloudError != null &&
          entry.driveId == null &&
          entry.localPath != null)
      .length;
  final GoogleRecoveryLinker? recoveryLinker;
  bool recoveryLinked = false;
  bool get companyDriveConnected =>
      drive.auth.connected && (recoveryLinker == null || recoveryLinked);
  BackupSettings? settings;
  List<BackupRecord> records = [];
  List<BackupRecord> cloudRecords = [];
  bool busy = false;
  bool initialized = false;
  bool runsWhenClosed = false;
  ({int used, int? limit})? storage;
  DateTime? lastDriveCheck;
  int _operationVersion = 0;
  Future<void>? _catalogCommit;
  int? _historyRevision;
  bool get checkingHistory => _historyRevision == _operationVersion;
  String? historyWarning;
  bool background = false;
  BackupRecord? get latestBackup {
    final local = records.firstOrNull;
    if (!companyDriveConnected) return local;
    final cloud = lastCloud;
    if (cloud != null &&
        (local == null || cloud.createdAt.isAfter(local.createdAt))) {
      return cloud;
    }
    return local;
  }

  BackupRecord? get lastCloud => [...cloudRecords, ...records]
      .where((r) => r.driveId != null && r.confirmedAt != null)
      .fold<BackupRecord?>(null,
          (a, b) => a == null || b.createdAt.isAfter(a.createdAt) ? b : a);
  Future<void> setBackgroundSchedule(bool enabled) =>
      _operation('Updating Windows Task Scheduler', () async {
        await requireOwner();
        if (enabled) await keyProvider!();
        await WindowsBackupTask.configure(locations, enabled);
        runsWhenClosed = enabled;
      });
  bool restorePending = false;
  bool signingIn = false;
  String phase = '';
  String? error;
  double? progress;
  bool _disposed = false;
  DateTime? _cloudRetryAfter;
  String? _lastFailedUpload;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialize() async {
    if (initialized) return;
    await _operation('Loading backup settings', () async {
      settings = await store.settings();
      records = await store.records();
      error = store.warning;
      try {
        await drive.auth.load();
        recoveryLinked =
            await recoveryLinker?.isLinked(drive.auth.subject) ?? false;
      } catch (_) {
        error =
            'Google Drive connection could not be loaded. Local backup is still available; reconnect Google Drive when ready.';
      }
      restorePending = await restore.pending.exists();
      if (WindowsBackupTask.supported && keyProvider != null) {
        try {
          runsWhenClosed = await WindowsBackupTask.enabled(locations);
        } catch (_) {
          error =
              'Windows background scheduling is unavailable. In-app backup is still available.';
        }
      }
      initialized = true;
    });
  }

  Future<void>? _refreshingConnection;
  Future<void> refreshCompanyConnection() {
    if (busy || _provisioning) return Future.value();
    return _refreshingConnection ??=
        _reloadConnection().whenComplete(() => _refreshingConnection = null);
  }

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

  Future<void> saveSettings(BackupSettings value) async {
    await _operation('Saving backup settings', () async {
      await requireOwner();
      locations.validateDestination(value.localFolder);
      await requireNoLinks(value.localFolder);
      if (value.googleDriveEnabled && !drive.auth.connected) {
        throw StateError('Connect your Google account first.');
      }
      if (value.googleDriveEnabled) await _requireCompanyDrive();
      await store.saveSettings(value);
      settings = value;
      if (!value.googleDriveEnabled && ownerAuth != null) {
        await drive.auth.secrets.delete(OwnerProtection._setup);
        await drive.auth.secrets.delete(OwnerProtection._restore);
      }
    });
  }

  _DriveConnection? _connection;

  void cancelSignIn() => _connection?.cancel();

  Future<void> connectGoogle({
    String? recoveryPassword,
    bool enableBackup = false,
  }) =>
      _operation('Checking the company owner…', () async {
        final attempt = _connection = _DriveConnection(this);
        try {
          await attempt.run(recoveryPassword, enableBackup);
        } finally {
          _connection = null;
        }
      });

  Future<void> reconnectOwnerDrive() async {
    await connectGoogle(enableBackup: true);
    unawaited(ensureRecovery(retry: true));
  }

  Future<void> linkConnectedGoogleForRecovery(String password) =>
      _operation('Linking account recovery', () async {
        await requireOwner();
        if (recoveryLinker == null || !drive.auth.connected) {
          throw StateError('Connect your Google account first.');
        }
        await recoveryLinker!.verifyPassword(password);
        try {
          final identity = await drive.auth.verifiedIdentity();
          await recoveryLinker!.link(identity, password);
          recoveryLinked = true;
        } catch (_) {
          await drive.auth.forgetLocalConnection();
          recoveryLinked = false;
          rethrow;
        }
      });

  Future<void> disconnectGoogle() =>
      _operation('Disconnecting Google Drive', () async {
        await requireOwner();
        await recoveryLinker?.unlink();
        resetProtection();
        await drive.auth.secrets.delete(OwnerProtection._setup);
        await drive.auth.secrets.delete(OwnerProtection._restore);
        await drive.auth.disconnect();
        recoveryLinked = false;
        historyWarning = null;
        cloudRecords = [];
        storage = null;
        lastDriveCheck = null;
        settings = settings!.copyWith(googleDriveEnabled: false);
        await store.saveSettings(settings!);
      });

  Future<void> refreshCloud() =>
      _operation('Loading Google Drive backups', () async {
        historyWarning = null;
        await requireOwner();
        await _requireCompanyDrive();
        await _refreshInventory();
      });

  Future<LedgerReview> reviewLedger() async {
    late LedgerReview result;
    await _operation('Checking invoices, ledger and stock', () async {
      await requireOwner();
      final business =
          locations.resources.singleWhere((r) => r.id == 'business').path;
      final shop = locations.resources.singleWhere((r) => r.id == 'shop').path;
      result = await _runReview(business, shop);
    });
    return result;
  }

  static Future<LedgerReview> _runReview(String business, String shop) =>
      Isolate.run(() => LedgerReconciliation.review(business, shop));

  Future<void> backupNow() async {
    await _saveBackup();
  }

  /// Use the most recent local catalog entry. A verified local backup still
  /// covers saved records while its Drive upload is queued offline.
  Future<bool> isLogoutBackupCurrent({BackupRecord? justSaved}) async {
    final record = justSaved ?? records.firstOrNull;
    if (record == null || (justSaved == null && record.missingMediaCount > 0)) {
      return false;
    }
    try {
      // The settings screen may not have refreshed its connection badge yet.
      // Verify the local owner binding directly without a network request.
      var driveVerified = false;
      if (drive.auth.connected && record.verifiedSyncContent != null) {
        try {
          await _requireCompanyDrive();
          driveVerified = true;
        } catch (_) {
          // A disconnected owner can still use a verified local file.
        }
      }
      final values = await preferences.read();
      final key = await keyProvider?.call();
      final matches = await Isolate.run(CheckLogoutBackupJob(
              locations, record, values,
              key: key, trustDrive: driveVerified)
          .call);
      return matches &&
          !_disposed &&
          !restorePending &&
          (justSaved != null || records.firstOrNull?.id == record.id);
    } catch (_) {
      // An inaccessible file or failed check must never skip the prompt.
      return false;
    }
  }

  Future<BackupRecord> backupForExit(
          {required bool uploadNow, String? folder}) =>
      _saveBackup(
          closing: true, deferDrive: !uploadNow, overrideFolder: folder);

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

  Future<void> retryUpload(BackupRecord record) =>
      _operation('Uploading saved backup', () async {
        if (!_uploadQueue
            .any((r) => r.id == record.id && r.sha256 == record.sha256)) {
          throw StateError(
              'A newer backup has replaced this upload. Refresh the backup status.');
        }
        _uploadingId = record.id;
        _emit();
        await (requireUploadOwner ?? requireOwner)();
        await _requireCompanyDrive();
        var uploaded = await _upload(record);
        await store.put(uploaded);
        uploaded = await _finalizeDriveBackup(uploaded);
        await store.put(uploaded);
        records = await store.records();
        cloudRecords = [
          uploaded.withoutLocalCopy(),
          ...cloudRecords.where((item) => item.id != uploaded.id)
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _cloudRetryAfter = null;
      });

  Future<File> download(BackupRecord record) async {
    File? downloaded;
    await _operation('Downloading Google Drive backup', () async {
      await requireOwner();
      await _requireCompanyDrive();
      final cache = await AppTemporaryFiles()
          .createSession(AppTemporaryFiles.cloudDownloads);
      downloaded =
          await drive.download(record, cache, onProgress: _updateProgress);
    });
    return downloaded!;
  }

  Future<VerifiedBackup> inspect(File file, {String? recoveryKey}) async {
    VerifiedBackup? verified;
    await _operation('Checking backup integrity', () async {
      await (requireRestoreOwner ?? requireOwner)();
      verified = await Isolate.run(VerifyLocalBackupJob(locations, file.path,
              key: recoveryKey ?? await keyProvider?.call())
          .call);
    });
    return verified!;
  }

  void requireLatestRestore(DateTime created, String id) {
    final latest = BackupRecord.latest([...records, ...cloudRecords]);
    final restored = settings?.restoredFrom;
    if ((latest != null &&
            (created.isBefore(latest.createdAt) ||
                (created.isAtSameMomentAs(latest.createdAt) &&
                    latest.id != id))) ||
        (restored != null && created.isBefore(restored))) {
      throw StateError(
          'A newer backup is available. Restore the latest backup to keep subsequent stock and payment changes.');
    }
  }

  Future<void> prepareRestore(File file,
          {String? recoveryKey,
          String? expectedId,
          String? expectedHash,
          DateTime? sourceDate,
          String? currentFingerprint}) =>
      _operation('Preparing safe restore', () async {
        await (requireRestoreOwner ?? requireOwner)();
        if (sourceDate != null && expectedId != null) {
          requireLatestRestore(sourceDate, expectedId);
        }
        // Staging is filesystem-only; platform preferences are applied at boot.
        await Isolate.run(PrepareLocalRestoreJob(locations, file.path,
                key: await keyProvider?.call(),
                recoveryKey: recoveryKey,
                expectedId: expectedId,
                currentFingerprint: currentFingerprint,
                expectedHash: expectedHash)
            .call);
        restorePending = true;
      });

  Future<void> scheduledTick(DateTime now) async {
    if (busy || background) return;
    background = true;
    try {
      await _scheduled(now);
    } finally {
      background = false;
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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
