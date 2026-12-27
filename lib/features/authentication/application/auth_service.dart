import 'dart:async';
import 'dart:io';
import '../../../core/storage/company_workspace.dart';
import '../data/offline_access.dart';
import '../../company_sync/application/company_sync.dart';
import '../../settings/backup_restore/application/backup_runtime.dart';
import '../../company_sync/application/sync_runtime.dart';
import '../../company_sync/data/realtime_store.dart';

import 'package:uuid/uuid.dart';

import '../domain/auth_result.dart';
import '../domain/auth_session_gateway.dart';
import '../domain/cloud_auth_gateway.dart';
import '../data/firebase_email_config.dart';
import '../data/firebase_email_recovery_gateway.dart';
import '../data/local_account_repository.dart';
import '../data/local_session_store.dart';
import '../domain/password_policy.dart';
import '../domain/password_recovery_actions.dart';

class AuthService implements AuthSessionGateway, PasswordRecoveryActions {
  AuthService.withGateway(this._accounts,
      {required LocalSessionStore sessionStore,
      required CloudAuthGateway cloud,
      this.offlineAccess,
      this.sync,
      DateTime Function()? clock})
      : _sessions = sessionStore,
        _cloud = cloud,
        _clock = clock ?? DateTime.now;

  static final _instance = AuthService.withGateway(LocalAccountRepository(),
      sync: Platform.isWindows ? SyncRuntime.instance : null,
      offlineAccess: Platform.isWindows ? OfflineAccess.windows() : null,
      sessionStore: const SecureLocalSessionStore(),
      cloud: FirebaseEmailRecoveryGateway(
          apiKey: FirebaseEmailConfig.load()?.apiKey ?? ''));
  factory AuthService() => _instance;

  final LocalAccountRepository _accounts;
  final OfflineAccess? offlineAccess;
  final SyncRuntime? sync;
  CompanyWorkspace? _nextWorkspace;
  RecoveryRequired? recovery;
  ({CloudSession session, DateTime expires})? _backupLogin;

  ({CloudSession value, DateTime expires})? _recentLogin;

  void endBackupLogin() {
    _backupLogin = null;
    _recentLogin = null;
  }

  bool canResumeLogin(String email) {
    final recent = _recentLogin;
    return recent != null &&
        _owner == null &&
        recent.value.email == email.trim().toLowerCase() &&
        _clock().isBefore(recent.expires);
  }

  Future<void> prepareRestoreRestart() async {
    final recent = _recentLogin;
    if (recent == null || !canResumeLogin(recent.value.email)) return;
    await BackupRuntime.instance.prepareSignIn(recent.value);
    endBackupLogin();
  }

  Future<CloudSession> backupAuthorization(
      {String? freshOwner, String? password, String? mobile}) async {
    if (freshOwner != null) {
      final pending = _backupLogin;
      if (_owner != null ||
          pending == null ||
          pending.session.uid != freshOwner ||
          !_clock().isBefore(pending.expires) ||
          !CompanyWorkspace.active.matches(freshOwner)) {
        throw const CloudAuthException('Sign in again to recover your backup.');
      }
      return pending.session;
    }
    if (_offline || _owner == null) throw _mismatch;
    final verified = password == null
        ? await _syncSession()
        : await _reauthenticate(password);
    final account = await _current();
    _checkIdentity(account, verified);
    if (mobile != null && account['mobile'] != mobile) {
      throw const CloudAuthException(
          'Enter the mobile number registered in your owner profile.');
    }
    return CloudSession(verified.uid, verified.email, verified.idToken, '');
  }

  void _expireBilling() {
    if (_owner != null) unawaited(signOut());
  }

  Future<void> switchWorkspace() async {
    final next = _nextWorkspace;
    if (next == null || _owner != null || sync?.busy == true) throw _mismatch;
    _nextWorkspace = null;
    await _sessions.clear();
    await next.selectForRestart();
  }

  CloudSession? _verified;
  DateTime? _verifiedAt;

  Future<CloudSession> _syncSession() async {
    final owner = await _current();
    final generation = _generation;
    final cached = _verified;
    if (cached != null &&
        _verifiedAt != null &&
        _clock().difference(_verifiedAt!) < const Duration(minutes: 40)) {
      _checkIdentity(owner, cached);
      return cached;
    }
    final token = _refreshToken;
    if (token == null) {
      throw const SyncFailure('Sign in online to resume cloud sync.');
    }
    CloudSession session;
    try {
      session = await _cloud.refresh(token);
      if (generation != _generation) throw _mismatch;
      _checkIdentity(owner, session);
    } on CloudAuthException catch (error) {
      if (generation == _generation && error.rejected) {
        try {
          await offlineAccess?.clear();
        } finally {
          if (generation == _generation) await signOut();
        }
      }
      rethrow;
    }
    _refreshToken = session.refreshToken;
    _offline = false;
    _verified = session;
    _verifiedAt = _clock();
    return session;
  }

  bool _offline = false;
  bool get offline => _offline;
  final LocalSessionStore _sessions;
  final CloudAuthGateway _cloud;
  final DateTime Function() _clock;
  final _changes = StreamController<String?>.broadcast(sync: true);
  String? _owner;
  String? _refreshToken;
  int _generation = 0;
  int? _startupVerification;

  // Only the first session event may consume the live refresh from startup.
  // Every later check, including backup authorization, still validates online.
  bool consumeStartupVerification(String userId) {
    final current = _startupVerification;
    _startupVerification = null;
    return current == _generation && _owner == userId && !_offline;
  }

  Future<SessionCheck>? _checking;
  DateTime? _lastEmailSentAt;
  bool _sendingReset = false;
  bool _registering = false;
  static const _mismatch = CloudAuthException(
      'Sign in with the verified email for this company.',
      rejected: true);
  static const _signedOut =
      SessionCheck(SessionCheckStatus.rejected, 'Please sign in again.');

  bool get isEmailRecoveryAvailable => _cloud.isConfigured;
  @override
  String? get currentUserId => _owner;

  Future<bool> hasOwnerAccount() async => await _accounts.read() != null;

  Future<bool> canUnlockOffline() async =>
      await offlineAccess?.valid(await _accounts.read()) ?? false;

  Future<AuthResult> _offlineLogin(
      String email, String password, int generation) async {
    const denied = AuthResult(AuthResultCode.failure,
        'Cannot sign in offline. Check your email and password or sign in online on this PC first.');
    try {
      final account = await _accounts.read();
      if (account == null || account['email'] != email || _owner != null) {
        return denied;
      }
      final uid = account['firebase_uid'];
      if (uid is! String ||
          !CompanyWorkspace.active.matches(uid) ||
          (sync != null && !await sync!.offlineAllowed(uid))) {
        return denied;
      }
      final token = await offlineAccess?.unlock(account, password);
      if (token == null || generation != _generation) return denied;
      final current = await _accounts.read();
      if (current?['uid'] != account['uid'] ||
          current?['firebase_uid'] != uid ||
          current?['email'] != email ||
          generation != _generation) {
        return denied;
      }
      _refreshToken = token;
      _verified = null;
      _offline = true;
      _owner = account['uid'] as String;
      await _startSync(generation);
      _changes.add(_owner);
      return const AuthResult(AuthResultCode.success, 'Working offline.');
    } catch (_) {
      return denied;
    }
  }

  Future<bool> hasActiveLocalOwner() async {
    final owner = await _accounts.read();
    return _owner != null &&
        owner?['uid'] == _owner &&
        owner?['firebase_uid'] != null;
  }

  @override
  Stream<String?> authUserIds() async* {
    final generation = _generation;
    final saved = await _sessions.readRefreshToken();
    if (saved != null && generation == _generation) {
      final account = await _accounts.read();
      if (account?['firebase_uid'] != null) {
        try {
          final session = await _cloud.refresh(saved);
          _checkIdentity(account!, session);
          if (sync != null &&
              await sync!.check(session, fresh: false) == OpenCompany.restart) {
            await _sessions.clear();
          } else if (generation == _generation) {
            await _accept(account, session, generation);
            if (generation == _generation) _startupVerification = generation;
          }
        } on SyncFailure {
          await _sessions.clear();
        } on CloudAuthException catch (error) {
          if (error.rejected && generation == _generation) {
            await _sessions.clear();
            await offlineAccess?.clear();
          }
        }
      } else {
        await _sessions.clear();
      }
    }
    try {
      yield _owner;
    } finally {
      _startupVerification = null;
    }
    yield* _changes.stream;
  }

  static void _checkIdentity(
      Map<String, Object?> account, CloudSession session) {
    final pinned = account['firebase_uid'];
    if (session.uid.isEmpty ||
        !CompanyWorkspace.active.matches(session.uid) ||
        session.email != account['email'] ||
        (pinned != null && pinned != session.uid) ||
        (pinned == null && account['recovery_google_subject'] == null)) {
      throw _mismatch;
    }
  }

  Future<void> _accept(Map<String, Object?> account, CloudSession session,
      int generation) async {
    if (generation != _generation) throw _mismatch;
    final uid = account['uid'] as String;
    if (account['firebase_uid'] == null &&
        !await _accounts.bindUid(uid, session.email, session.uid)) {
      throw _mismatch;
    }
    if (generation != _generation) throw _mismatch;
    await _sessions.writeRefreshToken(session.refreshToken);
    if (generation != _generation) {
      if (_owner == null) await _sessions.clear();
      throw _mismatch;
    }
    _refreshToken = session.refreshToken;
    _verified = session;
    _verifiedAt = _clock();
    _offline = false;
    _owner = uid;
    await _startSync(generation);
  }

  Future<void> _startSync(int generation) async {
    try {
      await sync?.start(_syncSession, _expireBilling);
      if (generation != _generation) throw _mismatch;
    } catch (_) {
      // A handoff or revocation may have changed the local binding.
      if (generation == _generation) await signOut();
      rethrow;
    }
  }

  @override
  Future<SessionCheck> validateCurrentSession() =>
      _checking ??= _validate().whenComplete(() => _checking = null);

  Future<SessionCheck> _validate() async {
    final generation = _generation;
    final token = _refreshToken;
    if (_owner == null) return _signedOut;
    if (token == null) return _signedOut;
    try {
      final account = await _accounts.read();
      if (account == null ||
          account['uid'] != _owner ||
          account['firebase_uid'] == null) {
        return _signedOut;
      }
      final session = await _cloud.refresh(token);
      _checkIdentity(account, session);
      if (generation != _generation) return _signedOut;
      _offline = false;
      _verified = session;
      _verifiedAt = _clock();
      _refreshToken = session.refreshToken;
      if (token != session.refreshToken) {
        await _sessions.writeRefreshToken(session.refreshToken);
      }
      return const SessionCheck(SessionCheckStatus.authorized, '');
    } on CloudAuthException catch (error) {
      if (error.rejected && generation == _generation) {
        await offlineAccess?.clear();
      } else if (!error.rejected &&
          offlineAccess != null &&
          await hasActiveLocalOwner() &&
          generation == _generation) {
        _offline = true;
        return const SessionCheck(
            SessionCheckStatus.authorized, 'Working offline');
      }
      return SessionCheck(
          error.rejected
              ? SessionCheckStatus.rejected
              : SessionCheckStatus.unavailable,
          error.message);
    } catch (_) {
      return const SessionCheck(SessionCheckStatus.unavailable,
          'Could not verify the session. Retry.');
    }
  }

  @override
  Future<AuthResult> loginUser(
      {required String username, required String password}) async {
    _nextWorkspace = null;
    recovery = null;
    endBackupLogin();
    final generation = ++_generation;
    CloudSession? verifiedLogin;
    try {
      final email = username.trim().toLowerCase();
      if (!_validEmail(email) || password.isEmpty) {
        return const AuthResult(
            AuthResultCode.failure, 'Email or password is incorrect.');
      }
      CloudSession session;
      try {
        session = await _cloud.signIn(email, password);
      } on CloudAuthException catch (e) {
        if (e.networkUnavailable && !e.rejected && offlineAccess != null) {
          return _offlineLogin(email, password, generation);
        }
        if (e.rejected && offlineAccess != null && generation == _generation) {
          final local = await _accounts.read();
          // A rejected previously valid password can indicate a remote reset.
          if (local != null &&
              local['email'] == email &&
              await offlineAccess!.unlock(local, password) != null &&
              generation == _generation) {
            await offlineAccess!.clear();
          }
        }
        rethrow;
      }
      if (generation != _generation ||
          session.email != email ||
          session.uid.isEmpty) {
        throw _mismatch;
      }
      final account = await _accounts.read();
      final currentUid = account?['firebase_uid'] as String?;
      if (sync != null &&
          (currentUid != null && currentUid != session.uid ||
              !CompanyWorkspace.active.matches(session.uid))) {
        if (account?['email'] == session.email || generation != _generation) {
          throw _mismatch;
        }
        _nextWorkspace = CompanyWorkspace.active
            .destination(localOwner: currentUid, verifiedOwner: session.uid);
        return const AuthResult(AuthResultCode.switchWorkspace,
            'Open the verified account in a separate company workspace.');
      }
      if (account != null) _checkIdentity(account, session);
      verifiedLogin = session;
      if (sync != null &&
          await sync!.check(session, fresh: account == null) ==
              OpenCompany.restart) {
        if (generation != _generation) throw _mismatch;
        _recentLogin =
            (value: session, expires: _clock().add(const Duration(minutes: 4)));
        return const AuthResult(AuthResultCode.syncRestart,
            'Latest company records verified. Restart to finish opening this company.');
      }
      if (account == null) {
        // A verified login can start recovery, never grant access to unrelated files.
        _recentLogin = (
          value: session,
          expires: _clock().add(const Duration(minutes: 10))
        );
        _backupLogin = (
          session:
              CloudSession(session.uid, session.email, session.idToken, ''),
          expires: _clock().add(const Duration(minutes: 10))
        );
        return AuthResult(AuthResultCode.recoveryRequired,
            'Account verified. Restore your company backup to use it on this computer.',
            verifiedOwnerId: session.uid);
      }
      await _accept(account, session, generation);
      if (offlineAccess != null) {
        try {
          await offlineAccess!.remember(
              {...account, 'firebase_uid': session.uid},
              password,
              session.refreshToken);
          if (generation != _generation) await offlineAccess!.clear();
        } catch (_) {
          try {
            await offlineAccess!.clear();
          } catch (_) {}
          if (generation != _generation) throw _mismatch;
          _changes.add(_owner);
          return const AuthResult(AuthResultCode.success,
              'Signed in. Offline sign-in could not be saved on this PC.');
        }
      }
      if (generation != _generation) throw _mismatch;
      _changes.add(_owner);
      return const AuthResult(AuthResultCode.success, 'Signed in.');
    } on SyncOffline catch (error) {
      if (verifiedLogin != null && offlineAccess != null) {
        return _offlineLogin(verifiedLogin.email, password, generation);
      }
      return AuthResult(AuthResultCode.failure, error.message);
    } on RecoveryRequired catch (error) {
      if (verifiedLogin == null || generation != _generation) {
        return const AuthResult(AuthResultCode.failure, 'Sign in again.');
      }
      _recentLogin = (
        value: verifiedLogin,
        expires: _clock().add(const Duration(minutes: 4))
      );
      recovery = error;
      return AuthResult(
          AuthResultCode.deviceRecovery,
          error is DriveRestoreRequired
              ? 'Company found. Restore from Google Drive to continue.'
              : 'Another laptop has billing access.');
    } on SyncFailure catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    } catch (_) {
      return const AuthResult(AuthResultCode.failure,
          'Sign-in failed. Check your connection and try again.');
    }
  }

  Future<bool> recoverDevice(String email, String password,
      {required bool freeze}) async {
    final pending = recovery;
    final generation = _generation;
    if (pending == null || sync == null || _owner != null) throw _mismatch;
    final normalized = email.trim().toLowerCase();
    final verified = !freeze &&
            pending is DriveRestoreRequired &&
            canResumeLogin(normalized) &&
            password.isEmpty
        ? _recentLogin!.value
        : await _cloud.signIn(normalized, password);
    final account = await _accounts.read();
    if (account != null) _checkIdentity(account, verified);
    if (generation != _generation ||
        verified.email != normalized ||
        !CompanyWorkspace.active.matches(verified.uid) ||
        pending != recovery) {
      throw _mismatch;
    }
    if (freeze) {
      recovery = await sync!.freeze(verified, pending.tag);
      return false;
    }
    final result = await sync!
        .check(verified, fresh: account == null, recoverTag: pending.tag);
    if (result != OpenCompany.restart) {
      throw const SyncFailure('Company state changed. Sign in again.');
    }
    _recentLogin =
        (value: verified, expires: _clock().add(const Duration(minutes: 2)));
    recovery = null;
    return true;
  }

  @override
  Future<void> signOut() async {
    endBackupLogin();
    recovery = null;
    ++_generation;
    sync?.stop();
    _verified = null;
    _offline = false;
    _owner = null;
    _refreshToken = null;
    _changes.add(null);
    await _sessions.clear();
  }

  @override
  Future<AuthResult> registerOwner(
          {required String username,
          required String password,
          required String ownerName,
          required String mobile,
          String? companyName}) async =>
      const AuthResult(AuthResultCode.failure,
          'Verify the company email through Create Company.');

  Future<AuthResult> registerVerifiedCompany(
      {required String email,
      required String password,
      required String ownerName,
      required String mobile,
      required String companyName,
      required String googleSubject}) async {
    final normalized = email.trim().toLowerCase();
    final problem = PasswordPolicy.validate(password);
    if (problem != null) return AuthResult(AuthResultCode.failure, problem);
    if (ownerName.trim().isEmpty ||
        companyName.trim().isEmpty ||
        googleSubject.trim().isEmpty ||
        !_validEmail(normalized) ||
        !RegExp(r'^\d{10}$').hasMatch(mobile.trim())) {
      return const AuthResult(AuthResultCode.failure,
          'Verify your email and complete all company details.');
    }
    if (_registering) {
      return const AuthResult(
          AuthResultCode.failure, 'Registration is already in progress.');
    }
    _registering = true;
    try {
      if (await hasOwnerAccount()) {
        return const AuthResult(
            AuthResultCode.failure, 'This installation already has an owner.');
      }
      final created = await _cloud.register(normalized, password);
      final now = _clock().toUtc().toIso8601String();
      await _accounts.create({
        'uid': const Uuid().v4(),
        'firebase_uid': created.uid,
        'email': normalized,
        'username': normalized,
        'name': ownerName.trim(),
        'mobile': mobile.trim(),
        'registration_company_name': companyName.trim(),
        'recovery_google_subject': googleSubject.trim(),
        'created_at': now,
        'updated_at': now,
      });
      return AuthResult(
          AuthResultCode.success,
          created.mailSent
              ? 'Company created. Verify the email from Lotus ERP before signing in.'
              : 'Company created. Sign in to request another verification email.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    } catch (_) {
      return const AuthResult(AuthResultCode.failure,
          'Could not save the owner profile. Check your storage before retrying.');
    } finally {
      _registering = false;
    }
  }

  Future<Map<String, Object?>> _current() async {
    final owner = await _accounts.read();
    if (_owner == null || owner == null || owner['uid'] != _owner) {
      throw _mismatch;
    }
    return owner;
  }

  Future<CloudSession> _reauthenticate(String password) async {
    final owner = await _current();
    final generation = _generation;
    final session = await _cloud.signIn(owner['email'] as String, password).timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw const CloudAuthException(
            'Password verification timed out. Check your internet connection and retry.'));
    _checkIdentity(owner, session);
    if (_generation != generation) throw _mismatch;
    return session;
  }

  Future<AuthResult> verifyRecoverySetupPassword(String currentPassword) async {
    try {
      await _reauthenticate(currentPassword);
      return const AuthResult(AuthResultCode.success, 'Password verified.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    }
  }

  Future<AuthResult> changePassword(
      {required String currentPassword, required String newPassword}) async {
    final problem = PasswordPolicy.validate(newPassword);
    if (problem != null || currentPassword == newPassword) {
      return AuthResult(
          AuthResultCode.failure, problem ?? 'Choose a different password.');
    }
    try {
      final session = await _reauthenticate(currentPassword);
      await _cloud.changePassword(session.idToken, newPassword);
      await offlineAccess?.clear();
      await signOut();
      return const AuthResult(
          AuthResultCode.success, 'Password updated. Sign in again.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    }
  }

  @override
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (!_validEmail(normalized)) {
      return const AuthResult(
          AuthResultCode.failure, 'Enter a valid email address.');
    }
    final last = _lastEmailSentAt;
    if (_sendingReset ||
        (last != null &&
            _clock().difference(last) < const Duration(minutes: 1))) {
      return const AuthResult(AuthResultCode.failure,
          'Wait one minute before requesting another link.');
    }
    _sendingReset = true;
    try {
      await _cloud.sendResetLink(normalized);
      _lastEmailSentAt = _clock();
      return const AuthResult(AuthResultCode.success,
          'If registered, a reset link will arrive shortly.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    } finally {
      _sendingReset = false;
    }
  }

  static bool _validEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

  Future<bool> isRecoveryLinkedToGoogle({String? subject}) async {
    final owner = await _accounts.read();
    return _owner != null &&
        owner?['uid'] == _owner &&
        owner?['recovery_google_subject'] != null &&
        (subject == null || owner?['recovery_google_subject'] == subject);
  }

  Future<AuthResult> linkRecoveryToGoogleAccount(
      {required String currentPassword,
      required String email,
      required String googleSubject}) async {
    try {
      final verified = await _reauthenticate(currentPassword);
      if (verified.email != email.trim().toLowerCase() ||
          googleSubject.trim().isEmpty) {
        throw _mismatch;
      }
      await _accounts.update(_owner!, {
        'recovery_google_subject': googleSubject,
        'updated_at': _clock().toUtc().toIso8601String()
      });
      return const AuthResult(AuthResultCode.success, 'Google Drive linked.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    }
  }

  Future<void> unlinkGoogleRecovery() async {
    final owner = await _current();
    await _accounts.update(owner['uid'] as String, {
      'recovery_google_subject': null,
      'updated_at': _clock().toUtc().toIso8601String()
    });
  }

  Future<Map<String, dynamic>?> getUserDetails() async {
    final record = await _accounts.read();
    if (_owner == null || record == null || record['uid'] != _owner) {
      return null;
    }
    return {
      'uid': record['uid'],
      'username': record['email'],
      'name': record['name'],
      'mobile': record['mobile'],
      'registrationCompanyName': record['registration_company_name'],
      'role': 'OWNER',
      'isActive': true,
      'createdAt': record['created_at'],
      'lastPasswordChangedAt': record['last_password_changed_at'],
    };
  }

  Future<AuthResult> updateProfile(
      {required String name, required String mobile}) async {
    if (_owner == null ||
        name.trim().isEmpty ||
        !RegExp(r'^\d{10}$').hasMatch(mobile.trim())) {
      return const AuthResult(
          AuthResultCode.failure, 'Check the name and 10-digit phone number.');
    }
    await _accounts.update(_owner!, {
      'name': name.trim(),
      'mobile': mobile.trim(),
      'updated_at': _clock().toUtc().toIso8601String()
    });
    return const AuthResult(AuthResultCode.success, 'Profile updated.');
  }
}
