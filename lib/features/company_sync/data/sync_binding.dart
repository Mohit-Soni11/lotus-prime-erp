import 'dart:convert';
import '../../../core/storage/company_workspace.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'realtime_store.dart';

enum BillingAccess { active, receiving, releasing, released, revoked }

/// Local authority is deliberately excluded from company backups.
class SyncBinding {
  const SyncBinding(this.uid, this.device, this.access, this.revision,
      {this.operation, this.fingerprint, this.until = 0, this.grantedAt = 0});
  final int until, grantedAt;
  bool allowedAt(int time) =>
      access == BillingAccess.active &&
      revision > 0 &&
      time >= grantedAt &&
      time < until;
  final String uid, device;
  final BillingAccess access;
  final int revision;
  final String? operation, fingerprint;
  factory SyncBinding.first(String uid) =>
      SyncBinding(uid, const Uuid().v4(), BillingAccess.active, 0);
  SyncBinding change(BillingAccess next, int version,
          {String? operation,
          String? fingerprint,
          int? until,
          int? grantedAt}) =>
      SyncBinding(uid, device, next, version,
          until: until ?? this.until,
          grantedAt: grantedAt ?? this.grantedAt,
          operation: operation,
          fingerprint: fingerprint);
  String encode() => jsonEncode({
        'uid': uid,
        'device': device,
        'access': access.name,
        'revision': revision,
        'until': until,
        'grantedAt': grantedAt,
        'operation': operation,
        'fingerprint': fingerprint
      });
  factory SyncBinding.decode(String text) {
    final data = jsonDecode(text) as Map;
    return SyncBinding(
        data['uid'] as String,
        data['device'] as String,
        BillingAccess.values.byName(data['access'] as String),
        data['revision'] as int,
        until: data['until'] as int? ?? 0,
        grantedAt: data['grantedAt'] as int? ?? 0,
        operation: data['operation'] as String?,
        fingerprint: data['fingerprint'] as String?);
  }
}

abstract interface class BindingStore {
  Future<SyncBinding?> read();
  Future<void> save(SyncBinding binding);
}

class WindowsBindingStore implements BindingStore {
  const WindowsBindingStore();
  static const _vault = FlutterSecureStorage();
  static String get _key => CompanyWorkspace.active.scoped(kReleaseMode
      ? 'lotus_erp.production.companySync.v1'
      : 'lotus_erp.development.companySync.v1');
  @override
  Future<SyncBinding?> read() async {
    final text = await _vault.read(key: _key);
    return text == null ? null : SyncBinding.decode(text);
  }

  /// The committed restore journal retries this step after an interruption.
  /// Never carry the previous installation's right to bill into a new company.
  Future<void> retireAfterFreshRestore(String restoreId) async {
    final active = _key;
    final previous = await _vault.read(key: active);
    if (previous == null) return;
    final archive = '$active.retired.$restoreId';
    final existing = await _vault.read(key: archive);
    if (existing == null) {
      await _vault.write(key: archive, value: previous);
    }
    if (await _vault.read(key: archive) != previous ||
        await _vault.read(key: active) != previous) {
      throw const SyncFailure('Could not preserve the previous billing link.');
    }
    await _vault.delete(key: active);
    if (await _vault.read(key: active) != null) {
      throw const SyncFailure('Could not retire the previous billing link.');
    }
  }

  @override
  Future<void> save(SyncBinding binding) async {
    final value = binding.encode();
    await _vault.write(key: _key, value: value);
    if (await _vault.read(key: _key) != value) {
      throw const SyncFailure('Could not confirm billing access on this PC.');
    }
  }
}
