import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../domain/backup_record.dart';
import 'backup_archive_service.dart';
import 'backup_file_safety.dart';
import 'backup_http_transport.dart';
import 'google_drive_auth.dart';

class GoogleDriveBackupService {
  GoogleDriveBackupService({required this.auth, required this.http});
  final GoogleDriveAuth auth;
  final BackupHttpTransport http;
  static const _fields =
      'id,name,size,createdTime,md5Checksum,sha256Checksum,appProperties';

  Future<({int used, int? limit})> quota() async {
    final response = await _send(Uri.https('www.googleapis.com',
        '/drive/v3/about', {'fields': 'storageQuota(usage,limit)'}));
    await _require(response, {200});
    final data = (await response.json())['storageQuota'] as Map;
    return (
      used: int.parse(data['usage'].toString()),
      limit: int.tryParse(data['limit'].toString())
    );
  }

  static String _product(String? scope) {
    if (scope == null) return 'lotus-erp';
    if (!RegExp(r'^lotus-(live|recovery|owner)-(prod|dev)-[a-f0-9]{32}$')
        .hasMatch(scope)) {
      throw const FormatException('Invalid company sync scope.');
    }
    return scope;
  }

  Future<List<BackupRecord>> list({String? liveScope}) async {
    final product = _product(liveScope);
    final records = <BackupRecord>[];
    String? page;
    do {
      final response =
          await _send(Uri.https('www.googleapis.com', '/drive/v3/files', {
        'spaces': 'appDataFolder',
        'q':
            "trashed = false and appProperties has { key='lotusProduct' and value='$product' }",
        'fields': 'nextPageToken,incompleteSearch,files($_fields)',
        'pageSize': '100',
        'orderBy': 'createdTime desc',
        if (page != null) 'pageToken': page,
      }));
      await _require(response, {200});
      final data = await response.json();
      if (data['incompleteSearch'] == true) {
        throw StateError('Google Drive returned an incomplete backup list.');
      }
      for (final value in data['files'] as List? ?? const []) {
        final file = Map<String, dynamic>.from(value as Map);
        final properties =
            Map<String, dynamic>.from(file['appProperties'] as Map? ?? {});
        if ((liveScope != null || properties.containsKey('lotusProduct')) &&
            properties['lotusProduct'] != product) {
          continue;
        }
        if (properties['lotusBackupId'] is! String ||
            properties['sha256'] is! String) {
          continue;
        }
        if (file['sha256Checksum'] != null &&
            file['sha256Checksum'] != properties['sha256']) {
          continue;
        }
        records.add(BackupRecord(
            rotationGroup: properties['rotationGroup'] as String?,
            automatic: properties['automatic'] == 'true' ||
                (properties['automatic'] == null &&
                    properties['rotationGroup'] != null),
            confirmedAt:
                file['sha256Checksum'] == null ? null : DateTime.now().toUtc(),
            id: properties['lotusBackupId'] as String,
            name: file['name'] as String,
            createdAt:
                DateTime.tryParse(properties['capturedAt'] as String? ?? '') ??
                    DateTime.parse(file['createdTime'] as String),
            size: int.parse(file['size'] as String? ?? '0'),
            sha256: properties['sha256'] as String,
            missingMediaCount: int.tryParse(
                    properties['missingMediaCount'] as String? ?? '') ??
                0,
            driveId: file['id'] as String));
      }
      page = data['nextPageToken'] as String?;
    } while (page != null);
    return records..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<BackupRecord?> confirm(
      BackupRecord record, List<BackupRecord> inventory) async {
    for (final entry in inventory) {
      if (entry.id != record.id ||
          entry.sha256 != record.sha256 ||
          entry.size != record.size ||
          entry.driveId == null) {
        continue;
      }
      if (entry.confirmedAt == null) {
        final response = await _send(Uri.https('www.googleapis.com',
            '/drive/v3/files/${entry.driveId}', {'alt': 'media'}));
        await _require(response, {200});
        if ((await sha256.bind(response.body).first).toString() !=
            record.sha256) {
          continue;
        }
      }
      return record.uploaded(entry.driveId!);
    }
    return null;
  }

  // Only a managed copy from the same installation may be updated.
  // Keep the last complete backup intact if any linked files are missing.
  static String? rotationTarget(
      BackupRecord record, List<BackupRecord> inventory) {
    if (!record.rolling) return null;
    final current = BackupRecord.latest(inventory.where((r) =>
        r.rotationGroup == record.rotationGroup &&
        (r.missingMediaCount == 0) == (record.missingMediaCount == 0)));
    if (current == null) return null;
    if (!record.createdAt.isAfter(current.createdAt)) {
      throw StateError(
          'Drive already has a newer backup. Refresh before uploading.');
    }
    if (current.confirmedAt == null ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(current.driveId ?? '')) {
      throw StateError(
          'Could not verify the previous Drive backup. Its contents are unchanged.');
    }
    return current.driveId;
  }

  Future<void> retireLiveCopies(String liveScope, Set<String> copies) async {
    if (!liveScope.startsWith('lotus-live-')) {
      throw const FormatException('Only live sync files can be retired.');
    }
    if (copies.isEmpty) return;
    for (final entry in await list(liveScope: liveScope)) {
      if (!copies.contains(entry.id) ||
          !RegExp(r'^[a-f0-9-]{36}$').hasMatch(entry.id) ||
          entry.name != 'LotusSync-${entry.id}.bin' ||
          !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(entry.driveId ?? '')) {
        continue;
      }
      final response = await _send(
          Uri.https('www.googleapis.com', '/drive/v3/files/${entry.driveId}'),
          method: 'DELETE');
      await _require(response, {204, 404});
      await response.body.drain<void>();
    }
  }

  Future<String> upload(BackupRecord record,
      {void Function(double)? onProgress,
      bool allowRotation = false,
      String? liveScope}) async {
    if (liveScope != null && (allowRotation || record.rolling)) {
      throw ArgumentError('Live copies cannot rotate scheduled backups.');
    }
    final source = File(record.localPath!);
    if (!await source.exists() ||
        await source.length() != record.size ||
        await backupFileHash(source) != record.sha256) {
      throw StateError(
          'The local backup changed. Create a fresh backup before uploading.');
    }
    final inventory = await list(liveScope: liveScope);
    final existing = await confirm(record, inventory);
    if (existing != null) return existing.driveId!;
    final target = rotationTarget(record, inventory);
    final metadata = utf8.encode(jsonEncode({
      'name': record.name,
      if (target == null) 'parents': ['appDataFolder'],
      'appProperties': {
        'lotusProduct': _product(liveScope),
        'lotusBackupId': record.id,
        'capturedAt': record.createdAt.toUtc().toIso8601String(),
        'sha256': record.sha256,
        'formatVersion': '1',
        if (record.rolling) 'automatic': record.automatic.toString(),
        if (record.rolling) 'rotationGroup': record.rotationGroup,
        'missingMediaCount': '${record.missingMediaCount}',
      }
    }));
    final start = await _send(
        Uri.https(
            'www.googleapis.com',
            target == null
                ? '/upload/drive/v3/files'
                : '/upload/drive/v3/files/$target',
            {'uploadType': 'resumable', 'fields': _fields}),
        method: target == null ? 'POST' : 'PATCH',
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'X-Upload-Content-Type': 'application/octet-stream',
          'X-Upload-Content-Length': '${record.size}'
        },
        body: Stream.value(metadata),
        length: metadata.length);
    await _require(start, {200, 201});
    final location = Uri.tryParse(start.headers['location'] ?? '');
    await start.body.drain<void>();
    if (location == null ||
        location.scheme != 'https' ||
        !(location.host == 'www.googleapis.com' ||
            location.host == 'content.googleapis.com')) {
      throw StateError('Google Drive returned an invalid upload destination.');
    }
    var offset = 0;
    var retries = 0;
    const chunkSize = 4 * 1024 * 1024;
    while (offset < record.size) {
      final end = (offset + chunkSize).clamp(0, record.size);
      BackupHttpResponse response;
      try {
        response = await _send(location,
            method: 'PUT',
            headers: {
              'Content-Type': 'application/octet-stream',
              'Content-Range': 'bytes $offset-${end - 1}/${record.size}'
            },
            body: source.openRead(offset, end),
            length: end - offset);
      } on Exception {
        if (++retries > 3) rethrow;
        await Future<void>.delayed(Duration(seconds: retries * 2));
        response = await _send(location,
            method: 'PUT',
            headers: {'Content-Range': 'bytes */${record.size}'},
            length: 0);
      }
      if (response.status == 308) {
        final range = RegExp(r'^bytes=0-(\d+)$')
            .firstMatch(response.headers['range'] ?? '');
        final next = range == null ? 0 : int.parse(range.group(1)!) + 1;
        await response.body.drain<void>();
        if (next < 0 ||
            next > record.size ||
            (next <= offset && ++retries > 3)) {
          throw StateError(
              'Google Drive could not resume the backup upload. Retry the upload.');
        }
        if (next > offset) retries = 0;
        offset = next;
        onProgress?.call(offset / record.size);
        continue;
      }
      await _require(response, {200, 201});
      final result = await response.json();
      final checksum = (await md5.bind(source.openRead()).first).toString();
      if (result['id'] is! String ||
          (result['id'] as String).isEmpty ||
          (target != null && result['id'] != target) ||
          (result['sha256Checksum'] != null &&
              result['sha256Checksum'] != record.sha256) ||
          result['md5Checksum'] != checksum ||
          int.tryParse(result['size'] as String? ?? '') != record.size) {
        throw StateError(
            'Google Drive could not verify the uploaded backup. The local backup is still available.');
      }
      onProgress?.call(1);
      return result['id'] as String;
    }
    throw StateError(
        'Google Drive did not confirm the completed upload. Retry the upload.');
  }

  Future<File> download(BackupRecord record, Directory cache,
      {void Function(double)? onProgress}) async {
    final id = record.driveId;
    if (id == null ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(record.sha256) ||
        record.size <= 0 ||
        record.size > BackupArchiveService.maxBytes) {
      throw const FormatException('Invalid Google Drive backup details.');
    }
    await requireNoLinks(cache.path);
    await cache.create(recursive: true);
    final target = File(p.join(cache.path, '${const Uuid().v4()}.lotusbackup'));
    final pending = File('${target.path}.pending');
    try {
      final response = await _send(Uri.https(
          'www.googleapis.com', '/drive/v3/files/$id', {'alt': 'media'}));
      await _require(response, {200});
      final output = pending.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.body) {
          received += chunk.length;
          if (received > record.size) {
            throw const FormatException(
                'The downloaded backup is larger than expected.');
          }
          output.add(chunk);
          onProgress?.call(received / record.size);
        }
        await output.flush();
      } finally {
        await output.close();
      }
      if (received != record.size ||
          await backupFileHash(pending) != record.sha256) {
        throw const FormatException(
            'Google Drive backup verification failed. Download the backup again.');
      }
      await renameBackupEntity(pending.path, target.path);
      return target;
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  Future<BackupHttpResponse> _send(Uri uri,
          {String method = 'GET',
          Map<String, String> headers = const {},
          Stream<List<int>>? body,
          int? length}) async =>
      http.send(uri,
          method: method,
          headers: {
            ...headers,
            'Authorization': 'Bearer ${await auth.accessToken()}'
          },
          body: body,
          contentLength: length);

  Future<void> _require(BackupHttpResponse response, Set<int> allowed) async {
    if (allowed.contains(response.status)) return;
    await response.body.drain<void>();
    throw StateError(switch (response.status) {
      401 => 'Google authorization expired. Reconnect your Google account.',
      403 =>
        'Google Drive denied the request. Check backup permission and available Drive storage.',
      404 => 'The Google Drive backup is no longer available.',
      429 => 'Google Drive is busy. Retry the backup shortly.',
      _ =>
        'Google Drive could not complete the request. Your local backup remains available.',
    });
  }
}
