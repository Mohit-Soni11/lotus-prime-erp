import 'package:flutter/foundation.dart';
import '../../../../core/storage/company_workspace.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/backup_cipher.dart';

/// The device key stays in the OS vault. Opt-in online recovery stores
/// a sealed copy separately from its wrapping key.
class BackupKeyStore {
  static const _storage = FlutterSecureStorage();
  static String get _name => CompanyWorkspace.active.scoped(kReleaseMode
      ? 'lotus_erp.production.archive.v1'
      : 'lotus_erp.development.archive.v1');
  Future<String>? _opening;

  /// Read only for an explicit migration on the original Windows profile.
  /// Never create a replacement if this key is absent.
  Future<String?> existingProjectKey() async {
    if (!kReleaseMode) return null;
    final saved = await _storage.read(
        key:
            CompanyWorkspace.active.scoped('lotus_erp.development.archive.v1'));
    if (saved != null) BackupCipher.validate(saved);
    return saved;
  }

  Future<String?> existing() async {
    final key = await _storage.read(key: _name);
    if (key != null) BackupCipher.validate(key);
    return key;
  }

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
