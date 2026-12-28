import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'backup_archive_validator.dart';
import 'backup_file_safety.dart';
import 'backup_issued_document_inventory.dart';
import 'backup_locations.dart';
import 'backup_media_inventory.dart';
import 'backup_store.dart';
import 'restore_balances.dart';

/// Compare business contents, not the clock, SQLite file timestamps, or
/// application version. Always take the baseline from the verified archive.
class BackupMovement {
  const BackupMovement(this.locations, this.key);
  static const version = 'v3:';
  static bool isLegacy(String id) =>
      !id.startsWith(version) && !id.startsWith('v2:');
  final BackupLocations locations;
  final String key;

  static Future<String> stamp(
      BackupLocations locations, BusinessPreferences preferences) async {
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

  String _digest(Map<String, Object> preferences, Map<String, String> files,
      String Function(BackupResource) path,
      {bool legacy = false, bool previous = false}) {
    // Opening the dashboard and requesting a close update these tracking
    // tables automatically. Keep them in the archive and in restore checks,
    // but only count actual saved closing snapshots as business changes.
    const tracking = {
      'notification_acknowledgements',
      'business_day_sessions',
      'business_day_exit_requests',
    };
    final databases = <String, String>{
      for (final resource in locations.resources.where((r) => r.isDatabase))
        resource.id: RestoreBalances.databaseFingerprint(path(resource),
            ignoreEmptySessionClosures:
                !legacy && !previous && resource.id == 'business',
            exclude: !legacy && resource.id == 'business'
                ? tracking
                : const {'notification_acknowledgements'}),
    };
    final contents = jsonEncode([
      legacy ? 'lotus-movement-v1' : 'lotus-movement-v2',
      SplayTreeMap.of(databases),
      SplayTreeMap.of(preferences),
      SplayTreeMap.of(files),
    ]);
    final digest = Hmac(sha256, utf8.encode(key))
        .convert(utf8.encode(contents))
        .toString();
    if (legacy) return digest;
    return previous ? 'v2:$digest' : '$version$digest';
  }

  Future<String> saved(VerifiedBackup backup) async {
    final prefs = File(p.join(backup.directory.path, 'preferences.json'));
    final preferences =
        Map<String, Object>.from(jsonDecode(await prefs.readAsString()) as Map);
    final databases = {
      for (final resource in locations.resources.where((r) => r.isDatabase))
        'payload/${resource.id}/database.sqlite'
    };
    final files = <String, String>{};
    for (final item in (backup.manifest['files'] as List).cast<Map>()) {
      final name = item['path'] as String;
      if (name.startsWith('payload/') && !databases.contains(name)) {
        files[name] = item['sha256'] as String;
      }
    }
    return _digest(preferences, files, backup.resourcePath);
  }

  Future<bool> matchesCurrent(
      String baseline, Map<String, Object> prefs) async {
    if (isLegacy(baseline)) {
      return baseline == await current(prefs, legacy: true);
    }
    if (baseline.startsWith('v2:')) {
      // v2 included an empty closure table, but some backups predate its creation.
      if (baseline == await current(prefs, previous: true)) return true;
      return baseline.substring(3) ==
          (await current(prefs)).substring(version.length);
    }
    return baseline == await current(prefs);
  }

  Future<String> current(Map<String, Object> preferences,
      {bool legacy = false, bool previous = false}) async {
    final files = <String, String>{};
    for (final resource in locations.resources) {
      await requireNoLinks(resource.path);
      if (resource.isDatabase) continue;
      final folder = Directory(resource.path);
      String name(String relative) =>
          'payload/${resource.id}/${relative.replaceAll(p.separator, '/')}';
      if (await folder.exists()) {
        await for (final entity
            in folder.list(recursive: true, followLinks: false)) {
          if (entity is Link) throw StateError('Linked backup folder.');
          if (entity is! File || ignoredBackupFile(p.basename(entity.path))) {
            continue;
          }
          files[name(p.relative(entity.path, from: folder.path))] =
              await backupFileHash(entity);
        }
      }
      if (resource.id == 'issued_invoices') {
        await for (final entry in const BackupIssuedDocumentInventory()
            .legacyFiles(locations.legacyIssuedInvoicesPath, folder)) {
          files[name(entry.relative)] = await backupFileHash(entry.source);
        }
      }
    }
    final media = BackupMediaInventory();
    await media.scan(locations, preferences);
    for (final entry in media.external.entries) {
      files['payload/external_media/${entry.value}'] =
          await backupFileHash(File(entry.key));
    }
    // Read all committed rows last, including recent WAL transactions.
    return _digest(preferences, files, (resource) => resource.path,
        legacy: legacy, previous: previous);
  }
}
