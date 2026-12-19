import 'dart:io';

import '../data/backup_archive_service.dart';
import '../data/backup_locations.dart';
import '../data/backup_restore_service.dart';
import '../data/backup_store.dart';
import '../domain/backup_record.dart';

// Isolate jobs carry only data. Bound methods avoid capturing the coordinator,
// its UI listeners, and platform services through a nested closure.
class BackupJobLocations {
  BackupJobLocations(BackupLocations locations)
      : rootPath = locations.root.path,
        legacyIssuedInvoicesPath = locations.legacyIssuedInvoicesPath,
        resources = [
          for (final resource in locations.resources)
            (resource.id, resource.path, resource.schemaVersion),
        ];

  final String rootPath;
  final String? legacyIssuedInvoicesPath;
  final List<(String, String, int?)> resources;

  BackupLocations materialize() => BackupLocations(
        root: Directory(rootPath),
        legacyIssuedInvoicesPath: legacyIssuedInvoicesPath,
        resources: [
          for (final (id, path, schemaVersion) in resources)
            BackupResource(id, path, schemaVersion: schemaVersion),
        ],
      );
}

class CreateLocalBackupJob {
  CreateLocalBackupJob(BackupLocations locations, this.folder, this.preferences,
      {this.key})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String folder;
  final String? key;
  final Map<String, Object> preferences;

  Future<BackupRecord> call() =>
      BackupArchiveService(locations.materialize(), key: key)
          .create(folder, preferences);
}

class VerifyLocalBackupJob {
  VerifyLocalBackupJob(BackupLocations locations, this.filePath, {this.key})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String filePath;
  final String? key;

  Future<VerifiedBackup> call() =>
      BackupArchiveService(locations.materialize(), key: key)
          .verify(File(filePath));
}

class PrepareLocalRestoreJob {
  PrepareLocalRestoreJob(BackupLocations locations, this.filePath,
      {this.key, this.recoveryKey, this.expectedId})
      : locations = BackupJobLocations(locations);

  final BackupJobLocations locations;
  final String filePath;
  final String? key;

  final String? recoveryKey;
  final String? expectedId;
  Future<void> call() => BackupRestoreService(
        locations.materialize(),
        SharedBusinessPreferences(),
        clearSession: () async {},
        key: key,
      ).prepare(File(filePath),
          recoveryKey: recoveryKey, expectedId: expectedId);
}
