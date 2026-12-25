import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'backup_cipher.dart';

abstract final class EmergencyRecoveryFile {
  static final _header = ascii.encode('LOTUS-RECOVERY-1');
  static final _cipher = AesGcm.with256bits();
  static Future<SecretKey> _derive(String password, List<int> salt) =>
      Argon2id(parallelism: 1, memory: 19456, iterations: 2, hashLength: 32)
          .deriveKeyFromPassword(password: password, nonce: salt);

  static Future<List<int>> seal(String key, String password) =>
      Isolate.run(() async {
        BackupCipher.validate(key);
        if (password.trim().length < 12) {
          throw const FormatException('Use at least 12 characters.');
        }
        final random = Random.secure();
        final salt = List.generate(16, (_) => random.nextInt(256));
        final box = await _cipher.encrypt(base64Url.decode(key),
            secretKey: await _derive(password, salt), aad: _header);
        return [..._header, ...salt, ...box.concatenation()];
      });

  static Future<String> open(File file, String password) =>
      Isolate.run(() async {
        final offset = _header.length;
        final size = offset + 16 + 12 + 32 + 16;
        final data = await file.openRead(0, size + 1).expand((b) => b).toList();
        if (data.length != size ||
            !listEquals(data.sublist(0, offset), _header)) {
          throw const FormatException(
              'Select a Lotus ERP emergency recovery file.');
        }
        final box = SecretBox.fromConcatenation(data.sublist(offset + 16),
            nonceLength: 12, macLength: 16);
        try {
          final bytes = await _cipher.decrypt(box,
              secretKey:
                  await _derive(password, data.sublist(offset, offset + 16)),
              aad: _header);
          return base64Url.encode(bytes);
        } on SecretBoxAuthenticationError {
          throw const FormatException(
              'Check the recovery file and its passphrase.');
        }
      });
}
