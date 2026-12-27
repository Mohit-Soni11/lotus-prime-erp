import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/storage/company_workspace.dart';

/// A password-sealed refresh credential, local to a verified Windows workspace.
/// A portable backup never contains this value. Legacy Hello grants are ignored.
class OfflineAccess {
  OfflineAccess({required this.read, required this.write});
  final Future<String?> Function() read;
  final Future<void> Function(String?) write;

  static OfflineAccess windows() {
    const storage = FlutterSecureStorage();
    final key = CompanyWorkspace.active.scoped(kReleaseMode
        ? 'lotus_erp.production.offline.v2'
        : 'lotus_erp.development.offline.v2');
    return OfflineAccess(
      read: () => storage.read(key: key),
      write: (value) => value == null
          ? storage.delete(key: key)
          : storage.write(key: key, value: value),
    );
  }

  Future<void> clear() => write(null);

  static String _identity(Map<String, Object?> owner) {
    final ids = [owner['uid'], owner['firebase_uid'], owner['email']];
    if (ids.any((id) => id is! String || id.isEmpty)) {
      throw const FormatException('Missing local owner.');
    }
    return jsonEncode(ids);
  }

  static Future<SecretKey> _derive(String password, List<int> salt) =>
      Argon2id(parallelism: 1, memory: 19456, iterations: 2, hashLength: 32)
          .deriveKeyFromPassword(password: password, nonce: salt);

  static Future<String> _seal(String id, String password, String token) =>
      Isolate.run(() async {
        final random = Random.secure();
        final salt = List.generate(16, (_) => random.nextInt(256));
        final box = await AesGcm.with256bits().encrypt(utf8.encode(token),
            secretKey: await _derive(password, salt), aad: utf8.encode(id));
        return jsonEncode({
          'owner': id,
          'data': base64Encode([...salt, ...box.concatenation()])
        });
      });

  Future<void> remember(
      Map<String, Object?> owner, String password, String token) async {
    if (password.isEmpty || token.isEmpty) throw const FormatException();
    await write(await _seal(_identity(owner), password, token));
  }

  Future<String?> _payload(Map<String, Object?> owner) async {
    final value = await read();
    if (value == null) return null;
    final record = jsonDecode(value) as Map;
    return record['owner'] == _identity(owner)
        ? record['data'] as String?
        : null;
  }

  Future<bool> valid(Map<String, Object?>? owner) async {
    try {
      return owner != null && await _payload(owner) != null;
    } catch (_) {
      return false;
    }
  }

  Future<String?> unlock(Map<String, Object?> owner, String password) async {
    try {
      final payload = await _payload(owner);
      if (payload == null || password.isEmpty) return null;
      return await _open(_identity(owner), password, payload);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _open(String id, String password, String payload) =>
      Isolate.run(() async {
        final data = base64Decode(payload);
        final box = SecretBox.fromConcatenation(data.sublist(16),
            nonceLength: 12, macLength: 16);
        final token = await AesGcm.with256bits().decrypt(box,
            secretKey: await _derive(password, data.sublist(0, 16)),
            aad: utf8.encode(id));
        return token.isEmpty ? null : utf8.decode(token);
      });
}
