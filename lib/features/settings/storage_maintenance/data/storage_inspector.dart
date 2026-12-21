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

  Future<StorageSummary> inspect() async {
    await backup.requireOwner();
    final days = await cache.days();
    final report = await cache.files.inspect(maxAge: Duration(days: days));
    final records = backup.records;
    final latest = records.where((item) => item.localPath != null).firstOrNull;
    final status =
        await Isolate.run(_DatabaseChecks(backup.locations.resources).run);
    bool? matches;
    if (latest != null) {
      final file = File(latest.localPath!);
      try {
        await requireNoLinks(file.path);
        matches = await file.exists() &&
            await file.length() == latest.size &&
            await backupFileHash(file) == latest.sha256;
      } on FileSystemException {
        matches = false;
      } on StateError {
        matches = false;
      }
    }
    return StorageSummary(
        status.$1,
        status.$2,
        report,
        days,
        latest,
        matches,
        records
            .where((r) => r.localPath != null)
            .fold<int>(0, (n, r) => n + r.size));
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
