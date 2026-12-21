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
    return parent.createTemp(_prefix);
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

  static const _prefix = 'session_lotus_v1_';

  Future<void> pruneExpired({
    Duration maxAge = const Duration(days: 1),
    DateTime? now,
  }) async {
    await inspect(maxAge: maxAge, now: now, clean: true);
  }

  /// Only app-created, flat sessions with expected contents are disposable.
  /// No recursive deletion, link traversal or cleanup of active work.
  Future<CacheReport> inspect({
    Duration maxAge = const Duration(days: 1),
    DateTime? now,
    bool clean = false,
  }) async {
    final cutoff = (now ?? DateTime.now()).subtract(
        maxAge < const Duration(hours: 1) ? const Duration(hours: 1) : maxAge);
    final bytes = {for (final category in categories) category: 0};
    var eligible = 0;
    var removed = 0;
    var skipped = 0;
    if (await _directory(root)) {
      for (final category in categories) {
        final parent = Directory(p.join(root.path, category));
        if (!await _directory(parent)) continue;
        await for (final session in parent.list(followLinks: false)) {
          if (session is! Directory ||
              !p.basename(session.path).startsWith(_prefix)) {
            continue;
          }
          try {
            if (!await _directory(session)) continue;
            final files = <File>[];
            var expired = (await session.stat()).modified.isBefore(cutoff);
            var size = 0;
            var recognized = true;
            await for (final entry in session.list(followLinks: false)) {
              if (entry is! File || !_expected(category, entry.path)) {
                recognized = false;
                break;
              }
              final info = await entry.stat();
              expired = expired && info.modified.isBefore(cutoff);
              size += info.size;
              files.add(entry);
            }
            if (!recognized) {
              skipped++;
              continue;
            }
            bytes[category] = bytes[category]! + size;
            if (!expired) continue;
            eligible += size;
            if (!clean || !await _directory(session)) continue;
            for (final file in files) {
              if (await FileSystemEntity.type(file.path, followLinks: false) !=
                  FileSystemEntityType.file) {
                continue;
              }
              final stat = await file.stat();
              if (!stat.modified.isBefore(cutoff)) continue;
              await file.delete();
              removed += stat.size;
            }
            await session.delete();
          } on FileSystemException {
            skipped++;
          }
        }
      }
    }
    return CacheReport(bytes, eligible, removed, skipped);
  }

  static Future<bool> _directory(Directory dir) async =>
      await FileSystemEntity.type(dir.path, followLinks: false) ==
      FileSystemEntityType.directory;

  static bool _expected(String category, String path) {
    final name = p.basename(path).toLowerCase();
    return switch (category) {
      shares => name.endsWith('.pdf'),
      imageEdits => name.startsWith('crop_') && name.endsWith('.png'),
      cloudDownloads =>
        name.endsWith('.lotusbackup') || name.endsWith('.lotusbackup.pending'),
      _ => false,
    };
  }
}

class CacheReport {
  const CacheReport(this.bytes, this.eligible, this.removed, this.skipped);
  final Map<String, int> bytes;
  final int eligible;
  final int removed;
  final int skipped;
}
