import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../authentication/domain/cloud_auth_gateway.dart';
import '../../settings/backup_restore/application/backup_key_store.dart';
import '../../settings/backup_restore/application/backup_runtime.dart';
import '../../settings/backup_restore/application/backup_coordinator.dart';
import '../../settings/backup_restore/data/backup_locations.dart';
import '../../settings/backup_restore/data/backup_store.dart';
import '../data/company_snapshot.dart';
import '../data/realtime_store.dart';
import '../data/sync_binding.dart';
import '../data/sync_drive.dart';
import 'company_sync.dart';
import 'billing_grant.dart';

class SyncRuntime extends ChangeNotifier {
  SyncRuntime._()
      : _bindings = const WindowsBindingStore(),
        _connect = ((session) => RealtimeStore(session.uid, session.idToken)),
        _customDrive = null,
        _interval = const Duration(seconds: 30);

  /// Runs the same retry loop against isolated devices without reading the
  /// Windows billing grant or connecting to the production Firebase project.
  SyncRuntime.isolated(
    CompanySync sync, {
    required RealtimeStore Function(CloudSession) connect,
    required SyncDrive Function() drive,
    Duration interval = const Duration(seconds: 30),
  })  : _bindings = sync.bindings,
        _connect = connect,
        _customDrive = drive,
        _interval = interval {
    if (!kDebugMode) throw UnsupportedError('Debug only');
    _engine = Future.value(sync);
  }
  static final instance = SyncRuntime._();
  final BindingStore _bindings;
  final RealtimeStore Function(CloudSession) _connect;
  final SyncDrive Function()? _customDrive;
  final Duration _interval;
  final grant = BillingGrant();
  Timer? _debounce;
  int _committed = 0, _sent = 0;
  void Function()? _expire;
  String? _verifiedContent;

  // Startup also sees completed uploads from the closed-app scheduler.
  // In-flight captures keep their sequence so a newer receipt queues a retry.
  void observeBackup(String? content) {
    if (_verifiedContent == content) return;
    _verifiedContent = content;
    if (content != null) _changed();
  }

  void _changed() {
    if (!enabled || !running) return;
    _committed++;
    _debounce ??= Timer(const Duration(milliseconds: 900), () {
      _debounce = null;
      unawaited(_tick());
    });
  }

  void _install(SyncBinding? binding) {
    grant.install(binding);
    if (!grant.writable) throw const BillingRevoked();
  }

  void _reject() {
    grant.lock();
    _expire?.call();
  }

  Future<CompanySync>? _engine;
  Future<CompanySync> engine() => _engine ??= _create();
  Future<CompanySync> _create() async => CompanySync(
      CompanySnapshot(await BackupLocations.discover(),
          SharedBusinessPreferences(), BackupKeyStore().load),
      _bindings);
  bool busy = false;
  bool enabled = false;
  bool needsReview = false;
  String? error;
  DateTime? lastSent;
  String? _stamp;
  Timer? _timer;
  int _generation = 0;
  Future<CloudSession> Function()? _session;
  bool get running => _session != null;

  void stop() {
    _generation++;
    _debounce?.cancel();
    _debounce = null;
    if (enabled) grant.lock();
    grant.onCommit = null;
    _expire = null;
    _timer?.cancel();
    _session = null;
    lastSent = null;
    _stamp = null;
    enabled = false;
    needsReview = false;
    error = null;
  }

  Future<bool> offlineAllowed(String uid) async =>
      !busy && await (await engine()).offlineAllowed(uid);

  SyncDrive _drive(CloudSession session, {bool interactive = false}) {
    if (_customDrive != null) return _customDrive();
    final generation = _generation;
    return GoogleSyncDrive(session.uid, session.email, () async {
      final backup = await BackupRuntime.instance.coordinator();
      if (generation != _generation) {
        throw const SyncFailure('Account changed.');
      }
      if (!interactive && !backup.companyDriveConnected) {
        throw const SyncFailure(
            'Connect the owner’s Google Drive in Backup & Restore to continue company sync.');
      }
      return backup.drive;
    }, interactive: interactive);
  }

  Future<OpenCompany> check(CloudSession session,
      {required bool fresh, String? recoverTag}) async {
    final result = await _run(
        session,
        (sync, remote) => sync.open(remote,
            fresh: fresh,
            recoverTag: recoverTag,
            drive: _drive(session, interactive: recoverTag != null)));
    if (fresh && recoverTag != null && result == OpenCompany.restart) {
      final backup = await BackupRuntime.instance.coordinator();
      final subject = backup.drive.auth.subject;
      if (subject != null &&
          backup.drive.auth.email?.toLowerCase() ==
              session.email.toLowerCase()) {
        try {
          await backup.rememberRestoredDrive(subject);
        } catch (_) {
          // The transferred company can still open if the Windows vault is busy.
        }
      }
    }
    enabled = result == OpenCompany.active;
    return result;
  }

  Future<RecoveryRequired> freeze(CloudSession session, String tag) =>
      _run(session, (sync, remote) => sync.freeze(remote, tag));

  Future<void> start(
      Future<CloudSession> Function() session, void Function() expire) async {
    final generation = ++_generation;
    _timer?.cancel();
    _session = session;
    final binding = await _bindings.read();
    final review =
        binding != null && await (await engine()).local.needsReview();
    if (generation != _generation) return;
    enabled = binding?.access == BillingAccess.active && binding!.revision > 0;
    _expire = expire;
    grant.onCommit = _changed;
    _install(binding);
    needsReview = enabled && review;
    if (needsReview) {
      error =
          'Sync paused after restore. Review the local company before uploading.';
    }
    notifyListeners();
    _timer = Timer.periodic(_interval, (_) => unawaited(_tick()));
    unawaited(_tick());
  }

  Future<void> _tick() async {
    if (busy || !enabled || !running) return;
    final generation = _generation;
    try {
      final stamp = needsReview ? null : await (await engine()).local.stamp();
      if (generation != _generation || busy) return;
      if (!needsReview && (_sent != _committed || _stamp != stamp)) {
        await send();
      } else {
        await renew();
      }
    } catch (_) {
      if (generation == _generation) {
        final pending = error;
        if (enabled && running && grant.writable && !busy) {
          await renew();
          if (generation != _generation) return;
          error ??= pending;
        }
        error ??=
            'Sync pending. Keep billing on this PC until transfer succeeds.';
        notifyListeners();
      }
    }
  }

  Future<void> renew() async {
    final provider = _session;
    if (provider == null || !enabled || busy) return;
    final generation = _generation;
    try {
      final session = await provider();
      if (generation != _generation || busy) return;
      await _run(session,
          (sync, remote) => sync.renew(remote, drive: _drive(session)));
      final binding = await _bindings.read();
      if (generation != _generation) return;
      _install(binding);
      if (!needsReview && _sent == _committed && _stamp != null) {
        error = null;
      }
    } on BillingRevoked {
      if (generation == _generation) _reject();
    } catch (_) {
      if (generation == _generation) {
        error =
            'Sync pending. Bills are saved on this PC. Reconnect before switching PCs.';
      }
    } finally {
      notifyListeners();
    }
  }

  Future<bool> flushBeforeExit() async {
    if (!enabled) return true;
    if (busy) return false;
    await _tick();
    return !busy && error == null;
  }

  Future<void> send(
      {bool enable = false,
      bool release = false,
      bool approveRestore = false}) async {
    final provider = _session;
    if (provider == null || busy) {
      throw const SyncFailure('Wait for sync to finish and sign in again.');
    }
    final generation = _generation;
    final sequence = _committed;
    busy = true;
    if (release) grant.lock();
    error = null;
    notifyListeners();
    try {
      final sync = await engine();
      final before = await sync.local.stamp();
      final session = await provider();
      if (generation != _generation) {
        throw const SyncFailure('Account changed.');
      }
      final remote = _connect(session);
      try {
        await sync.publish(remote,
            drive: _drive(session),
            verifiedContent: _verifiedContent,
            enable: enable,
            release: release,
            approveRestore: approveRestore);
      } finally {
        remote.close();
      }
      if (generation == _generation) {
        enabled = !release;
        if (!release) {
          final binding = await _bindings.read();
          if (generation != _generation) return;
          _install(binding);
        }
        _sent = sequence;
        needsReview = false;
        _stamp = before;
        lastSent = DateTime.now();
        if (release) _timer?.cancel();
      }
    } catch (e) {
      if (generation == _generation) {
        if (e is BillingRevoked) _reject();
        error = e is SyncFailure
            ? e.message
            : 'Sync pending. Check internet and sign in online again.';
      }
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
      if (enabled &&
          running &&
          !release &&
          _sent != _committed &&
          error == null) {
        unawaited(_tick());
      }
    }
  }

  Future<T> _run<T>(CloudSession session,
      Future<T> Function(CompanySync, RealtimeStore) action) async {
    if (busy) throw const SyncFailure('Wait for the current sync to finish.');
    busy = true;
    final remote = _connect(session);
    try {
      return await action(await engine(), remote);
    } finally {
      remote.close();
      busy = false;
      notifyListeners();
    }
  }
}
