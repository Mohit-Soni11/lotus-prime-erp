import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class BackupKeyRequired implements Exception {
  const BackupKeyRequired();
  @override
  String toString() =>
      'Enter the original backup recovery key. A damaged backup may also fail authentication.';
}

/// Each archive has a fresh HKDF salt. A distinct counter nonce authenticates
/// each block together with the format, salt and total plaintext length.
abstract final class BackupCipher {
  static const _magic = 'LOTUSENC1';
  static const _block = 1024 * 1024;
  static const _tag = 16;
  static final _cipher = AesGcm.with256bits();

  static List<int> _random(int count) {
    final rng = Random.secure();
    return List.generate(count, (_) => rng.nextInt(256));
  }

  static String generate() => base64Url.encode(_random(32));

  static List<int> _decode(String? key) {
    if (key != null && key.trim().length == 44) {
      try {
        final bytes = base64Url.decode(key.trim());
        if (bytes.length == 32 && base64Url.encode(bytes) == key.trim()) {
          return bytes;
        }
      } on FormatException {
        throw const BackupKeyRequired();
      }
    }
    throw const BackupKeyRequired();
  }

  static void validate(String key) => _decode(key);

  static Future<bool> protected(File input) async {
    final bytes =
        await input.openRead(0, _magic.length).expand((e) => e).toList();
    return String.fromCharCodes(bytes) == _magic;
  }

  static Future<void> encrypt(File source, File dest, String key) =>
      _transform(source, dest, key, false);

  static Future<void> decrypt(File source, File dest, String? key) =>
      _transform(source, dest, key, true);

  static Future<void> _transform(
      File source, File dest, String? key, bool decrypting) async {
    final root = SecretKey(_decode(key));
    final input = await source.open();
    var created = false;
    var ok = false;
    try {
      final size = await input.length();
      final prefix = ascii.encode(_magic);
      final headerSize = prefix.length + 32 + 8;
      final header = decrypting
          ? await input.read(headerSize)
          : Uint8List.fromList([
              ...prefix,
              ..._random(32),
              ...(ByteData(8)..setUint64(0, size)).buffer.asUint8List()
            ]);
      if (header.length != headerSize ||
          String.fromCharCodes(header.take(prefix.length)) != _magic) {
        throw const FormatException('Invalid encrypted backup header.');
      }
      final length = ByteData.sublistView(header).getUint64(headerSize - 8);
      if (length <= 0 ||
          length > 50 * 1024 * 1024 * 1024 ||
          (decrypting &&
              size !=
                  headerSize +
                      length +
                      _tag * ((length + _block - 1) ~/ _block))) {
        throw const FormatException('Invalid or incomplete backup size.');
      }
      final fileKey = await Hkdf(hmac: Hmac.sha256(), outputLength: 32)
          .deriveKey(
              secretKey: root,
              nonce: header.sublist(prefix.length, headerSize - 8),
              info: prefix);
      await dest.create(exclusive: true);
      created = true;
      final output = await dest.open(mode: FileMode.write);
      try {
        if (!decrypting) await output.writeFrom(header);
        for (var offset = 0; offset < length; offset += _block) {
          final nonce = (ByteData(12)..setUint64(4, offset ~/ _block))
              .buffer
              .asUint8List();
          final count = min(_block, length - offset);
          final bytes = await input.read(count);
          if (bytes.length != count) {
            throw const FormatException('Incomplete backup.');
          }
          if (decrypting) {
            final tag = await input.read(_tag);
            if (tag.length != _tag) {
              throw const FormatException('Incomplete backup tag.');
            }
            final plain = await _cipher.decrypt(
                SecretBox(bytes, nonce: nonce, mac: Mac(tag)),
                secretKey: fileKey,
                aad: header);
            await output.writeFrom(plain);
          } else {
            final box = await _cipher.encrypt(bytes,
                secretKey: fileKey, nonce: nonce, aad: header);
            await output.writeFrom(box.cipherText);
            await output.writeFrom(box.mac.bytes);
          }
        }
        await output.flush();
      } on SecretBoxAuthenticationError {
        throw const BackupKeyRequired();
      } finally {
        await output.close();
      }
      ok = true;
    } finally {
      await input.close();
      if (!ok && created && await dest.exists()) await dest.delete();
    }
  }
}
