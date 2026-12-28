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
part 'backup_operations.dart';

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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
