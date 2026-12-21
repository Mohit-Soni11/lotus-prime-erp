import 'dart:io';
import 'dart:convert';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:lotus_erp/core/storage/app_temporary_files.dart';
import 'package:lotus_erp/core/storage/cache_maintenance.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/data/storage_inspector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/google_recovery_linker.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_schedule.dart';
import 'backup_restore_test_support.dart';
import 'google_drive_backup_test_support.dart';

class _FakeGoogleRecoveryLinker implements GoogleRecoveryLinker {
  bool linked = false;
  VerifiedGoogleIdentity? identity;

  @override
  Future<bool> isLinked(String? googleSubject) async => linked;

  @override
  Future<void> verifyPassword(String password) async {
    if (password != 'owner-password') throw StateError('Wrong password.');
  }

  @override
  Future<void> link(VerifiedGoogleIdentity value, String password) async {
    await verifyPassword(password);
    identity = value;
    linked = true;
  }

  @override
  Future<void> unlink() async {
    linked = false;
    identity = null;
  }
}

void main() {
  late BackupFixture fixture;
  late BackupCoordinator controller;
  late ReceivePort ownerPort;
  late bool uploadSucceeds;
  late _FakeGoogleRecoveryLinker recoveryLinker;
  setUp(() async {
    uploadSucceeds = false;
    recoveryLinker = _FakeGoogleRecoveryLinker();
    ownerPort = ReceivePort();
    fixture = BackupFixture(
        await Directory.systemTemp.createTemp('lotus-coordinator-'));
    await fixture.seed();
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (uri.path == '/v1/userinfo') {
        return backupJsonResponse({
          'email': 'owner@example.test',
          'sub': 'google-owner',
          'email_verified': true,
        });
      }
      if (!uploadSucceeds) {
        return const BackupHttpResponse(503, {}, Stream.empty());
      }
      if (uri.path == '/drive/v3/files') {
        return backupJsonResponse({'files': []});
      }
      if (uri.path == '/upload/drive/v3/files') {
        return backupJsonResponse({}, headers: {
          'location': 'https://www.googleapis.com/upload/session/test'
        });
      }
      if (uri.path == '/upload/session/test') {
        return backupJsonResponse({
          'id': 'verified-drive-backup',
          'md5Checksum': md5.convert(body).toString(),
          'size': '${body.length}'
        });
      }
      throw StateError('Unexpected Google Drive request: ${uri.path}');
    });
    controller = BackupCoordinator(
        locations: fixture.locations,
        store: BackupStore(fixture.locations),
        preferences: fixture.preferences,
        drive: GoogleDriveBackupService(
            auth: await connectedTestGoogle(http), http: http),
        restore: BackupRestoreService(fixture.locations, fixture.preferences,
            clearSession: () async {}),
        requireOwner: () async => ownerPort.sendPort.send(null),
        recoveryLinker: recoveryLinker);
    await controller.initialize();
  });
  tearDown(() async {
    controller.dispose();
    ownerPort.close();
    await fixture.directory.delete(recursive: true);
  });

  test('unchanged backup is reused, changed media and damaged copies are not',
      () async {
    final first = await controller.backupForExit(uploadNow: false);
    final same = await controller.backupForExit(uploadNow: false);
    expect(same.id, first.id);
    expect(controller.records, hasLength(1));
    await File('${fixture.locations.resources[2].path}/item.jpg')
        .writeAsBytes([9, 2, 3, 4]);
    final changed = await controller.backupForExit(uploadNow: false);
    expect(changed.id, isNot(first.id));
    await File(changed.localPath!).writeAsBytes([1, 2, 3]);
    final repaired = await controller.backupForExit(uploadNow: false);
    expect(repaired.id, isNot(changed.id));
    expect(await File(first.localPath!).exists(), isTrue);
  });

  test('closing offline persists a retry even for a Drive-only schedule',
      () async {
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: false,
        googleDriveEnabled: true));
    final pending = await controller.backupForExit(uploadNow: false);
    expect(pending.localRequested, isTrue);
    expect((await controller.store.records()).single.cloudError, isNotNull);
    expect(controller.pendingUploads, 1);
    uploadSucceeds = true;
    await controller.scheduledTick(DateTime.now());
    expect(controller.pendingUploads, 0);
    expect(controller.records.single.driveId, isNotNull);
    expect(await File(pending.localPath!).exists(), isTrue);
    expect(controller.settings!.localEnabled, isFalse);
  });

  test('an unplugged drive does not block retrying a reachable backup',
      () async {
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, googleDriveEnabled: true));
    final first = await controller.backupForExit(uploadNow: false);
    await File('${fixture.locations.resources[2].path}/item.jpg')
        .writeAsBytes([9, 2, 3, 4]);
    final second = await controller.backupForExit(uploadNow: false);
    await File(second.localPath!).delete();
    uploadSucceeds = true;
    await controller.scheduledTick(DateTime.now());
    expect(controller.pendingUploads, 1);
    expect(controller.records.singleWhere((r) => r.id == first.id).driveId,
        isNotNull);
    expect(controller.records.singleWhere((r) => r.id == second.id).cloudError,
        isNotNull);
  });

  test('exit cannot publish into business files or claim success on failure',
      () async {
    await expectLater(
        controller.backupForExit(
            uploadNow: false, folder: fixture.locations.resources[2].path),
        throwsStateError);
    expect(controller.records, isEmpty);
  });

  test('storage health checks catch replaced archives and preserve records',
      () async {
    SharedPreferences.setMockInitialValues({});
    expect(controller.settings!.schedule.frequency, BackupFrequency.daily);
    final inspector = StorageInspector(controller,
        CacheMaintenance(AppTemporaryFiles(systemTemp: fixture.directory)));
    await controller.backupNow();
    final status = await inspector.inspect();
    expect(status.databases.values, everyElement('Checks passed'));
    expect(status.archiveMatches, isTrue);
    final copy = File(status.archive!.localPath!);
    final bytes = await copy.readAsBytes();
    bytes[0] ^= 1;
    await copy.writeAsBytes(bytes);
    expect((await inspector.inspect()).archiveMatches, isFalse);
    expect(fixture.amount(), 125);
    await controller.saveSettings(
        BackupSettings(localFolder: fixture.locations.local.path));
    expect((await controller.store.settings()).schedule.frequency,
        BackupFrequency.manual);
  });

  test('background archive work completes and concurrent jobs cannot overlap',
      () async {
    final first = controller.backupNow();
    await expectLater(controller.backupNow(), throwsStateError);
    await first;
    expect(controller.records, hasLength(1));
    expect(await File(controller.records.single.localPath!).exists(), isTrue);
    expect(fixture.amount(), 125);
    expect(controller.busy, isFalse);
  });

  test('connected Drive identity can be linked once for recovery', () async {
    expect(controller.recoveryLinked, isFalse);
    await expectLater(
        controller.linkConnectedGoogleForRecovery('wrong'), throwsStateError);
    expect(recoveryLinker.identity, isNull);
    await controller.linkConnectedGoogleForRecovery('owner-password');
    expect(controller.recoveryLinked, isTrue);
    expect(recoveryLinker.identity?.email, 'owner@example.test');
    expect(recoveryLinker.identity?.subject, 'google-owner');
  });

  test('saved account becomes visible only after its company signs in',
      () async {
    expect(controller.companyDriveConnected, isFalse);
    recoveryLinker.linked = true;
    await controller.refreshCompanyConnection();
    expect(controller.companyDriveConnected, isTrue);
    recoveryLinker.linked = false;
    await controller.refreshCompanyConnection();
    expect(controller.companyDriveConnected, isFalse);
    expect(controller.drive.auth.email, isNull);
  });

  test('refresh retains a linked Drive session without Gmail access', () async {
    recoveryLinker.linked = true;
    final secrets = controller.drive.auth.secrets as MemoryBackupSecrets;
    final tokens = jsonDecode(secrets.values['google-tokens']!) as Map;
    tokens['scope'] = '${GoogleDriveAuth.driveScope} openid email';
    secrets.values['google-tokens'] = jsonEncode(tokens);

    await controller.refreshCompanyConnection();

    expect(controller.companyDriveConnected, isTrue);
  });

  test('disconnecting Drive clears the company Drive connection', () async {
    await controller.linkConnectedGoogleForRecovery('owner-password');
    await controller.disconnectGoogle();
    expect(recoveryLinker.linked, isFalse);
    expect(controller.recoveryLinked, isFalse);
    expect(controller.drive.auth.connected, isFalse);
  });

  test('disconnected Drive does not block or duplicate a scheduled local copy',
      () async {
    recoveryLinker.linked = true;
    final now = DateTime(2026, 11, 1, 20);
    await controller.saveSettings(BackupSettings(
      localFolder: fixture.locations.local.path,
      googleDriveEnabled: true,
      schedule: BackupSchedule(
          frequency: BackupFrequency.daily,
          startedAt: now.subtract(const Duration(days: 2))),
    ));
    await controller.drive.auth.forgetLocalConnection();
    await controller.scheduledTick(now);
    final copy = controller.records.single;
    expect(copy.driveId, isNull);
    expect(copy.cloudError, contains('Reconnect'));
    expect(await File(copy.localPath!).exists(), isTrue);
    expect(controller.settings!.schedule.lastCompletedAt, isNotNull);
    await controller.scheduledTick(now);
    expect(controller.records.single.id, copy.id);
  });

  test('an unlinked account cannot receive a local backup or its retry',
      () async {
    recoveryLinker.linked = true;
    uploadSucceeds = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, googleDriveEnabled: true));
    recoveryLinker.linked = false;
    await controller.backupNow();
    final copy = controller.records.single;
    expect(copy.driveId, isNull);
    expect(await File(copy.localPath!).exists(), isTrue);
    await expectLater(controller.retryUpload(copy), throwsStateError);
    recoveryLinker.linked = true;
    await controller.retryUpload(copy);
    expect(controller.records.single.driveId, isNotNull);
    expect(await File(copy.localPath!).exists(), isTrue);
  });

  test('Drive-only jobs do not create a local copy when disconnected',
      () async {
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: false,
        googleDriveEnabled: true));
    await controller.drive.auth.forgetLocalConnection();
    await expectLater(controller.backupNow(), throwsStateError);
    expect(controller.records, isEmpty);
    expect(controller.settings!.schedule.lastCompletedAt, isNull);
  });

  test('Drive outage keeps a verified local backup and records a retry',
      () async {
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, googleDriveEnabled: true));
    await controller.backupNow();
    expect(controller.records.single.cloudError, isNotNull);
    expect(await File(controller.records.single.localPath!).exists(), isTrue);
    expect(controller.records.single.driveId, isNull);
    expect(controller.settings!.schedule.lastCompletedAt, isNotNull);
    expect(fixture.amount(), 125);
    await controller.scheduledTick(DateTime.now());
    expect(controller.records, hasLength(1));
  });

  test('Drive-only backup removes local staging after verified upload',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: false,
        googleDriveEnabled: true));
    await controller.backupNow();
    final record = controller.records.single;
    expect(record.localPath, isNull);
    expect(record.driveId, 'verified-drive-backup');
    expect(controller.cloudRecords.single.id, record.id);
    expect(
        await fixture.locations.local
            .list()
            .where((item) => item.path.endsWith('.lotusbackup'))
            .isEmpty,
        isTrue);
    expect((await controller.store.records()).single.localPath, isNull);
  });

  test('failed Drive-only upload keeps a copy until retry succeeds', () async {
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: false,
        googleDriveEnabled: true));
    await controller.backupNow();
    final pending = controller.records.single;
    expect(pending.localRequested, isFalse);
    expect(await File(pending.localPath!).exists(), isTrue);
    expect(pending.cloudError, isNotNull);

    uploadSucceeds = true;
    await controller.retryUpload(pending);
    expect(controller.records.single.localPath, isNull);
    expect(controller.records.single.driveId, 'verified-drive-backup');
    expect(await File(pending.localPath!).exists(), isFalse);
  });

  test('Both destinations retain local file and verified Drive record',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, googleDriveEnabled: true));
    await controller.backupNow();
    final record = controller.records.single;
    expect(await File(record.localPath!).exists(), isTrue);
    expect(record.driveId, 'verified-drive-backup');
  });

  test('both backup destinations may be left unselected', () async {
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, localEnabled: false));
    expect(controller.settings!.localEnabled, isFalse);
    expect(controller.settings!.googleDriveEnabled, isFalse);
  });

  test('retrying an older upload does not change the latest backup', () async {
    final older = BackupRecord(
        id: 'older',
        name: 'older.lotusbackup',
        createdAt: DateTime.utc(2026, 1, 1),
        size: 1,
        sha256: 'a' * 64);
    final newer = BackupRecord(
        id: 'newer',
        name: 'newer.lotusbackup',
        createdAt: DateTime.utc(2026, 1, 2),
        size: 1,
        sha256: 'b' * 64);
    await controller.store.put(older);
    await controller.store.put(newer);
    await controller.store.put(older.uploadFailed('Retry needed'));
    expect((await controller.store.records()).map((item) => item.id),
        ['newer', 'older']);
  });

  test(
      'a due automatic backup runs once and does not duplicate on the next tick',
      () async {
    final now = DateTime.now();
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        schedule: BackupSchedule(
            frequency: BackupFrequency.daily,
            hour: 0,
            lastCompletedAt: DateTime(now.year, now.month, now.day - 2))));
    await controller.scheduledTick(now);
    await controller.scheduledTick(now.add(const Duration(seconds: 1)));
    expect(controller.records, hasLength(1));
  });

  test('scheduled backup uses the chosen local folder and Google Drive',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    final now = DateTime.now();
    final chosenFolder = Directory('${fixture.directory.path}\\ChosenBackups');
    await controller.saveSettings(BackupSettings(
        localFolder: chosenFolder.path,
        localEnabled: true,
        googleDriveEnabled: true,
        schedule: BackupSchedule(
            frequency: BackupFrequency.daily,
            hour: 0,
            lastCompletedAt: DateTime(now.year, now.month, now.day - 2))));

    await controller.scheduledTick(now);

    final backup = controller.records.single;
    expect(backup.localPath, startsWith(chosenFolder.path));
    expect(await File(backup.localPath!).exists(), isTrue);
    expect(backup.driveId, 'verified-drive-backup');
  });

  test(
      'scheduled business errors stay in the workspace and a later tick retries',
      () async {
    final now = DateTime.now();
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        schedule: BackupSchedule(
            frequency: BackupFrequency.daily,
            hour: 0,
            lastCompletedAt: DateTime(now.year, now.month, now.day - 2))));
    final database = File(fixture.locations.resources.first.path);
    final saved = await database.readAsBytes();
    await database.delete();
    await controller.scheduledTick(now);
    expect(controller.error, isNotNull);
    expect(controller.records, isEmpty);
    await database.writeAsBytes(saved);
    await controller.scheduledTick(now);
    expect(controller.records, hasLength(1));
    expect(controller.error, isNull);
  });

  test('another Google account cannot receive this company backup', () async {
    await expectLater(
        controller.saveSettings(BackupSettings(
            localFolder: fixture.locations.local.path,
            googleDriveEnabled: true)),
        throwsStateError);
    await expectLater(controller.refreshCloud(), throwsStateError);
    expect(controller.settings!.googleDriveEnabled, isFalse);
  });

  test('restore staging runs off the UI and prevents further backup writes',
      () async {
    await controller.backupNow();
    await controller.prepareRestore(File(controller.records.single.localPath!));
    expect(controller.restorePending, isTrue);
    expect(fixture.amount(), 125);
    expect(await controller.restore.pending.exists(), isTrue);
    await expectLater(controller.backupNow(), throwsStateError);
  });
}
