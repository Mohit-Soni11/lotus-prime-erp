import 'auth_result.dart';

abstract interface class PasswordRecoveryActions {
  Future<AuthResult> sendPasswordResetEmail(String email);
}
