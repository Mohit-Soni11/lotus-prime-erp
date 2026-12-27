import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../../settings/backup_restore/data/backup_cipher.dart';

class SyncFailure implements Exception {
  const SyncFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class SyncOffline extends SyncFailure {
  const SyncOffline()
      : super(
            'Cannot reach company sync. Local records are kept. Retry online.');
}

class SyncHead {
  const SyncHead(
      this.revision, this.writer, this.copy, this.sha256, this.bytes, this.key,
      {this.parents = const [],
      this.until = 0,
      this.savedAt = 0,
      this.frozen = false});
  static const released = 'released';
  static const maxBytes = 256 * 1024 * 1024;
  static const maxParents = 64;
  static const grant = Duration(minutes: 15);
  static const safety = Duration(seconds: 60);
  final int revision, bytes, until, savedAt;
  final bool frozen;
  final String writer, copy, sha256, key;
  final List<SyncHead> parents;
  List<SyncHead> get chain => [...parents, this];
  int get totalBytes => chain.fold(0, (n, part) => n + part.bytes);
  Map<String, Object> toJson() => {
        'revision': revision,
        'writer': writer,
        'copy': copy,
        'sha256': sha256,
        'bytes': bytes,
        'key': key,
        'until': until,
        'savedAt': savedAt,
        'frozen': frozen,
        if (parents.isNotEmpty)
          'parents': {
            for (final p in parents)
              p.copy: {
                'revision': p.revision,
                'sha256': p.sha256,
                'key': p.key,
                'bytes': p.bytes
              }
          }
      };
  factory SyncHead.decode(Map value) {
    final history = (value['parents'] as Map?) ?? const {};
    if (history.length > maxParents) {
      throw const SyncFailure('Too many sync versions.');
    }
    final chain = <SyncHead>[];
    for (final entry in history.entries) {
      final data = entry.value as Map;
      if (data.containsKey('parents')) {
        throw const SyncFailure('Invalid sync history.');
      }
      chain.add(
          SyncHead.decode({...data, 'writer': released, 'copy': entry.key}));
    }
    chain.sort((a, b) => a.revision.compareTo(b.revision));
    final result = SyncHead(
        value['revision'] as int,
        value['writer'] as String,
        value['copy'] as String,
        value['sha256'] as String,
        value['bytes'] as int,
        value['key'] as String,
        parents: chain,
        until: value['until'] as int? ?? 0,
        savedAt: value['savedAt'] as int? ?? 0,
        frozen: value['frozen'] == true);
    final uuid = RegExp(r'^[a-f0-9-]{36}$');
    var last = 0;
    for (final part in result.chain) {
      if (part.revision <= last) {
        throw const SyncFailure('Invalid sync sequence.');
      }
      last = part.revision;
    }
    if (!uuid.hasMatch(result.copy) ||
        history.containsKey(result.copy) ||
        (result.writer != released && !uuid.hasMatch(result.writer)) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(result.sha256) ||
        result.bytes < 1 ||
        result.totalBytes > maxBytes ||
        result.revision < 1) {
      throw const SyncFailure(
          'Invalid sync metadata. No local records were replaced.');
    }
    BackupCipher.validate(result.key);
    return result;
  }

  SyncHead claim(String device, {int? deadline}) =>
      SyncHead(revision + 1, device, copy, sha256, bytes, key,
          parents: parents,
          savedAt: savedAt,
          until: deadline ?? DateTime.now().add(grant).millisecondsSinceEpoch);
  SyncHead freeze() => SyncHead(revision + 1, writer, copy, sha256, bytes, key,
      parents: parents, savedAt: savedAt, until: until, frozen: true);
  SyncHead published(int time, int deadline) =>
      SyncHead(revision, writer, copy, sha256, bytes, key,
          parents: parents,
          savedAt: time,
          until: writer == released ? 0 : deadline);
}

class RecoveryRequired extends SyncFailure {
  const RecoveryRequired(this.head, this.tag)
      : super('Billing is assigned to another PC.');
  final String tag;
  final SyncHead head;
}

class DriveRestoreRequired extends RecoveryRequired {
  const DriveRestoreRequired(super.head, super.tag);
}

class BillingRevoked extends SyncFailure {
  const BillingRevoked()
      : super(
            'Billing access on this PC has ended. Local records have been preserved. Sign in online to review.');
}

typedef RemoteVersion = ({SyncHead? head, String tag});

/// Firebase REST client. Never surface URLs or error bodies containing credentials.
class RealtimeStore {
  RealtimeStore(this.uid, this._token) : _base = _endpoint(uid, kReleaseMode);
  static Uri _endpoint(String uid, bool release) => Uri.https(
      _host, '/companySyncV1/${release ? 'production' : 'development'}/$uid/');

  /// Only the standalone smoke test uses an ephemeral verified Firebase user.
  RealtimeStore.productionTest(this.uid, this._token)
      : _base = _endpoint(uid, true) {
    if (!kDebugMode || !RegExp(r'^lotusqa_[a-f0-9]{32}$').hasMatch(uid)) {
      throw ArgumentError('Expected a disposable QA account.');
    }
  }

  @visibleForTesting
  RealtimeStore.loopback(this.uid, this._token, int port,
      {bool production = false})
      : _base = _endpoint(uid, production)
            .replace(scheme: 'http', host: '127.0.0.1', port: port);
  static const _host =
      'lotus-erp-production-6d7c6-default-rtdb.asia-southeast1.firebasedatabase.app';
  final Uri _base;
  final String uid, _token;
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);
  void close() => _http.close(force: true);

  Future<({String? tag, Object? value})> _request(String method, String path,
      {Object? value, String? expected, bool projectRecovery = false}) async {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uid) || _token.isEmpty) {
      throw const SyncFailure('Verify the company account online.');
    }
    try {
      final base = projectRecovery && method == 'GET'
          ? _base.replace(path: _endpoint(uid, false).path)
          : _base;
      final url = base.resolve('$path.json').replace(queryParameters: {
        if (_base.host == '127.0.0.1') 'ns': 'demo-lotus-sync',
        'auth': _token,
        if (method != 'GET' && expected == null) 'print': 'silent'
      });
      final request =
          await _http.openUrl(method, url).timeout(const Duration(seconds: 15));
      request.followRedirects = false;
      if (method == 'GET' && path == 'head') {
        request.headers.set('X-Firebase-ETag', 'true');
      }
      if (expected != null) request.headers.set('if-match', expected);
      if (value != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(value)));
      }
      final response =
          await request.close().timeout(const Duration(seconds: 45));
      final code = response.statusCode;
      if (code == 412) {
        throw const SyncFailure(
            'Another device changed billing access. Sign in again to check the latest version.');
      }
      if (code == 401 || code == 403) {
        throw const SyncFailure(
            'Cloud access denied. Sign in online with the verified company account.');
      }
      if (code != 200 && code != 204) {
        throw const SyncFailure(
            'Cloud sync unavailable. Check connectivity and available cloud storage.');
      }
      final result = BytesBuilder(copy: false);
      await for (final bytes in response.timeout(const Duration(seconds: 30))) {
        if (result.length + bytes.length > 1500000) {
          throw const SyncFailure('Sync response too large.');
        }
        result.add(bytes);
      }
      return (
        tag: response.headers.value('etag'),
        value:
            result.isEmpty ? null : jsonDecode(utf8.decode(result.takeBytes()))
      );
    } on SyncFailure {
      rethrow;
    } on SocketException {
      throw const SyncOffline();
    } on TimeoutException {
      throw const SyncOffline();
    } catch (_) {
      throw const SyncFailure(
          'Cannot reach company sync. Local records are kept. Retry online.');
    }
  }

  Future<RemoteVersion> current() async {
    final response = await _request('GET', 'head');
    if (response.tag == null || response.tag!.isEmpty) {
      throw const SyncFailure('Cloud version missing. Retry later.');
    }
    return (
      head: response.value == null
          ? null
          : SyncHead.decode(response.value as Map),
      tag: response.tag!
    );
  }

  Future<void> commit(String tag, SyncHead head) async {
    await _request('PUT', 'head',
        value: {
          ...head.toJson(),
          'issuedAt': DateTime.now().millisecondsSinceEpoch
        },
        expected: tag);
  }

  static const chunkSize = 1024 * 1024;
  Future<void> upload(String copy, File source) async {
    final handle = await source.open();
    try {
      for (int i = 0;; i++) {
        final bytes = await handle.read(chunkSize);
        if (bytes.isEmpty) break;
        await _request('PUT', 'copies/$copy/c$i', value: base64Encode(bytes));
      }
    } finally {
      await handle.close();
    }
  }

  Future<void> download(SyncHead head, File target) async {
    final out = await target.open(mode: FileMode.write);
    try {
      for (int offset = 0; offset < head.bytes; offset += chunkSize) {
        final response = await _request(
            'GET', 'copies/${head.copy}/c${offset ~/ chunkSize}');
        final bytes = base64Decode(response.value as String);
        if (bytes.length != (head.bytes - offset).clamp(0, chunkSize)) {
          throw const SyncFailure('Incomplete sync copy. Retry the download.');
        }
        await out.writeFrom(bytes);
      }
      await out.flush();
    } finally {
      await out.close();
    }
  }

  Future<void> discard(String id) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) return;
    await _request('DELETE', 'copies/$id');
  }
}

/// A recovery object is an immutable owner-only chunk, never a billing head.
/// Keep the wrapping key in memory and out of the temporary files directory.
extension RecoveryObjectStore on RealtimeStore {
  Future<String?> recoverySecret(String id,
      {String? create, bool projectImport = false}) async {
    if (projectImport && create != null) {
      throw const SyncFailure('Project recovery is read-only.');
    }
    if (!RegExp(
            r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$')
        .hasMatch(id)) {
      throw const SyncFailure('Invalid recovery reference.');
    }
    final path = 'copies/$id/c0';
    if (create != null) {
      BackupCipher.validate(create);
      await _request('PUT', path, value: create);
    }
    final result =
        (await _request('GET', path, projectRecovery: projectImport)).value;
    if (result == null && create == null) return null;
    if (result is! String || (create != null && result != create)) {
      throw const SyncFailure('The recovery link could not be verified.');
    }
    BackupCipher.validate(result);
    return result;
  }
}
