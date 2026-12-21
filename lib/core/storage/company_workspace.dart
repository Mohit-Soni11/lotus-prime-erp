import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;

/// One immutable company per app process. The original shop keeps its paths.
class CompanyWorkspace {
  const CompanyWorkspace.primary()
      : original = null,
        selected = null;
  const CompanyWorkspace._(this.original, this.selected);
  final String? original, selected;
  static CompanyWorkspace _active = const CompanyWorkspace.primary();
  static CompanyWorkspace get active => _active;
  static const _storage = FlutterSecureStorage();
  static const _name = kReleaseMode
      ? 'lotus_erp.production.workspace.v1'
      : 'lotus_erp.development.workspace.v1';
  bool get secondary => selected != null;
  String scoped(String key) => secondary ? '$key.$selected' : key;
  String get preferencePrefix => secondary
      ? 'lotus_company_${kReleaseMode ? 'production' : 'development'}_$selected.'
      : kReleaseMode
          ? 'lotus_erp.production.'
          : 'flutter.';
  String path(String root) =>
      secondary ? p.join(root, 'CompanyWorkspaces', selected!) : root;
  static String _id(String uid) => sha256.convert(utf8.encode(uid)).toString();
  bool matches(String uid) => !secondary || _id(uid) == selected;

  static Future<void> initialize() async {
    if (!Platform.isWindows) return;
    final encoded = await _storage.read(key: _name);
    if (encoded != null) _active = CompanyWorkspace.decode(encoded);
  }

  factory CompanyWorkspace.decode(String value) {
    final data = jsonDecode(value) as Map;
    final original = data['original'];
    final selected = data['selected'];
    final id = RegExp(r'^[a-f0-9]{64}$');
    if (original is! String ||
        !id.hasMatch(original) ||
        selected is! String ||
        !id.hasMatch(selected) ||
        original == selected) {
      throw const FormatException('Invalid company workspace selection.');
    }
    return CompanyWorkspace._(original, selected);
  }

  CompanyWorkspace destination(
      {required String? localOwner, required String verifiedOwner}) {
    if (verifiedOwner.isEmpty || (localOwner != null && !matches(localOwner))) {
      throw StateError('Unexpected local company identity.');
    }
    final current = original ?? (localOwner == null ? null : _id(localOwner));
    final target = _id(verifiedOwner);
    if (current == null || target == current) {
      return const CompanyWorkspace.primary();
    }
    return CompanyWorkspace._(current, target);
  }

  String encode() => jsonEncode({'original': original, 'selected': selected});
  Future<void> selectForRestart() async {
    if (secondary) {
      await _storage.write(key: _name, value: encode());
    } else {
      await _storage.delete(key: _name);
    }
    if (await _storage.read(key: _name) != (secondary ? encode() : null)) {
      throw StateError('Company selection could not be saved.');
    }
  }

  Future<Directory> directory(Directory base) async {
    if (!secondary) return base;
    final branch = Directory(path(base.path));
    for (final dir in [branch.parent, branch]) {
      if (await FileSystemEntity.type(dir.path, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const FormatException('Company folders cannot be links.');
      }
      await dir.create(recursive: true);
    }
    return branch;
  }
}
