import 'dart:convert';
import 'dart:io';
import '../../../authentication/domain/cloud_auth_gateway.dart';
import '../../../authentication/data/local_session_store.dart';
import '../data/google_drive_auth.dart';

/// A one-use continuation for the exact restore the owner just confirmed.
/// Stored only in the workspace's OS vault, separate from all backups.
class RestoreSignIn {
  const RestoreSignIn(this.vault, this.sessions);
  final BackupSecretStore vault;
  final LocalSessionStore sessions;
  static const _key = 'restore-continuation-v1';

  Future<void> prepare(File pending, CloudSession session) async {
    final request = jsonDecode(await pending.readAsString()) as Map;
    if (request['id'] is! String ||
        request['sha256'] is! String ||
        session.refreshToken.isEmpty) {
      return;
    }
    await vault.write(
        _key,
        jsonEncode({
          'id': request['id'],
          'hash': request['sha256'],
          'until': DateTime.now()
              .add(const Duration(minutes: 3))
              .millisecondsSinceEpoch,
          'refresh': session.refreshToken,
        }));
  }

  Future<String?> take(File pending, {required bool restarting}) async {
    final saved = await vault.read(_key);
    if (saved == null) return null;
    await vault.delete(_key);
    if (!restarting || !await pending.exists()) return null;
    final request = jsonDecode(await pending.readAsString()) as Map;
    final data = jsonDecode(saved) as Map;
    if (data['id'] != request['id'] ||
        data['hash'] != request['sha256'] ||
        (data['until'] as int) <= DateTime.now().millisecondsSinceEpoch) {
      return null;
    }
    return data['refresh'] as String;
  }

  Future<void> finish(String? token, {required bool applied}) async {
    // AuthService refreshes and checks Firebase UID and workspace before opening.
    if (applied && token != null) await sessions.writeRefreshToken(token);
  }
}
