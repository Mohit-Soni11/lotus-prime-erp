import 'package:lotus_erp/ui/auth/services/cloud_auth_gateway.dart';
import 'package:lotus_erp/ui/auth/services/local_session_store.dart';

class TestSessions implements LocalSessionStore {
  String? token;
  @override
  Future<String?> readRefreshToken() async => token;
  @override
  Future<void> writeRefreshToken(String token) async => this.token = token;
  @override
  Future<void> clear() async => token = null;
}

class TestFirebase implements CloudAuthGateway {
  String uid = 'firebase-owner';
  String email = 'owner@example.com';
  String? credential;
  String refreshToken = 'refresh-1';
  String? delivered;
  bool online = true;
  int checks = 0;
  @override
  bool get isConfigured => true;
  void requireOnline() {
    if (!online) {
      throw const CloudAuthException('Internet required',
          networkUnavailable: true);
    }
  }

  CloudSession get session =>
      CloudSession(uid, email, 'id-token', refreshToken);

  @override
  Future<Enrollment> register(String email, String password) async {
    requireOnline();
    if (credential != null) {
      throw const CloudAuthException('Email already registered');
    }
    this.email = email;
    credential = password;
    return (uid: uid, mailSent: true);
  }

  @override
  Future<CloudSession> signIn(String email, String password) async {
    checks++;
    requireOnline();
    if (credential != password || this.email != email) {
      throw const CloudAuthException('Bad credentials', rejected: true);
    }
    return session;
  }

  @override
  Future<CloudSession> refresh(String token) async {
    requireOnline();
    if (token != refreshToken) {
      throw const CloudAuthException('Revoked', rejected: true);
    }
    return session;
  }

  @override
  Future<void> sendResetLink(String email) async {
    requireOnline();
    delivered = email;
  }

  @override
  Future<void> changePassword(String idToken, String newPassword) async {
    requireOnline();
    if (idToken != 'id-token') throw StateError('Missing fresh sign-in');
    credential = newPassword;
    refreshToken = 'changed';
  }
}
