enum AuthResultCode {
  success,
  failure,
  recoveryRequired,
  syncRestart,
  deviceRecovery,
  switchWorkspace,
}

class AuthResult {
  const AuthResult(this.code, this.message, {this.verifiedOwnerId});

  final String? verifiedOwnerId;

  final AuthResultCode code;
  final String message;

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
