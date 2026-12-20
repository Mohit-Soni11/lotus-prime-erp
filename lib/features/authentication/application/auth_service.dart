import 'dart:async';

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
      DateTime Function()? clock})
      : _sessions = sessionStore,
        _cloud = cloud,
        _clock = clock ?? DateTime.now;

  static final _instance = AuthService.withGateway(LocalAccountRepository(),
      sessionStore: const SecureLocalSessionStore(),
      cloud: FirebaseEmailRecoveryGateway(
          apiKey: FirebaseEmailConfig.load()?.apiKey ?? ''));
  factory AuthService() => _instance;

  final LocalAccountRepository _accounts;
  final LocalSessionStore _sessions;
  final CloudAuthGateway _cloud;
  final DateTime Function() _clock;
  final _changes = StreamController<String?>.broadcast(sync: true);
  String? _owner;
  String? _refreshToken;
  int _generation = 0;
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
          if (generation == _generation) {
            await _accept(account, session, generation);
          }
        } on CloudAuthException catch (error) {
          if (error.rejected && generation == _generation) {
            await _sessions.clear();
          }
        }
      } else {
        await _sessions.clear();
      }
    }
    yield _owner;
    yield* _changes.stream;
  }

  static void _checkIdentity(
      Map<String, Object?> account, CloudSession session) {
    final pinned = account['firebase_uid'];
    if (session.uid.isEmpty ||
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
    _owner = uid;
  }

  @override
  Future<SessionCheck> validateCurrentSession() =>
      _checking ??= _validate().whenComplete(() => _checking = null);

  Future<SessionCheck> _validate() async {
    final generation = _generation;
    final token = _refreshToken;
    if (_owner == null || token == null) return _signedOut;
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
      if (token != session.refreshToken) {
        await _accept(account, session, generation);
      }
      return const SessionCheck(SessionCheckStatus.authorized, '');
    } on CloudAuthException catch (error) {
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
    final generation = ++_generation;
    try {
      final account = await _accounts.read();
      final email = username.trim().toLowerCase();
      if (account == null || email != account['email'] || password.isEmpty) {
        return const AuthResult(
            AuthResultCode.failure, 'Email or password is incorrect.');
      }
      final session = await _cloud.signIn(email, password);
      _checkIdentity(account, session);
      await _accept(account, session, generation);
      _changes.add(_owner);
      return const AuthResult(AuthResultCode.success, 'Signed in.');
    } on CloudAuthException catch (error) {
      return AuthResult(AuthResultCode.failure, error.message);
    } catch (_) {
      return const AuthResult(AuthResultCode.failure,
          'Sign-in failed. Check your connection and try again.');
    }
  }

  @override
  Future<void> signOut() async {
    ++_generation;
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
    final session = await _cloud.signIn(owner['email'] as String, password);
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
      final owner = await _accounts.read();
      if (owner?['email'] == normalized) await _cloud.sendResetLink(normalized);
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
