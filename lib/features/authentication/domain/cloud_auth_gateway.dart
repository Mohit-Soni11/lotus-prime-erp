class CloudSession {
  const CloudSession(this.uid, this.email, this.idToken, this.refreshToken);
  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;
}

typedef Enrollment = ({String uid, bool mailSent});

abstract interface class CloudAuthGateway {
  bool get isConfigured;
  Future<Enrollment> register(String email, String password);
  Future<CloudSession> signIn(String email, String password);
  Future<CloudSession> refresh(String refreshToken);
  Future<void> sendResetLink(String email);
  Future<void> changePassword(String idToken, String newPassword);
}

class CloudAuthException implements Exception {
  const CloudAuthException(this.message,
      {this.rejected = false, this.networkUnavailable = false});
  final String message;
  final bool rejected;
  final bool networkUnavailable;
  @override
  String toString() => message;
}
