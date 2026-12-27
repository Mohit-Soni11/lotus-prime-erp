import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import '../../settings/backup_restore/application/backup_isolate_jobs.dart';
import '../../settings/backup_restore/data/backup_file_safety.dart';
import '../../settings/backup_restore/data/backup_locations.dart';
import '../../settings/backup_restore/data/backup_restore_service.dart';
import '../../settings/backup_restore/data/backup_store.dart';
import '../../settings/backup_restore/data/restore_balances.dart';
import '../../settings/backup_restore/data/restore_review.dart';
import 'realtime_store.dart';
import 'incremental_archive.dart';

class CompanySnapshot {
  CompanySnapshot(this.locations, this.preferences, this.deviceKey);
  final BackupLocations locations;
  final BusinessPreferences preferences;
  final Future<String> Function() deviceKey;
  IncrementalArchive get archive => IncrementalArchive(locations);
  BackupRestoreService get restore =>
      BackupRestoreService(locations, preferences, clearSession: () async {});

  Future<void> requireVacantForRecovery() async {
    final service = restore;
    if (await service.pending.exists() ||
        await service.journal.exists() ||
        await service.cleanupPending.exists()) {
      throw const SyncFailure(
          'A previous restore is pending. Restart Lotus ERP before continuing.');
    }
    try {
      final paths = locations;
      await Isolate.run(() => RestoreReview.requireEmptyWorkspace(paths,
          allowUnopenedBusiness: true));
    } catch (_) {
      throw const SyncFailure(
          'Could not confirm that this workspace is empty. Local records are protected. Use a clean workspace for recovery.');
    }
  }

  Future<bool> applied(String? operation) async {
    final receipt = restore.syncReceipt;
    return operation != null &&
        await receipt.exists() &&
        jsonDecode(await receipt.readAsString())['id'] == operation;
  }

  Future<bool> needsReview() async {
    final receipt = restore.syncReceipt;
    return await receipt.exists() &&
        jsonDecode(await receipt.readAsString())['manual'] == true;
  }

  Future<void> acknowledgeReview() async {
    await writeBackupJson(restore.syncReceipt, {'manual': false});
  }

  File get _cleanup =>
      File(p.join(locations.root.path, 'CompanySync', 'retire.json'));

  // Recovery objects share the Firebase copies namespace. Accept only exact
  // sync IDs recorded by this workspace, never an enumeration of that tree.
  Future<String> _signature(String uid, String body) async =>
      Hmac(sha256, utf8.encode(await deviceKey()))
          .convert(utf8.encode(jsonEncode(['sync-retire-v1', uid, body])))
          .toString();

  Future<Map<String, bool>> pendingCleanup(String uid) async {
    if (!await _cleanup.exists()) return {};
    await requireNoLinks(_cleanup.path);
    final encoded = await _cleanup.readAsString();
    try {
      final data = jsonDecode(encoded);
      if (data is! Map || data['body'] is! String) return {};
      final body = data['body'] as String;
      if (data['signature'] != await _signature(uid, body)) return {};
      return Map<String, bool>.from(jsonDecode(body) as Map);
    } on FormatException {
      // A damaged receipt cannot authorize any cleanup or block new sync.
      return {};
    }
  }

  Future<void> saveCleanup(String uid, Map<String, bool> copies) async {
    await requireNoLinks(_cleanup.path);
    if (copies.isEmpty) {
      if (await _cleanup.exists()) await _cleanup.delete();
      return;
    }
    await requireNoLinks('${_cleanup.path}.pending');
    final body = jsonEncode(copies);
    await writeBackupJson(
        _cleanup, {'body': body, 'signature': await _signature(uid, body)});
  }

  Future<Directory> scratch() async {
    final parent = Directory(p.join(locations.root.path, 'CompanySync'));
    await requireNoLinks(parent.path);
    await parent.create(recursive: true);
    return parent.createTemp('transfer-');
  }

  Future<String> stamp() async {
    final values = await preferences.read();
    final resources = locations.resources;
    return Isolate.run(() {
      final entries = <String>[];
      void add(String path) {
        final stat = FileStat.statSync(path);
        entries
            .add('$path|${stat.size}|${stat.modified.microsecondsSinceEpoch}');
      }

      for (final r in resources) {
        if (r.isDatabase) {
          add(r.path);
          add('${r.path}-wal');
        } else if (Directory(r.path).existsSync()) {
          for (final file in Directory(r.path)
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()) {
            add(file.path);
          }
        }
      }
      entries.sort();
      return sha256
          .convert(utf8.encode(jsonEncode([entries, values])))
          .toString();
    });
  }

  Future<String> fingerprint() {
    final path =
        locations.resources.singleWhere((r) => r.id == 'business').path;
    final shop = locations.resources.singleWhere((r) => r.id == 'shop').path;
    return Isolate.run(
        () => RestoreBalances.read(path, shopPath: shop).fingerprint);
  }

  Future<({File file, SyncHead head, String fingerprint, bool external})?>
      capture(Directory scratch, String uid, int revision, String writer,
          {SyncHead? previous,
          bool lightweight = false,
          String? verifiedContent}) async {
    final job = archive;
    final values = await preferences.read();
    final key = verifiedContent == null ? null : await deviceKey();
    return Isolate.run(() => job.capture(
        scratch, uid, revision, writer, values, previous,
        lightweight: lightweight,
        verifiedContent: verifiedContent,
        archiveKey: key));
  }

  Future<RestoreReview> inspect(
      File file, SyncHead head, String uid, bool fresh) async {
    if (await backupFileHash(file) != head.sha256) {
      throw const SyncFailure('Cloud copy failed integrity verification.');
    }
    final snapshot = await Isolate.run(VerifyLocalBackupJob(
            locations, file.path,
            key: head.key, encryptedOnly: true)
        .call);
    try {
      final review = await RestoreReview.read(locations, snapshot, file,
          verifiedOwnerId: uid, fresh: fresh);
      if (review.ownerId != uid ||
          snapshot.id != head.copy ||
          review.digest != head.sha256) {
        throw const SyncFailure(
            'Cloud copy does not match this owner or version.');
      }
      return review;
    } finally {
      await deleteBackupEntity(snapshot.directory.path);
    }
  }

  Future<void> stage(File file, SyncHead head, RestoreReview review, bool fresh,
      String operation) async {
    await Isolate.run(PrepareLocalRestoreJob(locations, file.path,
            key: await deviceKey(),
            recoveryKey: head.key,
            expectedId: head.copy,
            expectedHash: head.sha256,
            currentFingerprint: review.current.fingerprint,
            emptyOnly: fresh,
            syncId: operation)
        .call);
  }
}
