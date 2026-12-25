part of 'backup_coordinator.dart';

/// Only race read-only checks against cancellation. Account changes, catalog
/// updates and backup writes must finish before another job can start.
class _DriveConnection {
  _DriveConnection(this.controller);
  final BackupCoordinator controller;
  final _cancelled = Completer<void>();
  static const _checkLimit = Duration(seconds: 25);

  void cancel() {
    if (!controller.signingIn || _cancelled.isCompleted) return;
    _cancelled.complete();
    controller.drive.auth.cancelSignIn();
  }

  void _phase(String text, {bool cancellable = true}) {
    controller
      ..phase = text
      ..signingIn = cancellable
      .._emit();
  }

  Future<void> _check(Future<void> Function() action) async {
    await Future.any<void>([
      action(),
      _cancelled.future
          .then<void>((_) => throw StateError('Google connection cancelled.')),
    ]).timeout(_checkLimit,
        onTimeout: () => throw StateError(
            'Owner verification timed out. Check your connection and try again. Local backup is available.'));
    if (_cancelled.isCompleted) {
      throw StateError('Google connection cancelled.');
    }
  }

  Future<void> run(String? password, bool enableBackup) async {
    final c = controller;
    final auth = c.drive.auth;
    final linker = c.recoveryLinker;
    _phase('Checking the company owner…');
    await _check(c.requireOwner);
    final reconnect = linker != null &&
        password == null &&
        c.ownerAuth != null &&
        await c.ownerAuth!.isRecoveryLinkedToGoogle();
    if (linker != null && !reconnect) {
      if (password == null || password.isEmpty) {
        throw StateError('Enter your current Lotus ERP password.');
      }
      _phase('Verifying your Lotus ERP password…');
      await _check(() => linker.verifyPassword(password));
    }
    _phase(
        'Choose your company Google account in the browser. Return here after approval.');
    auth.onBrowserApproval = () => _phase('Verifying Google Drive access…');
    try {
      final owner = await c.ownerAuth?.getUserDetails();
      if (_cancelled.isCompleted) {
        throw StateError('Google connection cancelled.');
      }
      final email = owner?['username'] as String?;
      if (email != null) {
        await auth.signInFor(email, renewConsent: auth.connected);
      } else {
        await auth.signIn();
      }
    } finally {
      auth.onBrowserApproval = null;
    }
    _phase('Linking the verified Google account…', cancellable: false);
    if (linker != null) {
      try {
        // signIn has just checked Google userinfo and persisted that identity.
        final identity = auth.signedInIdentity;
        if (identity == null) {
          throw StateError('Google did not verify the selected account.');
        }
        if (reconnect) {
          if (!await linker.isLinked(identity.subject)) {
            throw StateError(
                'Choose the original Google account for this company.');
          }
        } else {
          await linker.link(identity, password!);
        }
        c.recoveryLinked = true;
        c.resetProtection();
      } catch (_) {
        c.recoveryLinked = false;
        await auth.forgetLocalConnection();
        rethrow;
      }
    }
    if (enableBackup && !c.settings!.googleDriveEnabled) {
      await c._requireCompanyDrive();
      final updated = c.settings!.copyWith(googleDriveEnabled: true);
      await c.store.saveSettings(updated);
      c.settings = updated;
    }
    _phase('Connected. Checking available Drive backups…', cancellable: false);
    try {
      // Listing is read-only. A slow listing must not hold the local backup
      // lock or write to the catalog after the user has returned to billing.
      c.cloudRecords =
          await c.drive.list().timeout(const Duration(seconds: 12));
      c.lastDriveCheck = DateTime.now();
    } catch (_) {
      c.error =
          'Google account linked. Could not load Drive history. Refresh when online.';
    }
  }
}
