import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../../core/storage/app_temporary_files.dart';
import '../../../../core/storage/cache_maintenance.dart';
import '../../backup_restore/application/backup_coordinator.dart';
import '../../backup_restore/data/backup_file_safety.dart';
import '../../backup_restore/data/backup_locations.dart';
import '../../backup_restore/domain/backup_record.dart';

class StorageSummary {
  const StorageSummary(this.databases, this.bytes, this.cache, this.days,
      this.archive, this.archiveMatches, this.backupBytes);
  final Map<String, String> databases;
  final int bytes;
  final CacheReport cache;
  final int days;
  final BackupRecord? archive;
  final bool? archiveMatches;
  final int backupBytes;
}

class StorageInspector {
  StorageInspector(this.backup, this.cache);
  final BackupCoordinator backup;
  final CacheMaintenance cache;

  Future<StorageSummary> inspect({
    void Function(StorageSummary)? onLocalReady,
  }) async {
    // These checks only read files on this PC. Backup operations still use
    // their own authorization before any upload, restore or settings change.
    await (backup.requireLocalOwner ?? backup.requireOwner)();
    checkAvailable();
    final days = await cache.days();
    final local = backup.records.where((item) => item.localPath != null);
    final latest = local.firstOrNull;
    final size = local.fold<int>(0, (n, r) => n + r.size);
    final (summary, matches) = await (
      _localSummary(days, latest, size, onLocalReady),
      _checkArchive(latest),
    ).wait;
    return StorageSummary(summary.databases, summary.bytes, summary.cache, days,
        latest, matches, size);
  }

  void checkAvailable() {
    if (backup.busy || backup.restorePending) {
      throw StateError(
          'Please finish the backup or restore before checking storage.');
    }
    if (backup.settings == null) {
      throw StateError(
          'Backup settings are unavailable. Try again in a moment.');
    }
  }

  Future<StorageSummary> _localSummary(int days, BackupRecord? latest, int size,
      void Function(StorageSummary)? onLocalReady) async {
    final (report, status) = await (
      cache.files.inspect(maxAge: Duration(days: days)),
      Isolate.run(_DatabaseChecks(backup.locations.resources).run),
    ).wait;
    final summary =
        StorageSummary(status.$1, status.$2, report, days, latest, null, size);
    if (latest != null) onLocalReady?.call(summary);
    return summary;
  }

  static Future<bool?> _checkArchive(BackupRecord? latest) async {
    if (latest == null) return null;
    // Keep the streaming checksum off the Flutter UI isolate.
    return Isolate.run(() async {
      final file = File(latest.localPath!);
      try {
        await requireNoLinks(file.path);
        return await file.exists() &&
            await file.length() == latest.size &&
            await backupFileHash(file) == latest.sha256;
      } on FileSystemException {
        return false;
      } on StateError {
        return false;
      }
    });
  }
}

class _DatabaseChecks {
  const _DatabaseChecks(this.resources);
  final List<BackupResource> resources;
  (Map<String, String>, int) run() {
    final checks = <String, String>{};
    var bytes = 0;
    for (final item in resources.where((item) => item.isDatabase)) {
      final file = File(item.path);
      final name = p.basename(file.path);
      if (!file.existsSync()) {
        checks[name] = 'File unavailable';
        continue;
      }
      Database? db;
      try {
        bytes += file.lengthSync();
        db = sqlite3.open(file.path, mode: OpenMode.readOnly);
        db.execute('PRAGMA query_only=ON');
        db.execute('PRAGMA busy_timeout=1500');
        final ok = db.select('PRAGMA quick_check(1)').first.values.first ==
                'ok' &&
            db.select('SELECT 1 FROM pragma_foreign_key_check LIMIT 1').isEmpty;
        checks[name] = ok ? 'Checks passed' : 'Review required';
      } on SqliteException {
        checks[name] = 'Could not check';
      } finally {
        db?.dispose();
      }
    }
    return (checks, bytes);
  }
}
