import 'package:flutter/foundation.dart';
import '../../../core/storage/company_workspace.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class LocalSessionStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);
  Future<void> clear();
}

final class SecureLocalSessionStore implements LocalSessionStore {
  const SecureLocalSessionStore();

  static const _storage = FlutterSecureStorage();
  static const _productionKey = 'lotus_erp.production.owner_session';
  static const _developmentKey = 'lotus_erp.development.owner_session';

  String get _key => CompanyWorkspace.active
      .scoped(kReleaseMode ? _productionKey : _developmentKey);

  @override
  Future<String?> readRefreshToken() async {
    final saved = await _storage.read(key: _key);
    if (saved == null) return null;
    const prefix = 'firebase-v1:';
    if (!saved.startsWith(prefix) || saved.length == prefix.length) {
      await clear();
      return null;
    }
    return saved.substring(prefix.length);
  }

  @override
  Future<void> writeRefreshToken(String token) =>
      _storage.write(key: _key, value: 'firebase-v1:$token');

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
