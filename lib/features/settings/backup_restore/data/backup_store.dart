import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/backup_record.dart';
import '../domain/backup_schedule.dart';
import 'backup_locations.dart';
import 'backup_file_safety.dart';

Future<void> writeBackupJson(File file, Object value) async {
  await file.parent.create(recursive: true);
  final pending = File('${file.path}.pending');
  await pending.writeAsString(jsonEncode(value), flush: true);
  // File.rename replaces an existing regular destination on supported desktops.
  await renameBackupEntity(pending.path, file.path);
}

abstract interface class BusinessPreferences {
  Future<Map<String, Object>> read();
  Future<void> replace(Map<String, Object> values);
}

class SharedBusinessPreferences implements BusinessPreferences {
  bool _included(String key) =>
      !key.startsWith('backup.') &&
      !key.startsWith('cache.') &&
      !key.startsWith('temp.') &&
      !key.startsWith('debug.') &&
      !key.contains('owner_session') &&
      !key.contains('access_token') &&
      !key.contains('refresh_token');
  @override
  Future<Map<String, Object>> read() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys().where(_included))
        if (prefs.get(key) != null) key: prefs.get(key)!
    };
  }

  @override
  Future<void> replace(Map<String, Object> values) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where(_included).toList()) {
      if (!values.containsKey(key) && !await prefs.remove(key)) {
        throw StateError('Could not restore application preferences.');
      }
    }
    for (final item in values.entries.where((entry) => _included(entry.key))) {
      final value = item.value;
      final saved = switch (value) {
        bool value => await prefs.setBool(item.key, value),
        int value => await prefs.setInt(item.key, value),
        double value => await prefs.setDouble(item.key, value),
        String value => await prefs.setString(item.key, value),
        List value when value.every((item) => item is String) =>
          await prefs.setStringList(item.key, value.cast<String>()),
        _ => throw const FormatException(
            'Unsupported preference value in backup.'),
      };
      if (!saved) throw StateError('Could not save restored preferences.');
    }
    await prefs.reload();
  }
}

class BackupStore {
  BackupStore(this.locations);
  final BackupLocations locations;
  String? warning;
  File get _settings => File(p.join(locations.root.path, 'settings.json'));
  File get _catalog => File(p.join(locations.root.path, 'catalog.json'));
  Future<BackupSettings> settings() async {
    if (!await _settings.exists() && !await _catalog.exists()) {
      return BackupSettings(
          localFolder: locations.local.path,
          schedule: const BackupSchedule(frequency: BackupFrequency.daily));
    }
    return _read(
        _settings,
        (value) => BackupSettings.fromJson(
            Map<String, dynamic>.from(value as Map), locations.local.path),
        BackupSettings(localFolder: locations.local.path));
  }

  Future<void> afterFreshRestore(DateTime sourceDate, DateTime installedAt,
      {String? projectFolder}) async {
    final current = await settings();
    if (warning != null) return;
    String? folder;
    if (projectFolder != null &&
        p.equals(current.localFolder, locations.local.path)) {
      try {
        locations.validateDestination(projectFolder);
        await requireNoLinks(projectFolder);
        final dir = Directory(projectFolder);
        if (await dir.exists()) {
          // Check the selected destination without modifying any archive.
          final probe = await dir.createTemp('.lotus-folder-check-');
          await probe.delete();
          folder = dir.path;
        }
      } on FileSystemException {
        // A disconnected or read-only drive must not prevent recovery.
      } on StateError {
        // Protected directories and links are never imported.
      }
    }
    final schedule = current.schedule;
    final startHere =
        schedule.startedAt == null && schedule.lastCompletedAt == null;
    await saveSettings(current.copyWith(
      localFolder: folder,
      restoredFrom: sourceDate,
      schedule: startHere
          ? BackupSchedule.fromJson({
              ...schedule.toJson(),
              'startedAt': installedAt.toUtc().toIso8601String(),
            })
          : schedule,
    ));
  }

  Future<void> saveSettings(BackupSettings settings) =>
      writeBackupJson(_settings, settings.toJson());
  File get _publishing =>
      File(p.join(locations.root.path, 'publish-latest.json'));

  // Publish only an already verified archive. A separate file is
  // kept until the replacement is ready. Never overwrite an external copy.
  Future<BackupRecord> publish(BackupRecord record) async {
    final source = record.localPath;
    if (!record.rolling || source == null) {
      await put(record);
      return record;
    }
    final items = await records();
    final previous = items
        .where((r) =>
            r.rotationGroup == record.rotationGroup &&
            r.localRequested == record.localRequested &&
            (r.missingMediaCount == 0) == (record.missingMediaCount == 0) &&
            BackupRecord.managedName(r.name) &&
            r.localPath != null &&
            p.equals(p.dirname(r.localPath!), p.dirname(source)))
        .firstOrNull;
    if (previous?.id == record.id) {
      await put(record);
      return record;
    }
    final folder = p.dirname(source);
    final targetName =
        previous?.name ?? 'Lotus-ERP-Latest-${record.id}.lotusbackup';
    final target = File(p.join(folder, targetName));
    locations.validateDestination(folder);
    if (!BackupRecord.managedName(targetName) ||
        (previous != null && !p.equals(previous.localPath!, target.path)) ||
        !p.equals(p.dirname(target.path), folder)) {
      throw StateError(
          'Unexpected backup destination. Choose a different folder.');
    }
    await requireNoLinks(source);
    await requireNoLinks(target.path);
    if (previous != null && !record.createdAt.isAfter(previous.createdAt)) {
      throw StateError(
          'Check the PC clock before replacing the current backup.');
    }
    if (await target.exists() &&
        (previous == null || await backupFileHash(target) != previous.sha256)) {
      // Leave changed or damaged files untouched and start a new managed file.
      final separate =
          File(p.join(folder, 'Lotus-ERP-Latest-${record.id}.lotusbackup'));
      await requireNoLinks(separate.path);
      if (await separate.exists()) {
        throw StateError('This backup name is already in use.');
      }
      return _publishFile(record, separate, items);
    }
    return _publishFile(record, target, items);
  }

  Future<BackupRecord> _publishFile(
      BackupRecord record, File target, List<BackupRecord> items) async {
    final next = record.atLocalPath(target.path, p.basename(target.path));
    final file = File(record.localPath!);
    if (await backupFileHash(file) != record.sha256) {
      throw StateError(
          'Backup changed before publication. The previous backup is unchanged.');
    }
    await writeBackupJson(
        _publishing, {'next': next.toJson(), 'source': record.toJson()});
    await renameBackupEntity(file.path, target.path);
    await _commitPublished(items, next);
    return next;
  }

  Future<void> _commitPublished(
      List<BackupRecord> items, BackupRecord next) async {
    items.removeWhere((r) =>
        r.id == next.id ||
        (r.rotationGroup == next.rotationGroup &&
            r.localPath != null &&
            p.equals(r.localPath!, next.localPath!)));
    items.add(next);
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await replaceCatalog(items);
    await _publishing.delete();
  }

  Future<List<BackupRecord>> records() async {
    final items = await _read(
        _catalog,
        (value) => (value as List)
            .map((item) =>
                BackupRecord.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList(),
        <BackupRecord>[]);
    if (await _publishing.exists()) {
      // After a power loss the rename may or may not have happened. Reindex
      // the verified bytes wherever they landed, without moving any files.
      final state = jsonDecode(await _publishing.readAsString()) as Map;
      for (final field in ['next', 'source']) {
        final r = BackupRecord.fromJson(state[field] as Map<String, dynamic>);
        if (!r.rolling ||
            r.localPath == null ||
            p.basename(r.localPath!) != r.name) {
          continue;
        }
        final file = File(r.localPath!);
        await requireNoLinks(file.path);
        if (await file.exists() && await backupFileHash(file) == r.sha256) {
          await _commitPublished(items, r);
          break;
        }
      }
      if (await _publishing.exists()) {
        throw StateError(
            'Reconnect the local backup folder to finish the interrupted backup.');
      }
    }
    items.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return items;
  }

  Future<T> _read<T>(File file, T Function(Object?) parse, T fallback) async {
    if (!await file.exists()) return fallback;
    try {
      return parse(jsonDecode(await file.readAsString()));
    } on FormatException {
      await _preserveDamagedMetadata(file);
      return fallback;
    } on TypeError {
      await _preserveDamagedMetadata(file);
      return fallback;
    }
  }

  Future<void> _preserveDamagedMetadata(File file) async {
    await file.rename(
        '${file.path}.unreadable-${DateTime.now().microsecondsSinceEpoch}');
    warning =
        'Backup settings or history could not be read and were preserved for recovery. Your business data and backup files are unchanged. Choose your backup folder or use Restore Local File.';
  }

  Future<void> replaceCatalog(List<BackupRecord> items) =>
      writeBackupJson(_catalog, items.map((item) => item.toJson()).toList());

  Future<void> put(BackupRecord record) async {
    final items = await records();
    items.removeWhere((item) => item.id == record.id);
    items.add(record);
    items.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    await replaceCatalog(items);
  }
}
