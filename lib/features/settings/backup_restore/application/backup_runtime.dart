import 'dart:async';
import 'dart:io';
import '../../../../database/local_database/shop_database_helper.dart';

import 'package:flutter/foundation.dart';
import '../../../../core/storage/company_workspace.dart';
import '../../../company_sync/application/sync_runtime.dart';
import '../../../company_sync/data/sync_binding.dart';
import 'package:path/path.dart' as p;
import 'package:lotus_erp/features/authentication/domain/auth_result.dart';
import 'package:lotus_erp/features/authentication/application/auth_service.dart';
import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';
import 'package:lotus_erp/features/authentication/data/local_session_store.dart';
import '../data/installation_storage_migration.dart';
import '../data/backup_http_transport.dart';
import '../data/backup_locations.dart';
import '../data/backup_restore_service.dart';
import '../data/backup_store.dart';
import '../data/google_drive_auth.dart';
import '../data/google_drive_backup_service.dart';
import 'backup_application_lease.dart';
import 'backup_coordinator.dart';
import 'backup_reminder.dart';
import 'backup_key_store.dart';
import 'project_backup_recovery.dart';
import 'restore_sign_in.dart';
import '../../../authentication/domain/cloud_auth_gateway.dart';
import 'google_connection_lifecycle.dart';
import 'google_recovery_linker.dart';

class BackupRuntime {
  BackupRuntime._();
  static final instance = BackupRuntime._();
  final _lease = BackupApplicationLease();
  bool _restoredAtStartup = false;
  bool get restoredAtStartup => _restoredAtStartup;
  final _keys = BackupKeyStore();
  BackupLocations? _locations;
  Future<BackupCoordinator>? _coordinator;
  final status =
      ValueNotifier<({String title, String detail, bool warning, bool busy})>((
    title: 'Backups',
    detail: 'Open backup settings',
    warning: false,
    busy: false
  ));

  void _updateStatus(BackupCoordinator c) {
    final latest = c.latestBackup;
    final restored = c.settings?.restoredFrom;
    final pending = c.pendingUploads;
    final enabled = c.settings?.googleDriveEnabled == true;
    final missing = latest?.missingMediaCount ?? 0;
    final retryRecovery =
        c.companyDriveConnected && c.recoveryState == RecoveryState.retry;
    final working = c.busy &&
        (c.background ||
            c.phase.contains('backup') ||
            c.phase.contains('Uploading'));
    final title = working
        ? (c.uploading ? 'Uploading to Drive' : 'Backing up…')
        : pending > 0
            ? 'Drive pending · $pending'
            : retryRecovery
                ? 'Recovery pending'
                : missing > 0
                    ? 'Files missing · $missing'
                    : c.error != null
                        ? 'Check backup'
                        : latest == null
                            ? (restored != null
                                ? 'Restored backup'
                                : c.checkingHistory
                                    ? 'Checking Drive…'
                                    : 'No backup yet')
                            : enabled && latest.driveId != null
                                ? (latest.localPath == null
                                    ? 'Drive backup'
                                    : 'Local & Drive')
                                : latest.localPath != null
                                    ? 'Local backup'
                                    : 'Drive backup';
    final date = (latest?.createdAt ?? restored)?.toLocal();
    final detail = working
        ? 'Working in background'
        : pending > 0
            ? 'Open to review or retry'
            : retryRecovery
                ? 'Open Backup & Restore to retry'
                : missing > 0
                    ? 'Check documents'
                    : date == null
                        ? 'Backup & Restore'
                        : '${latest == null ? 'From' : 'Saved'} ${date.day}/${date.month} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    status.value = (
      title: title,
      detail: detail,
      warning: retryRecovery ||
          pending > 0 ||
          missing > 0 ||
          c.error != null ||
          (latest == null && restored == null),
      busy: working
    );
  }

  final _reminders = BackupReminderMonitor();
  ValueListenable<BackupReminder?> get reminder => _reminders;
  String? _reminderOwner;

  Future<void> checkReminder({bool refresh = false}) async {
    final owner = AuthService().currentUserId;
    if (_reminderOwner != owner) {
      _reminderOwner = owner;
      _reminders.reset();
    }
    if (owner == null ||
        AuthSessionController.instance.status != AuthSessionStatus.authorized) {
      return;
    }
    try {
      final c = await coordinator();
      DateTime? created;
      if (!c.records.any((r) => r.missingMediaCount == 0) &&
          c.settings?.restoredFrom == null) {
        final profile = await AuthService().getUserDetails();
        created = DateTime.tryParse(profile?['createdAt']?.toString() ?? '');
      }
      if (AuthService().currentUserId == owner) {
        await _reminders.check(c, DateTime.now(),
            companyCreated: created, refresh: refresh);
      }
    } catch (_) {
      // Reminder availability must never interrupt billing or scheduling.
    }
  }

  Future<String> backUpFromReminder() async {
    final owner = AuthService().currentUserId;
    final c = await coordinator();
    if (owner == null ||
        owner != AuthService().currentUserId ||
        _reminders.value == null) {
      throw StateError('This reminder is no longer active.');
    }
    await c.backupNow();
    final saved = c.records.firstOrNull;
    if (saved == null || saved.missingMediaCount != 0) {
      throw StateError('Check the missing files in Backup & Restore.');
    }
    await checkReminder();
    if (saved.cloudError != null && saved.localPath != null) {
      return 'Local backup verified. Google Drive upload is pending.';
    }
    return 'Backup verified.';
  }

  final _pendingUploads = ValueNotifier<int>(0);
  ValueListenable<int> get pendingUploads => _pendingUploads;
  Timer? _timer;
  bool _ticking = false;
  DateTime? _retryAfter;

  Future<void> _clearAfterRestore() async {
    await const SecureLocalSessionStore().clear();
    await AuthService().offlineAccess?.clear();
  }

  static const _continuation =
      RestoreSignIn(SecureBackupSecretStore(), SecureLocalSessionStore());

  Future<void> prepareSignIn(CloudSession session) async {
    try {
      final paths = _locations ?? await BackupLocations.discover();
      final restore = BackupRestoreService(paths, SharedBusinessPreferences(),
          clearSession: _clearAfterRestore);
      await _continuation.prepare(restore.pending, session);
    } catch (_) {
      // A vault failure requires another login, but must never block restore.
    }
  }

  Future<void> bootstrap({bool waitForPrevious = false}) async {
    _locations = await BackupLocations.discover();
    await _lease.acquire(_locations!, waitForPrevious: waitForPrevious);
    BackupRestoreService startupRestore({String? key}) =>
        BackupRestoreService(_locations!, SharedBusinessPreferences(),
            key: key,
            clearSession: _clearAfterRestore,
            projectFolderFor: ProjectBackupRecovery.folderFor,
            onFreshRestore: Platform.isWindows
                ? const WindowsBindingStore().retireAfterFreshRestore
                : null);
    final restore = startupRestore();
    final recovering = await restore.journal.exists();
    var applied = false;
    String? resume;
    try {
      resume = await _continuation.take(restore.pending,
          restarting: waitForPrevious && !recovering);
    } catch (_) {
      // Continue through normal sign-in if the handoff is unavailable.
    }
    try {
      final pending = await restore.pending.exists();
      final service = pending && !recovering
          ? startupRestore(key: await _keys.load())
          : restore;
      applied = await service.applyPending();
      _restoredAtStartup = applied;
    } catch (_) {
      throw const BackupStartupException(
          'Restore could not finish. Close Lotus ERP and reopen it to retry recovery. Your recovery files have been kept.');
    }
    try {
      await _continuation.finish(resume, applied: applied);
    } catch (_) {
      // Normal sign-in is still available after a successful restore.
    }
    if (!CompanyWorkspace.active.secondary &&
        kReleaseMode &&
        Platform.isWindows &&
        !recovering &&
        !await restore.cleanupPending.exists()) {
      final binary = File(Platform.resolvedExecutable).parent;
      if (p.basename(binary.path).toLowerCase() == 'application') {
        try {
          final transfer = InstallationStorageMigration(
              binary.parent, _locations!, SharedBusinessPreferences());
          if (await transfer.apply()) {
            _locations = await BackupLocations.discover();
          }
        } catch (_) {
          throw const BackupStartupException(
              'Data transfer paused. Your original records and update backup are preserved. Check disk space and folder access before restarting.');
        }
      }
    }
    if (recovering && !applied) {
      throw const BackupStartupException(
          'An interrupted restore was rolled back and your previous records were recovered. Close and reopen Lotus ERP to continue.');
    }
  }

  Future<void> releaseStartupLease() => _lease.release();

  Future<BackupCoordinator> coordinator() =>
      _coordinator ??= _createCoordinator();
  Future<BackupCoordinator> _createCoordinator() async {
    final paths = _locations ?? await BackupLocations.discover();
    final preferences = SharedBusinessPreferences();
    final transport = IoBackupHttpTransport();
    final coordinator = BackupCoordinator(
        locations: paths,
        store: BackupStore(paths),
        keyProvider: _keys.load,
        preferences: preferences,
        drive: GoogleDriveBackupService(
            auth: GoogleDriveAuth(
                http: transport,
                localDevelopmentConfigPath: 'config/google-drive.local.json'),
            http: transport),
        restore: BackupRestoreService(paths, preferences,
            clearSession: _clearAfterRestore),
        requireLocalOwner: () async {
          if (!await AuthService().hasActiveLocalOwner()) {
            throw StateError('Sign in with the shop owner account first.');
          }
        },
        requireRestoreOwner: () async {
          if (SyncRuntime.instance.busy) {
            throw StateError(
                'Wait until company sync finishes before preparing a restore.');
          }
          if (!(await AuthService().validateCurrentSession()).isAuthorized) {
            throw StateError('Verify the owner before restoring this company.');
          }
        },
        requireUploadOwner: () async {
          final auth = AuthService();
          if (!(await auth.validateCurrentSession()).isAuthorized ||
              auth.offline ||
              !await auth.hasActiveLocalOwner()) {
            throw StateError('Verify the company owner before uploading.');
          }
          // Drive still checks its own OAuth grant and linked Google subject.
        },
        requireOwner: () async {
          if ((await AuthService().validateCurrentSession()).status !=
                  SessionCheckStatus.authorized ||
              AuthService().offline) {
            throw StateError(
                'Sign in with the shop owner account to manage backups.');
          }
        },
        ownerAuth: AuthService(),
        recoveryLinker: LocalGoogleRecoveryLinker(AuthService()));
    try {
      await coordinator.initialize();
      if (await clearUnownedGoogleConnection(
          auth: coordinator.drive.auth,
          hasOwnerAccount: AuthService().hasOwnerAccount)) {
        coordinator.recoveryLinked = false;
      }
      // This coordinator lives for the application lifetime. Progress events
      // do not replace the catalog, so avoid rescanning it on every chunk.
      var catalog = coordinator.records;
      _reminders.observeCatalog(coordinator);
      var uploading = coordinator.uploadingId;
      _pendingUploads.value = coordinator.pendingUploads;
      _updateStatus(coordinator);
      void observeBackup() {
        if (!Platform.isWindows) return;
        SyncRuntime.instance.observeBackup(coordinator.companyDriveConnected &&
                coordinator.settings?.googleDriveEnabled == true &&
                !coordinator.restorePending
            ? coordinator.records.firstOrNull?.verifiedSyncContent
            : null);
      }

      observeBackup();
      coordinator.addListener(() {
        observeBackup();
        _updateStatus(coordinator);
        if (identical(catalog, coordinator.records) &&
            uploading == coordinator.uploadingId) {
          return;
        }
        uploading = coordinator.uploadingId;
        catalog = coordinator.records;
        _reminders.observeCatalog(coordinator);
        _pendingUploads.value = coordinator.pendingUploads;
      });
      return coordinator;
    } catch (_) {
      _coordinator = null;
      coordinator.dispose();
      rethrow;
    }
  }

  void startScheduler() {
    if (_timer != null) return;
    void refresh() {
      unawaited(checkReminder());
      unawaited(_tick());
    }

    AuthSessionController.instance.addListener(refresh);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    refresh();
  }

  Future<void> _tick() async {
    if (_ticking ||
        AuthSessionController.instance.status != AuthSessionStatus.authorized) {
      return;
    }
    _ticking = true;
    try {
      final backup = await coordinator();
      try {
        await backup.refreshCompanyConnection();
      } catch (_) {
        // Local scheduling remains available. Upload checks ownership separately.
      }
      if (AuthService().offline) {
        final check = await AuthService().validateCurrentSession();
        if (check.status == SessionCheckStatus.rejected) {
          await AuthSessionController.instance.retry();
          return;
        }
      }
      if (!AuthService().offline && backup.companyDriveConnected) {
        try {
          await backup.resumeSetup(profileReady: () async {
            if (await ShopDatabaseHelper().firstPersistedTenantId() != null) {
              return true;
            }
            final details = await AuthService().getUserDetails();
            final name = details?['registrationCompanyName'];
            return name is String && name.trim().isNotEmpty;
          }, startSync: () async {
            final sync = SyncRuntime.instance;
            if (Platform.isWindows && !sync.enabled) {
              await sync.send(enable: true);
            }
          });
        } catch (_) {
          // Retry on the next authorized tick. Local backups remain independent.
        }
      }
      final now = DateTime.now();
      if (_retryAfter?.isAfter(now) ?? false) return;
      final databases = backup.locations.resources.where((r) => r.isDatabase);
      if (backup.settings!.schedule.isDue(now) && backup.records.isEmpty) {
        for (final db in databases) {
          if (!await File(db.path).exists()) return;
        }
      }
      await backup.scheduledTick(now);
      _retryAfter = backup.error != null && backup.settings!.schedule.isDue(now)
          ? now.add(const Duration(minutes: 5))
          : null;
    } catch (_) {
      /* Backup failures are reported in the backup workspace. */
    } finally {
      _ticking = false;
    }
  }

  Future<void> restartForRestore() async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
      throw StateError('Automatic reopen is supported on the desktop app.');
    }
    final child = await Process.start(
        Platform.resolvedExecutable, ['--lotus-restore-restart'],
        workingDirectory: File(Platform.resolvedExecutable).parent.path,
        mode: ProcessStartMode.detached);
    if (child.pid <= 0) {
      throw StateError(
          'Restart could not be started. Close and reopen Lotus ERP.');
    }
    exit(0);
  }
}
