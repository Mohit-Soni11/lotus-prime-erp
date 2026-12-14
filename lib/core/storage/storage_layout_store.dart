import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'storage_layout.dart';

/// Reads the small location manifest; business records remain on selected roots.
final class StorageLayoutStore {
  const StorageLayoutStore(this.manifest);

  static const markerName = '.lotus-storage-id';
  final File manifest;

  Future<StorageLayout?> read() async {
    if (!await manifest.exists()) {
      final previous = File('${manifest.path}.previous');
      if (!await previous.exists()) return null;
      await previous.rename(manifest.path);
    }
    final decoded = jsonDecode(await manifest.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Storage layout is damaged.');
    }
    return StorageLayout.fromJson(decoded);
  }

  Future<void> save(StorageLayout layout) async {
    await manifest.parent.create(recursive: true);
    final pending = File('${manifest.path}.pending');
    final previous = File('${manifest.path}.previous');
    if (!await manifest.exists() && await previous.exists()) {
      await previous.rename(manifest.path);
    }
    await pending.writeAsString(jsonEncode(layout.toJson()), flush: true);
    if (await previous.exists()) await previous.delete();
    if (await manifest.exists()) await manifest.rename(previous.path);
    try {
      await pending.rename(manifest.path);
    } catch (_) {
      if (await previous.exists()) await previous.rename(manifest.path);
      rethrow;
    }
    if (await previous.exists()) await previous.delete();
  }

  /// Never creates a replacement directory when a configured drive is absent.
  Future<bool> isAvailable(StorageLayout layout, String module) async {
    final root = Directory(layout.rootFor(module));
    try {
      await _rejectLinkedPath(root.path);
    } on StateError {
      return false;
    }
    if (!await root.exists()) return false;
    final marker = File(p.join(root.path, markerName));
    if (!await marker.exists()) return false;
    try {
      return (await marker.readAsString()).trim() == layout.installationId;
    } on FileSystemException {
      return false;
    }
  }

  /// Claims only an empty folder on a currently connected volume.
  Future<void> claimFreshRoot(StorageLayout layout, String module) async {
    final root = Directory(layout.rootFor(module));
    await _rejectLinkedPath(root.path);
    final volume = Directory(p.rootPrefix(root.path));
    if (!await volume.exists()) {
      throw StateError('The selected storage drive is not connected.');
    }
    final type = await FileSystemEntity.type(root.path, followLinks: false);
    if (type == FileSystemEntityType.link) {
      throw StateError('A linked storage folder cannot be claimed.');
    }
    if (await root.exists()) {
      final marker = File(p.join(root.path, markerName));
      if (await marker.exists()) {
        if (await isAvailable(layout, module)) return;
        throw StateError('This folder belongs to another installation.');
      }
      if (!(await root.list(followLinks: false).isEmpty)) {
        throw StateError('Choose an empty storage folder.');
      }
    } else {
      await root.create(recursive: true);
    }
    await File(p.join(root.path, markerName))
        .writeAsString(layout.installationId, flush: true);
  }

  Future<void> _rejectLinkedPath(String path) async {
    var candidate = p.normalize(path);
    final volume = p.rootPrefix(candidate);
    while (!p.equals(candidate, volume)) {
      if (await FileSystemEntity.type(candidate, followLinks: false) ==
          FileSystemEntityType.link) {
        throw StateError('A linked storage path cannot be used.');
      }
      candidate = p.dirname(candidate);
    }
  }
}
