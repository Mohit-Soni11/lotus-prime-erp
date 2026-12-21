import 'dart:io';
import '../../../../core/storage/company_workspace.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../data/backup_locations.dart';
import '../data/backup_file_safety.dart';

/// Only the installed release may register an interactive, current-user job.
class WindowsBackupTask {
  static const argument = '--scheduled-backup';
  static bool get supported =>
      !CompanyWorkspace.active.secondary &&
      Platform.isWindows &&
      kReleaseMode &&
      p.basename(File(Platform.resolvedExecutable).parent.path).toLowerCase() ==
          'application';
  static Future<String> identity(BackupLocations paths) async {
    final path = p.join(paths.root.parent.path, 'storage-id.txt');
    await requireNoLinks(path);
    final id = (await File(path).readAsString()).trim();
    if (!RegExp(r'^[a-zA-Z0-9_-]{16,64}$').hasMatch(id)) {
      throw StateError(
          'Could not verify the installation for scheduled backup.');
    }
    return id;
  }

  static Future<File> _marker(BackupLocations paths) async => File(
      p.join(paths.root.path, 'scheduled-${await identity(paths)}.enabled'));

  static Future<bool> enabled(BackupLocations paths) async {
    if (!supported) return false;
    final marker = await _marker(paths);
    return await marker.exists() &&
        p.equals(await marker.readAsString(), Platform.resolvedExecutable);
  }

  static Future<void> configure(BackupLocations paths, bool enable) async {
    if (!supported) {
      throw StateError('Install Lotus ERP before using Windows scheduling.');
    }
    final marker = await _marker(paths);
    await requireNoLinks(marker.path);
    final id = await identity(paths);
    final task = 'Lotus ERP Backup $id';
    final executable = Platform.resolvedExecutable;
    final cmd =
        p.join(Platform.environment['SystemRoot']!, 'System32', 'schtasks.exe');
    if (!enable && await marker.exists()) await marker.delete();
    final result = await Process.run(
        cmd,
        enable
            ? [
                '/Create',
                '/TN',
                task,
                '/SC',
                'MINUTE',
                '/MO',
                '5',
                '/IT',
                '/RL',
                'LIMITED',
                '/TR',
                '"$executable" $argument',
                '/F',
              ]
            : ['/Delete', '/TN', task, '/F']);
    if (result.exitCode != 0) {
      throw StateError(
          'Windows could not update the Lotus ERP schedule. Check Task Scheduler permissions.');
    }
    if (enable) await marker.writeAsString(executable, flush: true);
  }
}
