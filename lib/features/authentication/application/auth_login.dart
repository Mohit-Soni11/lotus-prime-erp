part of 'auth_service.dart';

extension _LoginFlow on AuthService {
  Future<CloudSession> _syncSession() async {
    final owner = await _current();
    final generation = _generation;
    final cached = _verified;
    if (cached != null &&
        _verifiedAt != null &&
        _clock().difference(_verifiedAt!) < const Duration(minutes: 40)) {
      AuthService._checkIdentity(owner, cached);
      return cached;
    }
    final token = _refreshToken;
    if (token == null) {
      throw const SyncFailure('Sign in online to resume cloud sync.');
    }
    CloudSession session;
    try {
      session = await _cloud.refresh(token);
      if (generation != _generation) throw AuthService._mismatch;
      AuthService._checkIdentity(owner, session);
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

  Future<void> _accept(Map<String, Object?> account, CloudSession session,
      int generation) async {
    if (generation != _generation) throw AuthService._mismatch;
    final uid = account['uid'] as String;
    if (account['firebase_uid'] == null &&
        !await _accounts.bindUid(uid, session.email, session.uid)) {
      throw AuthService._mismatch;
    }
    if (generation != _generation) throw AuthService._mismatch;
    await _sessions.writeRefreshToken(session.refreshToken);
    if (generation != _generation) {
      if (_owner == null) await _sessions.clear();
      throw AuthService._mismatch;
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
      if (generation != _generation) throw AuthService._mismatch;
    } catch (_) {
      // A handoff or revocation may have changed the local binding.
      if (generation == _generation) await signOut();
      rethrow;
    }
  }

  Future<SessionCheck> _validate() async {
    final generation = _generation;
    final token = _refreshToken;
    if (_owner == null) return AuthService._signedOut;
    if (token == null) return AuthService._signedOut;
    try {
      final account = await _accounts.read();
      if (account == null ||
          account['uid'] != _owner ||
          account['firebase_uid'] == null) {
        return AuthService._signedOut;
      }
      final session = await _cloud.refresh(token);
      AuthService._checkIdentity(account, session);
      if (generation != _generation) return AuthService._signedOut;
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

  Future<AuthResult> _login(
      {required String username, required String password}) async {
    _nextWorkspace = null;
    recovery = null;
    endBackupLogin();
    final generation = ++_generation;
    CloudSession? verifiedLogin;
    try {
      final email = username.trim().toLowerCase();
      if (!AuthService._validEmail(email) || password.isEmpty) {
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
        throw AuthService._mismatch;
      }
      final account = await _accounts.read();
      final currentUid = account?['firebase_uid'] as String?;
      if (sync != null &&
          (currentUid != null && currentUid != session.uid ||
              !CompanyWorkspace.active.matches(session.uid))) {
        if (account?['email'] == session.email || generation != _generation) {
          throw AuthService._mismatch;
        }
        _nextWorkspace = CompanyWorkspace.active
            .destination(localOwner: currentUid, verifiedOwner: session.uid);
        return const AuthResult(AuthResultCode.switchWorkspace,
            'Open the verified account in a separate company workspace.');
      }
      if (account != null) AuthService._checkIdentity(account, session);
      verifiedLogin = session;
      if (sync != null &&
          await sync!.check(session, fresh: account == null) ==
              OpenCompany.restart) {
        if (generation != _generation) throw AuthService._mismatch;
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
          if (generation != _generation) throw AuthService._mismatch;
          _changes.add(_owner);
          return const AuthResult(AuthResultCode.success,
              'Signed in. Offline sign-in could not be saved on this PC.');
        }
      }
      if (generation != _generation) throw AuthService._mismatch;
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
}
