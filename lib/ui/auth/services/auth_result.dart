enum AuthResultCode {
  success,
  failure,
}

class AuthResult {
  const AuthResult(this.code, this.message,
      {this.recoveryCode, this.recoveryProgress = 0, this.cooldownSeconds = 0});

  final AuthResultCode code;
  final String message;
  final String? recoveryCode;
  final int recoveryProgress;
  final int cooldownSeconds;

  bool get isSuccess => code == AuthResultCode.success;
  bool get accountCreated => code == AuthResultCode.success;
}

enum SessionCheckStatus {
  authorized,
  rejected,
  unavailable,
}

class SessionCheck {
  const SessionCheck(this.status, this.message);

  final SessionCheckStatus status;
  final String message;

  bool get isAuthorized => status == SessionCheckStatus.authorized;
}
