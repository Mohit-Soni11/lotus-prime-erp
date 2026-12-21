import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../../core/storage/production_storage_bootstrap.dart';
import '../../../../core/storage/storage_layout.dart';
import '../../../../core/storage/storage_layout_store.dart';
import 'backup_database_snapshot.dart';
import 'backup_file_safety.dart';
import 'backup_locations.dart';
import 'backup_reference_relocator.dart';
import 'backup_store.dart';

/// Runs under the application lease before any business database is opened.
/// An installer request is valid only for this executable's previous default
/// folder and a verified pre-update copy bearing the same installation ID.
final class InstallationStorageMigration {
  InstallationStorageMigration(this.install, this.locations, this.preferences,
      {this.protectedTemporaryDirectories});

  final List<Directory>? protectedTemporaryDirectories;

  final Directory install;
  final BackupLocations locations;
  final BusinessPreferences preferences;
  Directory get _metadata => locations.root.parent;
  String get _source => p.equals(
          install.path, p.join(_metadata.parent.path, 'Programs', 'Lotus ERP'))
      ? p.join(_metadata.path, 'Data')
      : '${install.path} Data';
  String get _target => p.join(install.path, 'Business Data');
  File get _request => File(p.join(_metadata.path, 'storage-migration.txt'));
  File get _journal => File(p.join(_metadata.path, 'storage-transfer.json'));
  StorageLayoutStore get _store => StorageLayoutStore(File(
      p.join(_metadata.path, ProductionStorageBootstrap.manifestFileName)));

  Future<bool> apply() async {
    if (!await _request.exists()) return false;
    final lines = await _request.readAsLines();
    final current = await _store.read();
    if (current == null ||
        current.moduleRoots.isNotEmpty ||
        lines.length != 2 ||
        !p.equals(lines.first, _target) ||
        !p.equals(p.dirname(lines.last), locations.root.path) ||
        !p.basename(lines.last).startsWith('before-') ||
        !await File(p.join(lines.last, 'backup-complete.txt')).exists() ||
        !await _store.isAvailable(current, 'core')) {
      throw StateError(
          'Storage transfer could not verify the original installation.');
    }
    final bootstrap = ProductionStorageBootstrap(_metadata,
        protectedTemporaryDirectories: protectedTemporaryDirectories);
    bootstrap.validatePermanentRoot(_target);
    final id = current.installationId;
    final backup = p.join(lines.last, 'Data');
    final previous = p.join(install.path, 'Recovery', 'Previous-$id');
    for (final path in [_source, _target, backup, previous, _journal.path]) {
      await requireNoLinks(path);
    }
    await _checkMarker(backup, id);
    if (!p.equals(current.defaultDataRoot, _source) &&
        !p.equals(current.defaultDataRoot, _target)) {
      throw StateError('The configured data location has changed.');
    }

    final mapping = BackupReferenceRelocator.forStorageMove(_source, _target);
    if (p.equals(current.defaultDataRoot, _source)) {
      final resuming = await _journal.exists();
      final resources = locations.resources.where((r) => r.isDatabase).toList();
      for (final db in resources) {
        final name = p.basename(db.path);
        if (await File(p.join(backup, name)).exists() &&
            !await File(p.join(_source, name)).exists()) {
          throw StateError('A previously backed-up database is missing.');
        }
      }
      if (!resuming) {
        if (await _occupied(_target) || await _occupied(previous)) {
          throw StateError('The new storage location is occupied.');
        }
        final stage = await install.createTemp('.transfer-');
        try {
          await copyBackupTree(_source, stage.path);
          await _checkMarker(stage.path, id);
          final staged = stage.path;
          await Isolate.run(
              () => _prepareDatabases(staged, resources, mapping));
          await writeBackupJson(_journal, {
            'id': id,
            'stage': p.basename(stage.path),
            'original': await _databaseHashes(_source, resources),
            'prepared': await _databaseHashes(stage.path, resources),
          });
        } catch (_) {
          // Only this new workspace is disposable. The original stays intact.
          if (!await _journal.exists()) await deleteBackupEntity(stage.path);
          rethrow;
        }
      }
      final journal = jsonDecode(await _journal.readAsString()) as Map;
      final name = journal['stage'] as String;
      if (journal['id'] != id ||
          !name.startsWith('.transfer-') ||
          p.basename(name) != name) {
        throw StateError('Storage transfer journal mismatch.');
      }
      final staged = p.join(install.path, name);
      await requireNoLinks(staged);
      final beforeRename = await _occupied(staged);
      if (resuming) {
        final prepared = beforeRename ? staged : _target;
        if (!mapEquals(journal['original'] as Map?,
                await _databaseHashes(_source, resources)) ||
            !mapEquals(journal['prepared'] as Map?,
                await _databaseHashes(prepared, resources))) {
          throw StateError('Database changed during an interrupted transfer.');
        }
      }
      if (beforeRename) {
        await _checkMarker(staged, id);
        if (await _occupied(_target)) {
          throw StateError('Storage destination is occupied.');
        }
        await _publishFolder(staged, _target);
      }
      await _checkMarker(_target, id);
      await _store
          .save(StorageLayout(installationId: id, defaultDataRoot: _target));
    }
    // Completion can be replayed after a power loss, including after commit.
    await bootstrap.syncInstallerHints(
        StorageLayout(installationId: id, defaultDataRoot: _target));
    final before = await preferences.read();
    await preferences.replace({
      for (final item in before.entries)
        item.key: mapping.relocatePreference(item.value)
    });
    if (await _occupied(_source)) {
      await _checkMarker(_source, id);
      if (await _occupied(previous)) {
        throw StateError('Recovery location is occupied.');
      }
      await Directory(previous).parent.create(recursive: true);
      await _publishFolder(_source, previous);
    }
    await _checkMarker(previous, id);
    if (await _journal.exists()) await _journal.delete();
    await _request.delete();
    return true;
  }

  // A Windows scanner may briefly hold a handle after the last read.
  // Never use a copy-and-delete fallback or replace an existing directory.
  static Future<void> _publishFolder(String source, String destination) async {
    for (var attempt = 0;; attempt++) {
      await requireNoLinks(source);
      await requireNoLinks(destination);
      if (await _occupied(destination)) {
        throw StateError('Transfer destination is no longer empty.');
      }
      try {
        await Directory(source).rename(destination);
        return;
      } on FileSystemException catch (error) {
        if (!Platform.isWindows ||
            attempt >= 5 ||
            !const {5, 32, 33}.contains(error.osError?.errorCode)) {
          rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 80 << attempt));
      }
    }
  }

  static Future<Map<String, String>> _databaseHashes(
      String folder, List<BackupResource> resources) async {
    final hashes = <String, String>{};
    for (final db in resources) {
      for (final suffix in ['', '-wal', '-journal']) {
        final key = p.basename(db.path) + suffix;
        final file = File(p.join(folder, key));
        await requireNoLinks(file.path);
        if (await file.exists()) hashes[key] = await backupFileHash(file);
      }
    }
    return hashes;
  }

  static Future<bool> _occupied(String path) async =>
      await FileSystemEntity.type(path, followLinks: false) !=
      FileSystemEntityType.notFound;

  static Future<void> _checkMarker(String root, String id) async {
    final marker = File(p.join(root, StorageLayoutStore.markerName));
    await requireNoLinks(marker.path);
    if ((await marker.readAsString()).trim() != id) {
      throw StateError('Storage identity mismatch.');
    }
  }

  static void _prepareDatabases(String stage, List<BackupResource> resources,
      BackupReferenceRelocator mapping) {
    for (final resource in resources) {
      final file = File(p.join(stage, p.basename(resource.path)));
      if (!file.existsSync()) {
        continue;
      }
      mapping.relocateDatabase(file);
      final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        BackupDatabaseSnapshot.verify(db, resource);
      } finally {
        db.dispose();
      }
    }
  }
}
