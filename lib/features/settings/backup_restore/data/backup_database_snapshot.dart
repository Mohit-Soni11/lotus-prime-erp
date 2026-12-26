import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'backup_locations.dart';
import 'backup_file_safety.dart';

abstract final class BackupDatabaseSnapshot {
  static Future<void> capture(
      BackupLocations locations, Directory workspace) async {
    final guards = <Database>[];
    final readers = <BackupResource, Database>{};
    try {
      for (final resource in locations.resources.where((r) => r.isDatabase)) {
        await requireNoLinks(resource.path);
        if (!await File(resource.path).exists()) {
          throw StateError(
              'Complete account and shop setup before creating a backup.');
        }
        final guard = sqlite3.open(resource.path);
        guards.add(guard);
        guard.execute('PRAGMA busy_timeout=5000');
        guard.execute('BEGIN IMMEDIATE');
      }
      for (final resource in locations.resources.where((r) => r.isDatabase)) {
        final source = sqlite3.open(resource.path, mode: OpenMode.readOnly);
        readers[resource] = source;
        source.execute('PRAGMA busy_timeout=5000');
        source.execute('BEGIN');
        source.select('SELECT count(*) FROM sqlite_master');
      }
      // Pin both read snapshots together, then let WAL writers continue while copying.
      for (final guard in guards) {
        guard.execute('ROLLBACK');
      }
      for (final entry in readers.entries) {
        final resource = entry.key;
        final source = entry.value;
        Database? destination;
        try {
          final target = File(p.join(
              workspace.path, 'payload', resource.id, 'database.sqlite'));
          await target.parent.create(recursive: true);
          destination = sqlite3.open(target.path);

          // The driver pauses 250 ms between steps. Its default of five pages
          // adds ~12 seconds per MiB, including during pre-restore rollback.
          // Copy in ~16 MiB steps (4 KiB pages) on the pinned read snapshot.
          await source.backup(destination, nPage: 4096).drain<void>();
          source.execute('ROLLBACK');
          destination.execute('PRAGMA journal_mode=DELETE');
          verify(destination, resource);
        } finally {
          destination?.dispose();
        }
      }
    } finally {
      for (final reader in readers.values) {
        reader.dispose();
      }
      for (final guard in guards.reversed) {
        guard.dispose();
      }
    }
  }

  static int version(File file) {
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      return db.select('PRAGMA user_version').single.values.single as int;
    } finally {
      db.dispose();
    }
  }

  static void verify(Database database, BackupResource resource) {
    if (database.select('PRAGMA integrity_check').single.values.single !=
        'ok') {
      throw const FormatException('A database failed its integrity check.');
    }
    if (database.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw const FormatException('A database contains broken record links.');
    }
    final version =
        database.select('PRAGMA user_version').single.values.single as int;
    if (version < 1 || version > resource.schemaVersion!) {
      throw StateError(
          'This backup requires a newer version of Lotus ERP. Update the software first.');
    }
    final table = resource.id == 'business' ? 'bills' : 'local_owner_account';
    if (database.select('SELECT 1 FROM sqlite_master WHERE type=? AND name=?',
        ['table', table]).isEmpty) {
      throw const FormatException(
          'The database does not contain the expected Lotus ERP records.');
    }
  }
}
