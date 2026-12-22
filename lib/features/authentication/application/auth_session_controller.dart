import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/auth_result.dart';
import 'auth_service.dart';
import '../domain/auth_session_gateway.dart';

enum AuthSessionStatus { checking, signedOut, authorized, unavailable }

class AuthSessionController extends ChangeNotifier {
  AuthSessionController({AuthSessionGateway? gateway})
      : _gateway = gateway ?? AuthService();

  static final AuthSessionController instance = AuthSessionController();

  final AuthSessionGateway _gateway;
  StreamSubscription<String?>? _subscription;
  Timer? _recheck;
  AuthSessionStatus _status = AuthSessionStatus.checking;
  String _message = '';
  int _generation = 0;
  bool _interactiveOperation = false;

  AuthSessionStatus get status => _status;
  String get message => _message;

  void start() {
    _subscription ??= _gateway.authUserIds().listen(
          _onAuthUserChanged,
          onError: (Object _) => _setStatus(
            AuthSessionStatus.unavailable,
            'Could not verify the account. Check your connection and retry.',
          ),
        );
  }

  Future<void> _onAuthUserChanged(String? userId,
      {bool background = false}) async {
    final generation = ++_generation;
    if (_interactiveOperation) return;
    if (userId == null) {
      _setStatus(AuthSessionStatus.signedOut);
      return;
    }

    final gateway = _gateway;
    if (!background &&
        gateway is AuthService &&
        gateway.consumeStartupVerification(userId)) {
      _setStatus(AuthSessionStatus.authorized);
      return;
    }
    if (!background) _setStatus(AuthSessionStatus.checking);
    final check = await _gateway.validateCurrentSession();
    if (generation != _generation ||
        _interactiveOperation ||
        _gateway.currentUserId != userId) {
      return;
    }
    switch (check.status) {
      case SessionCheckStatus.authorized:
        _setStatus(AuthSessionStatus.authorized);
      case SessionCheckStatus.unavailable:
        _setStatus(AuthSessionStatus.unavailable, check.message);
      case SessionCheckStatus.rejected:
        try {
          await _gateway.signOut();
          if (generation == _generation) {
            _setStatus(AuthSessionStatus.signedOut, check.message);
          }
        } catch (_) {
          _setStatus(
            AuthSessionStatus.unavailable,
            'Could not end the invalid session. Retry or restart the app.',
          );
        }
    }
  }

  Future<AuthResult> loginUser({
    required String username,
    required String password,
  }) =>
      _login(() => _gateway.loginUser(username: username, password: password));

  Future<AuthResult> unlockOffline() async {
    final gateway = _gateway;
    if (gateway is OfflineUnlockGateway) {
      return _login((gateway as OfflineUnlockGateway).unlockOffline);
    }
    return const AuthResult(
        AuthResultCode.failure, 'Offline access is unavailable.');
  }

  Future<AuthResult> _login(Future<AuthResult> Function() action) async {
    _interactiveOperation = true;
    ++_generation;
    try {
      final result = await action();
      final authorized = result.isSuccess && _gateway.currentUserId != null;
      _setStatus(authorized
          ? AuthSessionStatus.authorized
          : AuthSessionStatus.signedOut);
      if (result.isSuccess && !authorized) {
        return const AuthResult(
          AuthResultCode.failure,
          'Sign in could not be completed. Please try again.',
        );
      }
      return result;
    } catch (_) {
      _setStatus(
        AuthSessionStatus.unavailable,
        'Sign in could not be completed. Please retry.',
      );
      return const AuthResult(
        AuthResultCode.failure,
        'Sign in could not be completed. Please retry.',
      );
    } finally {
      _interactiveOperation = false;
    }
  }

  Future<AuthResult> registerOwner({
    required String username,
    required String password,
    required String ownerName,
    required String mobile,
    String? companyName,
  }) async {
    _interactiveOperation = true;
    ++_generation;
    try {
      return await _gateway.registerOwner(
        username: username,
        password: password,
        ownerName: ownerName,
        mobile: mobile,
        companyName: companyName,
      );
    } catch (_) {
      return const AuthResult(
        AuthResultCode.failure,
        'Account could not be created. Please try again.',
      );
    } finally {
      try {
        if (_gateway.currentUserId != null) {
          await _gateway.signOut();
        }
        _setStatus(AuthSessionStatus.signedOut);
      } catch (_) {
        _setStatus(
          AuthSessionStatus.unavailable,
          'Could not complete sign-out after account creation.',
        );
      } finally {
        _interactiveOperation = false;
      }
    }
  }

  Future<void> retry() => _onAuthUserChanged(_gateway.currentUserId);

  Future<void> signOut() async {
    _interactiveOperation = true;
    ++_generation;
    try {
      await _gateway.signOut();
      _setStatus(AuthSessionStatus.signedOut);
    } catch (_) {
      _setStatus(
        AuthSessionStatus.unavailable,
        'Could not sign out. Please retry.',
      );
    } finally {
      _interactiveOperation = false;
    }
  }

  void _setStatus(AuthSessionStatus status, [String message = '']) {
    _recheck?.cancel();
    if (status == AuthSessionStatus.authorized) {
      _recheck = Timer(const Duration(minutes: 5), () {
        if (!_interactiveOperation) {
          unawaited(
              _onAuthUserChanged(_gateway.currentUserId, background: true));
        }
      });
    }
    if (_status == status && _message == message) return;
    _status = status;
    _message = message;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_generation;
    _recheck?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
