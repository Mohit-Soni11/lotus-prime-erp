import 'dart:io';

import 'package:path/path.dart' as p;

/// Disposable output only. Business records, backups and credentials stay out
/// of this directory so Windows temporary-file cleanup cannot erase them.
final class AppTemporaryFiles {
  AppTemporaryFiles({Directory? systemTemp})
      : root = Directory(p.join(
          (systemTemp ?? _windowsTempOrSystem()).path,
          'Lotus ERP Cache',
        ));

  static Directory _windowsTempOrSystem() {
    final selected = Platform.isWindows ? Platform.environment['TEMP'] : null;
    return selected == null || selected.trim().isEmpty
        ? Directory.systemTemp
        : Directory(selected);
  }

  final Directory root;

  static const shares = 'Shares';
  static const imageEdits = 'ImageEdits';
  static const cloudDownloads = 'CloudDownloads';
  static const categories = {shares, imageEdits, cloudDownloads};

  Future<Directory> createSession(String category) async {
    if (!categories.contains(category)) {
      throw ArgumentError.value(category, 'category', 'Unknown cache category');
    }
    await root.create(recursive: true);
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException(
          'Temporary cache root is not a directory');
    }
    final parent = Directory(p.join(root.path, category));
    await parent.create(recursive: true);
    if (await FileSystemEntity.type(parent.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException(
          'Temporary cache path is not a directory');
    }
    return parent.createTemp('session_');
  }

  Future<File> writeShare(String fileName, List<int> bytes) async {
    if (fileName.isEmpty ||
        p.basename(fileName) != fileName ||
        fileName == '.' ||
        fileName == '..') {
      throw ArgumentError.value(
          fileName, 'fileName', 'Invalid attachment name');
    }
    final session = await createSession(shares);
    final file = File(p.join(session.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Runs at startup, never while a share or crop operation is in progress.
  /// Only recognized session folders older than [maxAge] are removed.
  Future<void> pruneExpired({
    Duration maxAge = const Duration(days: 1),
    DateTime? now,
  }) async {
    final cutoff = (now ?? DateTime.now()).subtract(maxAge);
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return;
    }
    for (final category in categories) {
      final parent = Directory(p.join(root.path, category));
      if (await FileSystemEntity.type(parent.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        continue;
      }
      await for (final entity in parent.list(followLinks: false)) {
        if (entity is! Directory ||
            !p.basename(entity.path).startsWith('session_')) {
          continue;
        }
        if (await FileSystemEntity.type(entity.path, followLinks: false) !=
            FileSystemEntityType.directory) {
          continue;
        }
        try {
          if ((await entity.stat()).modified.isBefore(cutoff)) {
            await _deleteTree(entity);
          }
        } on FileSystemException {
          // Another process may still use a temporary attachment.
        }
      }
    }
  }

  Future<void> _deleteTree(Directory directory) async {
    await for (final child in directory.list(followLinks: false)) {
      final type = await FileSystemEntity.type(child.path, followLinks: false);
      if (type == FileSystemEntityType.directory) {
        await _deleteTree(Directory(child.path));
      } else if (type == FileSystemEntityType.file) {
        await File(child.path).delete();
      } else if (type == FileSystemEntityType.link) {
        await Link(child.path).delete();
      }
    }
    await directory.delete();
  }
}
