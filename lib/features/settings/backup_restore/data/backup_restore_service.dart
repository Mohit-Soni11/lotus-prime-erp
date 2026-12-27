import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';
import 'backup_archive_service.dart';
import 'backup_cipher.dart';
import 'backup_file_safety.dart';
import 'backup_locations.dart';
import 'backup_reference_relocator.dart';
import 'backup_store.dart';
import 'restore_review.dart';
import 'restore_balances.dart';

/// Restore is staged in the UI and committed only before application databases
/// open on the next launch. A durable journal permits recovery after power loss.
class BackupRestoreService {
  BackupRestoreService(this.locations, this.preferences,
      {required this.clearSession,
      this.onFreshRestore,
      this.projectFolderFor,
      this.key,
      Future<void> Function(String)? cleanupDelete})
      : cleanupDelete = cleanupDelete ?? deleteBackupEntity;
  final BackupLocations locations;
  final String? key;
  final BusinessPreferences preferences;
  final Future<void> Function() clearSession;
  final Future<void> Function(String restoreId)? onFreshRestore;
  final Future<String?> Function(String id, String digest)? projectFolderFor;
  final Future<void> Function(String) cleanupDelete;
  File get pending => File(p.join(locations.root.path, 'restore-pending.json'));
  File get journal => File(p.join(locations.root.path, 'restore-journal.json'));
  File get lastResult => File(p.join(locations.root.path, 'last-restore.json'));
  File get syncReceipt =>
      File(p.join(locations.root.path, 'sync-applied.json'));
  Future<void> _acknowledgeSync(Map<String, dynamic> state) async {
    final id = state['syncId'];
    if (id is String) {
      await writeBackupJson(syncReceipt, {'id': id});
    } else {
      if (state['emptyOnly'] == true) {
        final restoreId = state['id'] as String;
        _validateId(restoreId);
        await onFreshRestore?.call(restoreId);
        // Older journals lack this optional receipt. Never apply preferences
        // to an uncommitted restore, a sync, or a populated workspace.
        final created = state['sourceCreated'];
        if (created is String) {
          String? folder;
          if (state['sourceHash'] is String && state['sourceId'] is String) {
            try {
              folder = await projectFolderFor?.call(
                  state['sourceId'] as String, state['sourceHash'] as String);
            } catch (_) {
              // Project metadata is optional on a replacement PC.
            }
          }
          await BackupStore(locations).afterFreshRestore(
            DateTime.parse(created),
            DateTime.parse(state['installedAt'] as String),
            projectFolder: folder,
          );
        }
      }
      await writeBackupJson(syncReceipt, {'manual': true});
    }
  }

  File get cleanupPending =>
      File(p.join(locations.root.path, 'restore-cleanup-pending.json'));
  File get _package => File(
      p.join(locations.root.path, 'RestorePending', 'package.lotusbackup'));
  File get _originalPreferences => File(p.join(
      locations.root.path, 'RestorePending', 'original-preferences.json'));

  Future<void> prepare(File source,
      {String? recoveryKey,
      String? expectedId,
      String? expectedHash,
      String? currentFingerprint,
      String? syncId,
      bool emptyOnly = false}) async {
    if (await pending.exists() || await journal.exists()) {
      throw StateError('A restore is already waiting for restart.');
    }
    await requireNoLinks(_package.parent.path);
    await _package.parent.create(recursive: true);
    final scratch = await _package.parent.createTemp('stage-');
    final temporary = File(p.join(scratch.path, 'prepared.lotusbackup'));
    try {
      if (emptyOnly) await RestoreReview.requireEmptyWorkspace(locations);
      final input =
          await source.copy(p.join(scratch.path, 'input.lotusbackup'));
      if (expectedHash != null && await backupFileHash(input) != expectedHash) {
        throw StateError('Backup changed after preview. Select it again.');
      }
      final encrypted = await BackupCipher.protected(input);
      if (key == null ||
          (encrypted && (recoveryKey == null || recoveryKey == key))) {
        await renameBackupEntity(input.path, temporary.path);
      } else {
        // Bind a portable or legacy package to the current vault for restart.
        final plain = File(p.join(scratch.path, 'restore.zip'));
        try {
          if (encrypted) await BackupCipher.decrypt(input, plain, recoveryKey);
          await BackupCipher.encrypt(
              encrypted ? plain : input, temporary, key!);
        } finally {
          if (await plain.exists()) await plain.delete();
        }
      }
      final verified =
          await BackupArchiveService(locations, key: key).verify(temporary);
      await deleteBackupEntity(verified.directory.path);
      if (expectedId != null && verified.id != expectedId) {
        throw StateError('Backup changed after preview. Select it again.');
      }
      await renameBackupEntity(temporary.path, _package.path);
      await writeBackupJson(pending, {
        'id': const Uuid().v4(),
        'sha256': await backupFileHash(_package),
        if (emptyOnly && expectedHash != null) 'sourceHash': expectedHash,
        if (syncId != null) 'syncId': syncId,
        if (currentFingerprint != null)
          'currentFingerprint': currentFingerprint,
        'emptyOnly': emptyOnly
      });
    } finally {
      await deleteBackupEntity(scratch.path);
    }
  }

  Future<bool> applyPending() async {
    await _retryCleanup();
    if (await journal.exists()) {
      final state = _read(await journal.readAsString());
      if (state['phase'] == 'committed') {
        await clearSession();
        await _acknowledgeSync(state);
        if (await _cleanup(state)) {
          await _report(true, _cleanupWarning);
        }
        return true;
      }
      await _rollback(state);
      await _report(false,
          'An interrupted restore was rolled back. Your previous records were recovered.');
      return false;
    }
    if (!await pending.exists()) return false;
    VerifiedBackup? backup;
    Map<String, dynamic>? state;
    var committed = false;
    final temporaryResources = <String>[];
    try {
      final request = _read(await pending.readAsString());
      final id = request['id'] as String;
      _validateId(id);
      if (await backupFileHash(_package) != request['sha256']) {
        throw StateError('The staged backup changed before restart.');
      }
      final archive = BackupArchiveService(locations, key: key);
      backup = await _verifyPackage(archive, _package);
      if (request['currentFingerprint'] != null) {
        final path =
            locations.resources.singleWhere((r) => r.id == 'business').path;
        final shopPath =
            locations.resources.singleWhere((r) => r.id == 'shop').path;
        if (!RestoreBalances.read(path, shopPath: shopPath)
            .matchesFingerprint(request['currentFingerprint'] as String)) {
          throw StateError(
              'Business records changed after preview. Review your latest records before restoring again.');
        }
      }
      if (request['emptyOnly'] == true) {
        await RestoreReview.requireEmptyWorkspace(locations);
      }
      final originalPreferences = await preferences.read();
      await writeBackupJson(_originalPreferences, originalPreferences);
      // This recovery package is completed and verified before any replacement.
      await _saveRollback(
          archive, locations.recovery.path, originalPreferences);
      final relocator = BackupReferenceRelocator(
          locations,
          Map<String, dynamic>.from(backup.manifest['roots'] as Map),
          Map<String, dynamic>.from(
              backup.manifest['externalMedia'] as Map? ?? {}));
      await relocator.relocate(locations, backup);
      await _checkpointDatabases();
      final existed = <String, bool>{};
      for (final resource in locations.resources) {
        await requireNoLinks(resource.path);
        existed[resource.id] = await FileSystemEntity.type(resource.path) !=
            FileSystemEntityType.notFound;
        final next = _sibling(resource, id, 'new');
        if (await FileSystemEntity.type(next) !=
                FileSystemEntityType.notFound ||
            await FileSystemEntity.type(_sibling(resource, id, 'old')) !=
                FileSystemEntityType.notFound) {
          throw StateError('A recovery workspace already exists.');
        }
        temporaryResources.add(next);
        await copyBackupTree(backup.resourcePath(resource), next);
      }
      state = {
        'id': id,
        'phase': 'applying',
        if (request['emptyOnly'] == true) ...{
          'sourceCreated': backup.createdAt.toUtc().toIso8601String(),
          'sourceId': backup.id,
          'sourceHash': request['sourceHash'],
          'installedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'existed': existed,
        'emptyOnly': request['emptyOnly'] == true,
        if (request['syncId'] != null) 'syncId': request['syncId']
      };
      await writeBackupJson(journal, state);
      for (final resource in locations.resources) {
        if (existed[resource.id]!) {
          await renameBackupEntity(
              resource.path, _sibling(resource, id, 'old'));
        }
        await renameBackupEntity(_sibling(resource, id, 'new'), resource.path);
      }
      final rawPreferences = _read(
          await File(p.join(backup.directory.path, 'preferences.json'))
              .readAsString());
      await preferences.replace({
        for (final entry in rawPreferences.entries)
          entry.key: relocator.relocatePreference(entry.value as Object)
      });
      await clearSession();
      state['phase'] = 'committed';
      await writeBackupJson(journal, state);
      committed = true;
      await _acknowledgeSync(state);
      await _report(true,
          'Backup restored successfully. Sign in with the account from the restored backup.');
      if (await _cleanup(state)) {
        await _report(true, _cleanupWarning);
      }
      return true;
    } catch (_) {
      if (committed) rethrow;
      if (state != null) {
        await _rollback(state);
      } else {
        if (await pending.exists()) await pending.delete();
      }
      await _report(false,
          'Restore could not be completed. Your previous records remain available.');
      rethrow;
    } finally {
      if (!committed && !await journal.exists()) {
        for (final path in temporaryResources) {
          await deleteBackupEntity(path);
        }
      }
      if (backup != null) await deleteBackupEntity(backup.directory.path);
    }
  }

  // Keep archive work away from the window event loop. Only send the
  // archive inputs, never the live preferences or session callbacks.
  static Future<VerifiedBackup> _verifyPackage(
          BackupArchiveService archive, File source) =>
      Isolate.run(() => archive.verify(source));

  static Future<void> _saveRollback(BackupArchiveService archive, String folder,
          Map<String, Object> values) =>
      Isolate.run(() async {
        await archive.create(folder, values);
      });

  Future<void> _checkpointDatabases() async {
    for (final resource in locations.resources.where((r) => r.isDatabase)) {
      final db = sqlite3.open(resource.path);
      try {
        db.execute('PRAGMA busy_timeout=5000');
        final result = db.select('PRAGMA wal_checkpoint(TRUNCATE)').single;
        if ((result.values.first as int) != 0) {
          throw StateError(
              'Another application is using these records. Close it before restoring.');
        }
      } finally {
        db.dispose();
      }
      for (final suffix in ['-wal', '-shm', '-journal']) {
        await deleteBackupEntity('${resource.path}$suffix');
      }
    }
  }

  Future<void> _rollback(Map<String, dynamic> state) async {
    final id = state['id'] as String;
    _validateId(id);
    final existed = Map<String, dynamic>.from(state['existed'] as Map);
    if (locations.resources.any((r) => existed[r.id] is! bool)) {
      throw StateError('The recovery journal is incomplete.');
    }
    for (final resource in locations.resources.reversed) {
      final previous = _sibling(resource, id, 'old');
      final next = _sibling(resource, id, 'new');
      if (await FileSystemEntity.type(previous) !=
          FileSystemEntityType.notFound) {
        await deleteBackupEntity(resource.path);
        await renameBackupEntity(previous, resource.path);
      } else if (existed[resource.id] == false &&
          await FileSystemEntity.type(next) == FileSystemEntityType.notFound) {
        await deleteBackupEntity(resource.path);
      }
      await deleteBackupEntity(next);
    }
    if (await _originalPreferences.exists()) {
      final values = _read(await _originalPreferences.readAsString());
      await preferences
          .replace(values.map((key, value) => MapEntry(key, value as Object)));
    }
    if (await pending.exists()) await pending.delete();
    if (await journal.exists()) await journal.delete();
  }

  static const _cleanupWarning =
      'Backup restored successfully. Some previous files could not be removed from OneDrive. Your recovery backup is safe; cleanup will retry when Lotus ERP next opens.';

  Future<bool> _cleanup(Map<String, dynamic> state) async {
    final id = state['id'] as String;
    _validateId(id);
    // Record the cleanup work before clearing the committed journal so a crash
    // cannot lose track of old resources left by a cloud-sync provider.
    await writeBackupJson(cleanupPending, {'id': id});
    if (await pending.exists()) await pending.delete();
    if (await journal.exists()) await journal.delete();
    if (await _package.exists()) await _package.delete();
    if (await _originalPreferences.exists()) {
      await _originalPreferences.delete();
    }
    return _retryCleanup();
  }

  Future<bool> _retryCleanup() async {
    if (!await cleanupPending.exists()) return false;
    final request = _read(await cleanupPending.readAsString());
    final id = request['id'] as String;
    _validateId(id);
    var deferred = false;
    for (final resource in locations.resources) {
      for (final kind in ['old', 'new']) {
        try {
          await cleanupDelete(_sibling(resource, id, kind));
        } on FileSystemException {
          // The committed data is usable. A cloud placeholder or open handle
          // can temporarily deny removal of its previous sibling.
          deferred = true;
        }
      }
    }
    if (!deferred) await cleanupPending.delete();
    return deferred;
  }

  Future<void> _report(bool success, String message) =>
      writeBackupJson(lastResult, {
        'success': success,
        'message': message,
        'at': DateTime.now().toIso8601String()
      });
  Map<String, dynamic> _read(String source) =>
      Map<String, dynamic>.from(jsonDecode(source) as Map);
  void _validateId(String id) {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw StateError('Invalid restore request.');
    }
  }

  String _sibling(BackupResource resource, String id, String kind) => p.join(
      p.dirname(resource.path),
      '.${p.basename(resource.path)}.lotus-$kind-$id');
}
