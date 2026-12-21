import 'dart:convert';
import '../../../core/storage/company_workspace.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Device approval is separate from both the cloud session and portable backups.
class OfflineAccess {
  OfflineAccess(
      {required this.read, required this.write, required this.confirm});
  final Future<String?> Function() read;
  final Future<void> Function(String?) write;
  final Future<bool> Function() confirm;
  static const lifetime = Duration(hours: 24);

  static OfflineAccess windows() {
    const storage = FlutterSecureStorage();
    final key = CompanyWorkspace.active.scoped(kReleaseMode
        ? 'lotus_erp.production.hello.v1'
        : 'lotus_erp.development.hello.v1');
    return OfflineAccess(
      read: () => storage.read(key: key),
      write: (value) => value == null
          ? storage.delete(key: key)
          : storage.write(key: key, value: value),
      confirm: () => LocalAuthentication().authenticate(
          localizedReason:
              'Verify your Windows account to use Lotus ERP offline.'),
    );
  }

  Future<void> clear() => write(null);

  Future<bool> valid(Map<String, Object?>? owner, DateTime now) async {
    if (owner == null ||
        owner['uid'] == null ||
        owner['firebase_uid'] == null) {
      return false;
    }
    try {
      final encoded = await read();
      if (encoded == null) return false;
      final map = jsonDecode(encoded) as Map;
      final issued = DateTime.parse(map['issued'] as String);
      return map['uid'] == owner['uid'] &&
          map['firebase'] == owner['firebase_uid'] &&
          !now.isBefore(issued) &&
          now.isBefore(issued.add(lifetime));
    } catch (_) {
      return false;
    }
  }

  Future<String?> syncCredential(
      Map<String, Object?> owner, DateTime now) async {
    if (!await valid(owner, now)) return null;
    final value = jsonDecode((await read())!) as Map;
    return value['syncCredential'] as String?;
  }

  Future<void> enable(Map<String, Object?> owner, DateTime now,
      {String? syncCredential}) async {
    if (owner['uid'] == null ||
        owner['firebase_uid'] == null ||
        !await confirm()) {
      throw StateError('Windows verification was not completed.');
    }
    await write(jsonEncode({
      'uid': owner['uid'],
      'firebase': owner['firebase_uid'],
      if (syncCredential != null) 'syncCredential': syncCredential,
      'issued': now.toUtc().toIso8601String()
    }));
  }
}
