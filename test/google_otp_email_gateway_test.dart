import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/ui/auth/services/google_otp_email_gateway.dart';
import 'package:lotus_erp/ui/auth/services/otp_email_gateway.dart';

import 'google_drive_backup_test_support.dart';

class _RecoveryAuth extends GoogleDriveAuth {
  _RecoveryAuth(this.identity)
      : super(
          http: FakeBackupHttp(
              (uri, method, headers, body) async => backupJsonResponse({})),
          secrets: MemoryBackupSecrets(),
        );

  VerifiedGoogleIdentity identity;
  bool gmailAllowed = false;
  bool authorizationCancelled = false;
  bool forgotConnection = false;
  bool signInCancelled = false;
  int authorizationRequests = 0;
  Completer<void>? loadGate;

  @override
  Future<void> load() async {
    if (loadGate != null) await loadGate!.future;
  }

  @override
  bool get configured => true;
  @override
  bool get canSendRecoveryEmail => gmailAllowed;
  @override
  Future<void> signIn({bool requestGmailSend = false}) async {
    expect(requestGmailSend, isTrue);
    authorizationRequests++;
    if (authorizationCancelled) {
      throw StateError('Google sign-in was cancelled.');
    }
    gmailAllowed = true;
  }

  @override
  Future<VerifiedGoogleIdentity> verifiedIdentity() async => identity;
  @override
  Future<String> accessToken() async => 'access';
  @override
  Future<void> forgetLocalConnection() async {
    forgotConnection = true;
    gmailAllowed = false;
  }

  @override
  void cancelSignIn() => signInCancelled = true;
}

void main() {
  test('cancellation before account loading prevents a late Google window',
      () async {
    final auth = _RecoveryAuth(const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'google-owner'))
      ..loadGate = Completer<void>();
    final gateway = GoogleOtpEmailGateway(auth: auth);
    final pending = gateway.send(
        email: 'owner@example.com',
        googleSubject: 'google-owner',
        code: '123456');
    final rejected = expectLater(
        pending,
        throwsA(isA<OtpEmailException>().having(
            (error) => error.message, 'message', contains('cancelled'))));
    gateway.cancelPendingAuthorization();
    auth.loadGate!.complete();
    await rejected;
    expect(auth.authorizationRequests, 0);
  });

  test('cancelling recovery forwards to the Google authorization', () {
    final auth = _RecoveryAuth(const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'google-owner'));
    final gateway = GoogleOtpEmailGateway(auth: auth);
    gateway.cancelPendingAuthorization();
    expect(auth.signInCancelled, isTrue);
  });

  test('forgot password authorizes Gmail then sends to linked company email',
      () async {
    final auth = _RecoveryAuth(const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'google-owner'));
    var sends = 0;
    final http = FakeBackupHttp((uri, method, headers, body) async {
      expect(uri.host, 'gmail.googleapis.com');
      sends++;
      return backupJsonResponse({'id': 'sent'});
    });
    final gateway = GoogleOtpEmailGateway(auth: auth, http: http);
    await gateway.send(
        email: 'owner@example.com',
        googleSubject: 'google-owner',
        code: '123456');
    expect(auth.authorizationRequests, 1);
    expect(sends, 1);

    await gateway.send(
        email: 'owner@example.com',
        googleSubject: 'google-owner',
        code: '654321');
    expect(auth.authorizationRequests, 1);
    expect(sends, 2);
  });

  test('wrong Google account never receives the recovery code', () async {
    final auth = _RecoveryAuth(const VerifiedGoogleIdentity(
        email: 'other@example.com', subject: 'other-google'));
    var sends = 0;
    final http = FakeBackupHttp((uri, method, headers, body) async {
      sends++;
      return backupJsonResponse({'id': 'sent'});
    });
    final gateway = GoogleOtpEmailGateway(auth: auth, http: http);
    await expectLater(
        gateway.send(
            email: 'owner@example.com',
            googleSubject: 'google-owner',
            code: '123456'),
        throwsA(isA<OtpEmailException>()));
    expect(sends, 0);
    expect(auth.forgotConnection, isTrue);
  });

  test('cancelled Google authorization does not claim an OTP was sent',
      () async {
    final auth = _RecoveryAuth(const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'google-owner'))
      ..authorizationCancelled = true;
    var sends = 0;
    final http = FakeBackupHttp((uri, method, headers, body) async {
      sends++;
      return backupJsonResponse({'id': 'sent'});
    });
    final gateway = GoogleOtpEmailGateway(auth: auth, http: http);
    await expectLater(
        gateway.send(
            email: 'owner@example.com',
            googleSubject: 'google-owner',
            code: '123456'),
        throwsA(isA<OtpEmailException>()));
    expect(sends, 0);
  });

  test('OTP email uses the verified connected account and Gmail send',
      () async {
    final secrets = MemoryBackupSecrets();
    secrets.values['google-client'] =
        jsonEncode({'client_id': 'test.apps.googleusercontent.com'});
    secrets.values['google-tokens'] = jsonEncode({
      'client_id': 'test.apps.googleusercontent.com',
      'refresh_token': 'refresh',
      'access_token': 'access',
      'expiresAt':
          DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      'scope':
          '${GoogleDriveAuth.driveScope} ${GoogleDriveAuth.gmailSendScope} openid email',
    });
    var sends = 0;
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (uri.host == 'openidconnect.googleapis.com') {
        return backupJsonResponse({
          'email': 'owner@example.com',
          'sub': 'google-owner',
          'email_verified': true,
        });
      }
      expect(uri.host, 'gmail.googleapis.com');
      expect(uri.path, '/gmail/v1/users/me/messages/send');
      expect(method, 'POST');
      expect(headers['Authorization'], 'Bearer access');
      final raw = (jsonDecode(utf8.decode(body)) as Map)['raw'] as String;
      final message = utf8.decode(base64Url.decode(base64Url.normalize(raw)));
      expect(message, contains('To: owner@example.com'));
      expect(message, contains('123456'));
      sends++;
      return backupJsonResponse({'id': 'sent'});
    });
    final gateway = GoogleOtpEmailGateway(
        http: http, auth: GoogleDriveAuth(http: http, secrets: secrets));
    await gateway.send(
        email: 'owner@example.com',
        googleSubject: 'google-owner',
        code: '123456');
    expect(sends, 1);
    await expectLater(
      gateway.send(
          email: 'owner@example.com',
          googleSubject: 'different-account',
          code: '123456'),
      throwsA(isA<OtpEmailException>()),
    );
    expect(sends, 1);
  });

  test('Gmail API rejection gives an actionable error', () async {
    final secrets = MemoryBackupSecrets();
    secrets.values['google-client'] =
        jsonEncode({'client_id': 'test.apps.googleusercontent.com'});
    secrets.values['google-tokens'] = jsonEncode({
      'client_id': 'test.apps.googleusercontent.com',
      'refresh_token': 'refresh',
      'access_token': 'access',
      'expiresAt':
          DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      'scope':
          '${GoogleDriveAuth.driveScope} ${GoogleDriveAuth.gmailSendScope} openid email',
    });
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (uri.host == 'openidconnect.googleapis.com') {
        return backupJsonResponse({
          'email': 'owner@example.com',
          'sub': 'google-owner',
          'email_verified': true,
        });
      }
      return backupJsonResponse({
        'error': {
          'code': 403,
          'errors': [
            {'reason': 'accessNotConfigured'}
          ],
        }
      }, status: 403);
    });
    final gateway = GoogleOtpEmailGateway(
        http: http, auth: GoogleDriveAuth(http: http, secrets: secrets));
    await expectLater(
      gateway.send(
          email: 'owner@example.com',
          googleSubject: 'google-owner',
          code: '123456'),
      throwsA(isA<OtpEmailException>().having((error) => error.message,
          'message', contains('Gmail API is disabled'))),
    );
  });
}
