import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';
import '../../settings/backup_restore/data/restore_balances.dart';
import '../../settings/backup_restore/data/backup_archive_service.dart';
import '../../settings/backup_restore/data/backup_cipher.dart';
import '../../settings/backup_restore/data/backup_file_safety.dart';
import '../../settings/backup_restore/data/backup_locations.dart';
import 'realtime_store.dart';
import 'sync_drive.dart';

/// Committed SQLite pages and media blocks are replaced by offset, never
/// replayed as INSERTs. Each layer identifies its exact predecessor.
class IncrementalArchive {
  const IncrementalArchive(this.locations);
  final BackupLocations locations;
  File get _index =>
      File(p.join(locations.root.path, 'CompanySync', 'blocks.json'));
  static const _limit = 16 * 1024 * 1024;
  static const _bad = SyncFailure(
      'Incomplete sync history. Existing company records have been kept.');
  static int _width(String path) =>
      path.endsWith('/database.sqlite') ? 4096 : 128 * 1024;
  static File _file(Directory root, String name) {
    validateArchivePath(name);
    if (name != 'preferences.json' && !name.startsWith('payload/')) throw _bad;
    return File(p.joinAll([root.path, ...name.split('/')]));
  }

  static const maxInlineBytes = 512 * 1024;

  Future<({File file, SyncHead head, String fingerprint, bool external})?>
      capture(Directory scratch, String uid, int revision, String writer,
          Map<String, Object> preferences, SyncHead? previous,
          {bool lightweight = false,
          String? verifiedContent,
          String? archiveKey}) async {
    final root = await scratch.createTemp('snapshot-');
    final key = BackupCipher.generate();
    final copy = const Uuid().v4();
    final manifest = await BackupArchiveService(locations)
        .capturePayload(root, preferences, copy, DateTime.now().toUtc());
    if (writer == SyncHead.released &&
        ((manifest['missingMedia'] as List).isNotEmpty ||
            (manifest['missingIssuedDocuments'] as List).isNotEmpty)) {
      throw const SyncFailure(
          'Transfer paused. Check missing documents in Backup & Restore.');
    }
    final snapshot = VerifiedBackup(root, manifest);
    final shopPath = snapshot
        .resourcePath(locations.resources.singleWhere((r) => r.id == 'shop'));
    final db = sqlite3.open(shopPath, mode: OpenMode.readOnly);
    try {
      if (db
              .select('SELECT firebase_uid FROM local_owner_account WHERE id=1')
              .single['firebase_uid'] !=
          uid) {
        throw const SyncFailure(
            'The local business belongs to a different owner.');
      }
    } finally {
      db.dispose();
    }
    final fingerprint = writer == SyncHead.released
        ? RestoreBalances.read(
                snapshot.resourcePath(
                    locations.resources.singleWhere((r) => r.id == 'business')),
                shopPath: shopPath)
            .fingerprint
        : '';
    final candidate = File(p.join(scratch.path, 'blocks.json'));
    final digest = sha256
        .convert(utf8.encode(BackupArchiveService.canonicalContents(manifest)))
        .toString();
    await requireNoLinks(_index.path);
    Map? hashes;
    var baseBytes = previous?.chain.first.bytes ?? 0;
    var mediaChanged = false;
    final databasePaths = {
      for (final resource in locations.resources.where((r) => r.isDatabase))
        'payload/${resource.id}/database.sqlite',
    };
    // Compare every database, preference and attachment with the verified
    // ordinary backup. Never fold a later sale into an older backup receipt.
    final covered = lightweight &&
        previous != null &&
        verifiedContent != null &&
        archiveKey != null &&
        (manifest['missingMedia'] as List).isEmpty &&
        (manifest['missingIssuedDocuments'] as List).isEmpty &&
        BackupArchiveService.contentIdentity(manifest, archiveKey) ==
            verifiedContent;
    if (previous != null && await _index.exists()) {
      try {
        final cache = jsonDecode(await _index.readAsString());
        if (cache is Map &&
            (cache['drive'] == true) == lightweight &&
            cache['copy'] == previous.copy &&
            cache['hash'] == previous.sha256 &&
            cache['blocks'] is Map) {
          if (writer == previous.writer &&
              writer != SyncHead.released &&
              cache['digest'] == digest &&
              (!covered ||
                  (previous.parents.isEmpty &&
                      DriveReference.matches(previous)))) {
            return null;
          }
          if (!covered && previous.parents.length < SyncHead.maxParents) {
            baseBytes = cache['baseBytes'] as int? ?? baseBytes;
            hashes = cache['blocks'] as Map;
          }
        }
      } on Exception {/* A lost local index only forces a fresh checkpoint. */}
    }
    final changes = File(p.join(scratch.path, 'changes.gz'));
    final payload = File(p.join(scratch.path, 'changes.enc'));
    final index = <String, List<String>>{};
    final output = changes.openWrite();
    final compressed = gzip.encoder.startChunkedConversion(output);
    void line(Object value) =>
        compressed.add(utf8.encode('${jsonEncode(value)}\n'));
    try {
      if (hashes != null) {
        line({'parent': previous!.copy, 'manifest': snapshot.manifest});
      }
      var i = 0;
      for (final row in (snapshot.manifest['files'] as List).cast<Map>()) {
        final name = row['path'] as String;
        final id = sha256.convert(utf8.encode(name)).toString();
        final old = hashes?[id];
        final parts = index[id] = <String>[];
        final reader = _file(snapshot.directory, name).openSync();
        try {
          final width = _width(name);
          for (int offset = 0; offset < (row['size'] as int); offset += width) {
            final data = reader.readSync(width);
            final hash = sha256.convert(data).toString();
            final page = parts.length;
            if (hashes != null &&
                (old is! List || page >= old.length || old[page] != hash)) {
              if (!databasePaths.contains(name) && name != 'preferences.json') {
                mediaChanged = true;
              }
              line([i, offset, base64Encode(data)]);
            }
            parts.add(hash);
          }
        } finally {
          reader.closeSync();
        }
        i++;
      }
    } finally {
      compressed.close();
      await output.close();
    }
    final incremental = hashes != null &&
        (lightweight ||
            previous!.totalBytes + await changes.length() + 8192 <
                SyncHead.maxBytes) &&
        await changes.length() < baseBytes;
    if (incremental) {
      await BackupCipher.encrypt(changes, payload, key);
    } else {
      await File(p.join(root.path, 'manifest.json'))
          .writeAsString(jsonEncode(manifest));
      final plain = File(p.join(scratch.path, 'snapshot.zip'));
      final zip = ZipFileEncoder()..create(plain.path);
      try {
        await zip.addDirectory(root, includeDirName: false, followLinks: false);
      } finally {
        await zip.close();
      }
      await BackupCipher.encrypt(plain, payload, key);
      baseBytes = await payload.length();
      if (!lightweight && baseBytes > SyncHead.maxBytes) {
        throw const SyncFailure(
            'This company exceeds the 256 MiB sync limit. Keep a local backup.');
      }
      final verified =
          await BackupArchiveService(locations, key: key).verify(payload);
      await deleteBackupEntity(verified.directory.path);
    }
    final head = SyncHead(revision, writer, copy, await backupFileHash(payload),
        await payload.length(), key,
        parents: incremental ? previous!.chain : const []);
    final external = lightweight &&
        (!incremental || mediaChanged || head.bytes > maxInlineBytes);
    if (external && head.bytes > BackupArchiveService.maxBytes) {
      throw const SyncFailure(
          'The encrypted company exceeds the Drive recovery size limit.');
    }
    await candidate.writeAsString(
        jsonEncode({
          'copy': head.copy,
          'hash': external ? DriveReference.digest(head.sha256) : head.sha256,
          'drive': lightweight,
          'baseBytes': baseBytes,
          'digest': digest,
          'blocks': index
        }),
        flush: true);
    return (
      file: payload,
      head: head,
      fingerprint: fingerprint,
      external: external
    );
  }

  Future<void> remember(Directory scratch) async {
    final file = File(p.join(scratch.path, 'blocks.json'));
    if (await file.exists()) {
      await requireNoLinks(_index.path);
      try {
        await file.rename(_index.path);
      } on FileSystemException {/* Safe to rebuild. */}
    }
  }

  Future<({File file, SyncHead head})> receive(
      RealtimeStore remote, SyncHead head, Directory scratch,
      {SyncDrive? drive}) async {
    final layers = <File>[];
    for (final layer in head.chain) {
      final file = File(p.join(scratch.path, 'part-${layer.copy}.enc'));
      await remote.download(layer, file);
      if (await backupFileHash(file) != layer.sha256) throw _bad;
      if (DriveReference.matches(layer)) {
        if (drive == null) {
          throw const SyncFailure(
              'Connect the owner’s Google Drive to recover this company.');
        }
        final payload = await drive.fetch(layer, scratch);
        final hash = await backupFileHash(payload);
        if (DriveReference.digest(hash) != layer.sha256) throw _bad;
        if (head.parents.isEmpty) {
          return (
            file: payload,
            head: SyncHead(head.revision, head.writer, head.copy, hash,
                await payload.length(), head.key)
          );
        }
        layers.add(payload);
      } else {
        layers.add(file);
      }
    }
    if (layers.length == 1) return (file: layers.single, head: head);
    return Isolate.run(() => _assemble(layers, head, scratch));
  }

  Future<({File file, SyncHead head})> _assemble(
      List<File> layers, SyncHead head, Directory scratch) async {
    final chain = head.chain;
    final base = await BackupArchiveService(locations, key: chain.first.key)
        .verify(layers.first);
    try {
      if (base.id != chain.first.copy) throw _bad;
      Map manifest = base.manifest;
      for (var i = 1; i < chain.length; i++) {
        final gz = File(p.join(scratch.path, 'part-$i.gz'));
        await BackupCipher.decrypt(layers[i], gz, chain[i].key);
        manifest = await _apply(gz, base.directory, manifest, chain[i].copy);
      }
      final plain = File(p.join(scratch.path, 'recovered.zip'));
      final zip = ZipFileEncoder()..create(plain.path);
      try {
        await zip.addDirectory(base.directory,
            includeDirName: false, followLinks: false);
      } finally {
        await zip.close();
      }
      final result = File(p.join(scratch.path, 'recovered.lotusbackup'));
      await BackupCipher.encrypt(plain, result, head.key);
      return (
        file: result,
        head: SyncHead(head.revision, head.writer, head.copy,
            await backupFileHash(result), await result.length(), head.key)
      );
    } finally {
      await deleteBackupEntity(base.directory.path);
    }
  }

  Future<Map> _apply(
      File changes, Directory root, Map before, String expected) async {
    Map? manifest;
    var files = <Map>[];
    var lastIndex = -1, lastOffset = -1;
    RandomAccessFile? handle;
    var expanded = 0;
    try {
      final lines = changes
          .openRead()
          .transform(gzip.decoder)
          .map((chunk) {
            expanded += chunk.length;
            if (expanded > BackupArchiveService.maxBytes * 2) throw _bad;
            return chunk;
          })
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (line.length > _limit) throw _bad;
        if (manifest == null) {
          final header = jsonDecode(line) as Map;
          manifest = header['manifest'] as Map;
          if (header['parent'] != before['id'] || manifest['id'] != expected) {
            throw _bad;
          }
          files = (manifest['files'] as List).cast<Map>();
          if (files.length > BackupArchiveService.maxFiles) throw _bad;
          final names = <String>{};
          var total = 0;
          for (final row in files) {
            final name = row['path'] as String;
            _file(root, name);
            final size = row['size'] as int;
            total += size;
            if (!names.add(name.toLowerCase()) ||
                size < 0 ||
                total > BackupArchiveService.maxBytes) {
              throw _bad;
            }
          }
          for (final row in (before['files'] as List).cast<Map>()) {
            final name = row['path'] as String;
            if (!names.contains(name.toLowerCase())) {
              await _file(root, name).delete();
            }
          }
          for (final row in files) {
            final file = _file(root, row['path'] as String);
            if (!await file.exists()) await file.create(recursive: true);
            final size = row['size'] as int;
            if (await file.length() != size) {
              final out = await file.open(mode: FileMode.append);
              try {
                await out.truncate(size);
              } finally {
                await out.close();
              }
            }
          }
          continue;
        }
        final part = jsonDecode(line) as List;
        final i = part[0] as int, offset = part[1] as int;
        if (i < 0 ||
            i >= files.length ||
            i < lastIndex ||
            offset < 0 ||
            (i == lastIndex && offset <= lastOffset)) {
          throw _bad;
        }
        final row = files[i];
        final name = row['path'] as String;
        final page = _width(name);
        final data = base64Decode(part[2] as String);
        if (offset % page != 0 ||
            data.isEmpty ||
            data.length != min(page, (row['size'] as int) - offset)) {
          throw _bad;
        }
        if (i != lastIndex) {
          handle?.closeSync();
          handle = _file(root, name).openSync(mode: FileMode.append);
        }
        handle!.setPositionSync(offset);
        handle.writeFromSync(data);
        lastIndex = i;
        lastOffset = offset;
      }
    } finally {
      handle?.closeSync();
    }
    if (manifest == null) throw _bad;
    await File(p.join(root.path, 'manifest.json'))
        .writeAsString(jsonEncode(manifest));
    return manifest;
  }
}
