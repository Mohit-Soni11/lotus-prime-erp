import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_runtime.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import '../domain/auth_result.dart';
import 'auth_service.dart';

class CompanyGoogleEnrollment {
  CompanyGoogleEnrollment({
    AuthService? authService,
    Future<BackupCoordinator> Function()? coordinator,
  })  : _authService = authService ?? AuthService(),
        _coordinator = coordinator ?? BackupRuntime.instance.coordinator;

  final AuthService _authService;
  final Future<BackupCoordinator> Function() _coordinator;
  VerifiedGoogleIdentity? _verifiedIdentity;
  GoogleDriveAuth? _activeAuth;
  bool _verificationCancelled = false;
  bool _hasPendingConnection = false;

  bool get hasVerifiedEmail => _verifiedIdentity != null;

  void cancelVerification() {
    _verificationCancelled = true;
    _verifiedIdentity = null;
    _activeAuth?.cancelSignIn();
  }

  Future<void> verifyEmail(String email) async {
    _verificationCancelled = false;
    _verifiedIdentity = null;
    if (await _authService.hasOwnerAccount()) {
      throw StateError('This installation already has a company account.');
    }
    final backup = await _coordinator();
    final google = backup.drive.auth;
    if (!google.configured) {
      throw StateError(
          'Google email verification is unavailable in this build.');
    }
    if (backup.busy) {
      throw StateError('Another backup operation is in progress.');
    }

    try {
      _activeAuth = google;
      if (_verificationCancelled) {
        throw StateError('Google sign-in was cancelled. Try again.');
      }
      if (google.connected) await google.forgetLocalConnection();
      if (_verificationCancelled) {
        throw StateError('Google sign-in was cancelled. Try again.');
      }
      await google.signInFor(email, companyRegistration: true);
      if (_verificationCancelled) {
        throw StateError('Google sign-in was cancelled. Try again.');
      }
      final identity = await google.verifiedIdentity();
      if (_verificationCancelled) {
        throw StateError('Google sign-in was cancelled. Try again.');
      }
      if (identity.email.trim().toLowerCase() != email.trim().toLowerCase()) {
        throw StateError('Choose $email in Google sign-in to verify it.');
      }
      _verifiedIdentity = identity;
      _hasPendingConnection = true;
    } catch (_) {
      await google.forgetLocalConnection();
      _hasPendingConnection = false;
      rethrow;
    } finally {
      _activeAuth = null;
    }
  }

  Future<AuthResult> createVerifiedCompany({
    required String email,
    required String password,
    required String ownerName,
    required String mobile,
    required String companyName,
  }) async {
    final verified = _verifiedIdentity;
    final normalizedEmail = email.trim().toLowerCase();
    if (verified == null ||
        verified.email.trim().toLowerCase() != normalizedEmail) {
      return const AuthResult(AuthResultCode.failure,
          'Verify the company email before creating the account.');
    }

    final backup = await _coordinator();
    final google = backup.drive.auth;
    try {
      final current = await google.verifiedIdentity();
      if (current.email.trim().toLowerCase() != normalizedEmail ||
          current.subject != verified.subject) {
        throw StateError('Verify the company email with Google again.');
      }
    } catch (_) {
      _verifiedIdentity = null;
      await google.forgetLocalConnection();
      _hasPendingConnection = false;
      rethrow;
    }

    final result = await _authService.registerVerifiedCompany(
      email: normalizedEmail,
      password: password,
      ownerName: ownerName,
      mobile: mobile,
      companyName: companyName,
      googleSubject: verified.subject,
    );
    if (result.isSuccess) {
      backup.recoveryLinked = true;
      _verifiedIdentity = null;
      _hasPendingConnection = false;
      try {
        await backup.markFirstSetup(verified.subject);
        final currentSettings =
            backup.settings ?? await backup.store.settings();
        final linkedSettings =
            currentSettings.copyWith(googleDriveEnabled: true);
        await backup.store.saveSettings(linkedSettings);
        backup.settings = linkedSettings;
      } catch (_) {
        return AuthResult(
          AuthResultCode.success,
          '${result.message} Enable Drive in Backup & Restore.',
        );
      }
      return AuthResult(
        AuthResultCode.success,
        '${result.message} Drive is linked. Recovery and the first backup start after verified sign-in.',
      );
    }
    return result;
  }

  void invalidateEmail() => _verifiedIdentity = null;

  Future<void> abandonVerification() async {
    if (!_hasPendingConnection) return;
    _verifiedIdentity = null;
    _hasPendingConnection = false;
    final backup = await _coordinator();
    await backup.drive.auth.forgetLocalConnection();
  }
}
