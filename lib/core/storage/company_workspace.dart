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

  /// Separate local storage for registration tests. Cloud services stay live.
  static const testCompany =
      kDebugMode && bool.fromEnvironment('LOTUS_TEST_COMPANY');
  static const _name = kReleaseMode
      ? 'lotus_erp.production.workspace.v1'
      : testCompany
          ? 'lotus_erp.test_company.workspace.v1'
          : 'lotus_erp.development.workspace.v1';
  bool get secondary => selected != null;
  String scoped(String key) {
    final base = testCompany ? 'test_company.$key' : key;
    return secondary ? '$base.$selected' : base;
  }

  String get preferencePrefix {
    if (testCompany) {
      return secondary
          ? 'lotus_test_company_$selected.'
          : 'lotus_test_company.';
    }
    if (secondary) {
      return 'lotus_company_${kReleaseMode ? 'production' : 'development'}_$selected.';
    }
    return kReleaseMode ? 'lotus_erp.production.' : 'flutter.';
  }

  Iterable<String> get _folders sync* {
    if (testCompany) yield 'Lotus ERP Test Company';
    if (secondary) {
      yield 'CompanyWorkspaces';
      yield selected!;
    }
  }

  String path(String root) => p.joinAll([root, ..._folders]);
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
    var dir = base;
    for (final folder in _folders) {
      dir = Directory(p.join(dir.path, folder));
      if (await FileSystemEntity.type(dir.path, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const FormatException('Company folders cannot be links.');
      }
      await dir.create(recursive: true);
    }
    return dir;
  }
}
