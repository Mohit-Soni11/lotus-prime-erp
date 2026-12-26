// Opt-in, read-only preflight for a project-to-installer migration on Windows.
// No vault, network, archive decryption, or application bootstrap.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/company_snapshot.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/project_backup_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_file_safety.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
      'installed workspace is vacant and latest project archive matches catalog',
      () async {
    final local = Platform.environment['LOCALAPPDATA']!;
    final installed = p.join(local, 'Lotus ERP');
    final path =
        (await File(p.join(installed, 'storage-root.txt')).readAsString())
            .trim();
    expect(p.isAbsolute(path), isTrue);
    final root = Directory(path);
    final locations = BackupLocations.forDirectories(
        documents: root,
        shop: root,
        support: root,
        root: Directory(p.join(installed, 'Backups')));
    final snapshot = CompanySnapshot(locations, SharedBusinessPreferences(),
        () => throw StateError('Preflight must not request archive keys'));
    await snapshot.requireVacantForRecovery();
    final project = await ProjectBackupRecovery.latest(
        Directory(p.join(local, 'Lotus ERP Development', 'Backups')));
    expect(project, isNotNull);
    expect(
        await backupFileHash(project!.file) == project.record.sha256, isTrue);
  }, skip: !Platform.isWindows);
}
