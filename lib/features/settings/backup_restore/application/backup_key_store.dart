import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/backup_cipher.dart';

/// Only the OS vault and the owner's offline copy hold the recovery key.
class BackupKeyStore {
  static const _storage = FlutterSecureStorage();
  static const _name = kReleaseMode
      ? 'lotus_erp.production.archive.v1'
      : 'lotus_erp.development.archive.v1';
  Future<String>? _opening;

  Future<String> load() =>
      _opening ??= _loadOrCreate().whenComplete(() => _opening = null);

  Future<String> _loadOrCreate() async {
    final saved = await _storage.read(key: _name);
    if (saved != null) {
      BackupCipher.validate(saved);
      return saved;
    }
    final key = BackupCipher.generate();
    await _storage.write(key: _name, value: key);
    if (await _storage.read(key: _name) != key) {
      throw StateError('Could not verify the backup key in secure storage.');
    }
    return key;
  }
}
