import 'dart:async';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_reminder.dart';
import 'dart:io';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'dart:convert';
import 'dart:isolate';
import 'package:sqlite3/sqlite3.dart';
import 'package:crypto/crypto.dart';
import 'package:lotus_erp/core/storage/app_temporary_files.dart';
import 'package:lotus_erp/core/storage/cache_maintenance.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/data/storage_inspector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/google_recovery_linker.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_movement.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_schedule.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/google_drive_client.dart';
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
  Completer<void>? historyGate;
  Completer<void>? historyStarted;
  Completer<void>? quotaGate;
  final cloud = <Map<String, dynamic>>[];
  var uploads = 0;
  String? patchTarget;
  final savedBytes = <String, List<int>>{};
  Map<String, dynamic>? metadata;
  late _FakeGoogleRecoveryLinker recoveryLinker;
  setUp(() async {
    historyGate = null;
    historyStarted = null;
    quotaGate = null;
    uploadSucceeds = false;
    cloud.clear();
    patchTarget = null;
    savedBytes.clear();
    uploads = 0;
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
        final result = backupJsonResponse({'files': cloud});
        if (historyGate != null) {
          historyStarted!.complete();
          await historyGate!.future;
        }
        return result;
      }
      if (uri.path == '/drive/v3/about') {
        if (quotaGate != null) await quotaGate!.future;
        return backupJsonResponse({
          'storageQuota': {'limit': '9000', 'usage': '3500'}
        });
      }
      if (uri.path.startsWith('/drive/v3/files/') && method == 'GET') {
        return BackupHttpResponse(
            200, {}, Stream.value(savedBytes[uri.pathSegments.last]!));
      }
      if (uri.path.startsWith('/upload/drive/v3/files')) {
        patchTarget = method == 'PATCH' ? uri.pathSegments.last : null;
        metadata = jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
        return backupJsonResponse({}, headers: {
          'location': 'https://www.googleapis.com/upload/session/test'
        });
      }
      if (uri.path == '/upload/session/test') {
        uploads++;
        final target = patchTarget ??
            (uploads == 1 ? 'verified-drive-backup' : 'file-$uploads');
        if (patchTarget != null) {
          expect(metadata!.containsKey('parents'), isFalse);
          expect(cloud.any((e) => e['id'] == patchTarget), isTrue);
          cloud.removeWhere((e) => e['id'] == patchTarget);
        }
        savedBytes[target] = body;
        cloud.add({
          ...metadata!,
          'id': target,
          'size': '${body.length}',
          'sha256Checksum': sha256.convert(body).toString()
        });
        return backupJsonResponse({
          'id': target,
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

  test(
      'cancelling before the browser opens frees local backup and ignores a late check',
      () async {
    final pending = Completer<void>();
    final attempt = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () => pending.future,
        requireLocalOwner: () async {},
        recoveryLinker: recoveryLinker);
    addTearDown(attempt.dispose);
    await attempt.initialize();
    final connect = attempt.connectGoogle(recoveryPassword: 'owner-password');
    expect(attempt.signingIn, isTrue);
    expect(attempt.phase, contains('company owner'));
    attempt.cancelSignIn();
    await expectLater(connect, throwsStateError);
    expect(attempt.busy, isFalse);
    final saved = await attempt.backupForExit(uploadNow: false);
    expect(await File(saved.localPath!).exists(), isTrue);
    pending.complete();
    await Future<void>.delayed(Duration.zero);
    expect(recoveryLinker.linked, isFalse);
    expect(attempt.busy, isFalse);
  });

  test(
      'Drive opt-in verifies owner, keeps Local selected and persists after reopen',
      () async {
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (uri.path == '/token') {
        return backupJsonResponse({
          'access_token': 'test-access',
          'refresh_token': 'test-refresh',
          'expires_in': 3600,
          'scope': GoogleDriveAuth.driveScope,
        });
      }
      if (uri.path == '/v1/userinfo') {
        return backupJsonResponse({
          'email': 'owner@example.test',
          'email_verified': true,
          'sub': 'google-owner',
        });
      }
      return backupJsonResponse({'files': []});
    });
    var launches = 0;
    final auth = GoogleDriveAuth(
        http: http,
        secrets: MemoryBackupSecrets(),
        applicationClient: const GoogleDriveClient(
            clientId: 'test.apps.googleusercontent.com'),
        openBrowser: (url) async {
          launches++;
          final callback = Uri.parse(url.queryParameters['redirect_uri']!)
              .replace(queryParameters: {
            'state': url.queryParameters['state']!,
            'code': 'test'
          });
          final client = HttpClient();
          try {
            await (await (await client.getUrl(callback)).close()).drain<void>();
          } finally {
            client.close(force: true);
          }
          return true;
        });
    final c = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: GoogleDriveBackupService(auth: auth, http: http),
        restore: controller.restore,
        requireOwner: () async {},
        recoveryLinker: recoveryLinker);
    addTearDown(c.dispose);
    await c.initialize();
    await expectLater(
        c.connectGoogle(recoveryPassword: 'wrong', enableBackup: true),
        throwsStateError);
    expect(launches, 0);
    expect(c.settings!.googleDriveEnabled, isFalse);
    await c.connectGoogle(
        recoveryPassword: 'owner-password', enableBackup: true);
    expect(launches, 1);
    expect(recoveryLinker.identity?.subject, 'google-owner');
    await c.refreshCompanyConnection();
    expect(c.companyDriveConnected, isTrue);
    final saved = await c.store.settings();
    expect(saved.localEnabled, isTrue);
    expect(saved.googleDriveEnabled, isTrue);
    expect(c.records, isEmpty);
  });

  Future<void> startDrive({bool local = true}) async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: local,
        googleDriveEnabled: true));
    await controller.backupNow();
  }

  BackupReminderMonitor watchReminders() {
    final monitor = BackupReminderMonitor();
    void observe() => monitor.observeCatalog(controller);
    controller.addListener(observe);
    addTearDown(() {
      controller.removeListener(observe);
      monitor.dispose();
    });
    return monitor;
  }

  test(
      'reminder needs a real change and uses exact elapsed hours since the snapshot',
      () async {
    final monitor = watchReminders();
    await controller.backupNow();
    final original = controller.records.single;
    final saved = original.createdAt;
    final db = sqlite3.open(fixture.locations.resources.first.path);
    addTearDown(db.dispose);
    db.execute('PRAGMA journal_mode=WAL');
    db.execute('CREATE TABLE notification_acknowledgements(is_read INTEGER)');
    db.execute('INSERT INTO notification_acknowledgements VALUES (1)');
    for (final hours in [24, 48, 72, 168]) {
      await monitor.check(controller, saved.add(Duration(hours: hours)));
      expect(monitor.value, isNull);
    }
    db.execute('UPDATE bills SET amount = 50000');
    await monitor.check(controller,
        saved.add(const Duration(hours: 24) - const Duration(seconds: 1)));
    expect(monitor.value, isNull);
    var updates = 0;
    monitor.addListener(() => updates++);
    for (final entry in {
      24: BackupUrgency.reminder,
      47: BackupUrgency.reminder,
      48: BackupUrgency.warning,
      71: BackupUrgency.warning,
      72: BackupUrgency.critical,
      120: BackupUrgency.critical,
    }.entries) {
      await monitor.check(controller, saved.add(Duration(hours: entry.key)));
      expect(monitor.value?.urgency, entry.value);
    }
    expect(updates, 3);
    expect(controller.records.single.id, original.id);
    expect(uploads, 0);
    await controller.backupNow();
    expect(monitor.value, isNull);
    expect(fixture.amount(), 50000);
    await monitor.check(controller, saved.add(const Duration(days: 7)));
    expect(monitor.value, isNull);
  });

  test(
      'new login catches overdue movement and pending Drive clears only with local backup',
      () async {
    await startDrive();
    final time =
        controller.records.single.createdAt.add(const Duration(hours: 72));
    fixture.preferences.values['currency'] = 'USD';
    controller.records = await controller.store.records();
    final monitor = watchReminders();
    await monitor.check(controller, time);
    expect(monitor.value?.urgency, BackupUrgency.critical);
    uploadSucceeds = false;
    await controller.backupNow();
    expect(controller.pendingUploads, 1);
    expect(monitor.value, isNull);
    await monitor.check(controller, time);
    expect(monitor.value, isNull);
  });

  test(
      'empty companies stay quiet, first saved entries qualify and scheduled backups clear the reminder',
      () async {
    final monitor = watchReminders();
    final now = DateTime.now();
    final created = now.subtract(const Duration(hours: 49));
    final db = sqlite3.open(fixture.locations.resources.first.path);
    addTearDown(db.dispose);
    db.execute('DELETE FROM bills');
    await monitor.check(controller, now, companyCreated: created);
    expect(monitor.value, isNull);
    db.execute('INSERT INTO bills(id,amount) VALUES (5,350)');
    await monitor.check(controller, now,
        companyCreated: created, refresh: true);
    expect(monitor.value?.first, isTrue);
    expect(monitor.value?.urgency, BackupUrgency.warning);
    await controller.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        schedule: BackupSchedule(
            frequency: BackupFrequency.daily,
            hour: 0,
            lastCompletedAt: now.subtract(const Duration(days: 2)))));
    await controller.scheduledTick(now);
    expect(controller.records, hasLength(1));
    expect(monitor.value, isNull);
  });

  test(
      'a restored company alone does not trigger reminders, later edits survive restart',
      () async {
    final now = DateTime.now();
    controller.settings = controller.settings!
        .copyWith(restoredFrom: now.subtract(const Duration(days: 4)));
    final monitor = watchReminders();
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
    fixture.preferences.values['currency'] = 'USD';
    final reopened = watchReminders();
    await reopened.check(controller, now);
    expect(reopened.value?.urgency, BackupUrgency.critical);
  });

  test('failed or partial backups do not dismiss an existing reminder',
      () async {
    final monitor = watchReminders();
    await controller.backupNow();
    final now =
        controller.records.single.createdAt.add(const Duration(days: 4));
    await File('${fixture.locations.resources[2].path}/item.jpg').delete();
    await monitor.check(controller, now);
    expect(monitor.value, isNotNull);
    await expectLater(
        controller.backupForExit(
            uploadNow: false, folder: fixture.locations.work.path),
        throwsStateError);
    expect(monitor.value, isNotNull);
    await controller.backupNow();
    expect(controller.records.first.missingMediaCount, greaterThan(0));
    expect(monitor.value, isNotNull);
  });

  test(
      'Drive-only uses the locally recorded snapshot without downloading or re-uploading',
      () async {
    await startDrive(local: false);
    final monitor = watchReminders();
    final saved = controller.records.single;
    expect(saved.localPath, isNull);
    final now = saved.createdAt.add(const Duration(hours: 25));
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
    fixture.preferences.values['currency'] = 'USD';
    await monitor.check(controller, now.add(const Duration(minutes: 1)));
    expect(monitor.value?.urgency, BackupUrgency.reminder);
    fixture.preferences.values['currency'] = 'INR';
    await monitor.check(controller, now.add(const Duration(minutes: 2)));
    expect(monitor.value, isNull);
    expect(uploads, 1);
  });

  test(
      'old local archives can be compared and missing ones do not invent movement',
      () async {
    final monitor = watchReminders();
    await controller.backupNow();
    final saved = controller.records.single;
    final now = saved.createdAt.add(const Duration(hours: 55));
    controller.records = [
      BackupRecord.fromJson(saved.toJson()..remove('movementId'))
    ];
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
    fixture.preferences.values['currency'] = 'USD';
    await monitor.check(controller, now);
    expect(monitor.value?.urgency, BackupUrgency.warning);
    monitor.reset();
    await File(saved.localPath!).delete();
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
  });

  test('a page refresh cannot block a backup or apply stale Drive history',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    await controller.refreshCompanyConnection();
    await controller
        .saveSettings(controller.settings!.copyWith(googleDriveEnabled: true));
    historyStarted = Completer<void>();
    final gate = historyGate = Completer<void>();
    final refresh = controller.checkDriveHistory();
    await historyStarted!.future;
    expect(controller.checkingHistory, isTrue);
    expect(controller.busy, isFalse);
    await controller.checkDriveHistory();
    historyGate = null;
    await controller.backupNow();
    gate.complete();
    await refresh;
    expect(controller.checkingHistory, isFalse);
    expect(controller.cloudRecords.single.driveId, isNotNull);
    expect((await controller.store.records()).single.driveId, isNotNull);
    expect(controller.pendingUploads, 0);
    expect(controller.error, isNull);
  });

  test('Drive history errors keep cached copies and allow a later refresh',
      () async {
    await startDrive();
    await controller.refreshCompanyConnection();
    uploadSucceeds = false;
    await controller.checkDriveHistory();
    expect(controller.historyWarning, isNotNull);
    expect(controller.records.single.driveId, isNotNull);
    expect(controller.busy, isFalse);
    uploadSucceeds = true;
    cloud.clear();
    await controller.checkDriveHistory();
    expect(controller.historyWarning, isNull);
    expect(controller.pendingUploads, 1);
    expect(controller.records.single.localPath, isNotNull);
  });

  test('active upload is retryable after a crash but not shown as pending',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    await controller.saveSettings(controller.settings!.copyWith(
        googleDriveEnabled: true,
        schedule: const BackupSchedule(frequency: BackupFrequency.hourly)));
    historyStarted = Completer<void>();
    historyGate = Completer<void>();
    quotaGate = Completer<void>();
    final backup = controller.scheduledTick(DateTime(2030, 1, 2, 14));
    await historyStarted!.future;
    expect(controller.backgroundBackup, isTrue);
    expect(controller.uploadingId, controller.records.single.id);
    expect(controller.pendingUploads, 0);
    expect((await controller.store.records()).single.cloudError, isNotNull);
    historyGate!.complete();
    await backup.timeout(const Duration(seconds: 4));
    expect(controller.uploading, isFalse);
    expect(controller.busy, isFalse);
    expect(controller.records.single.driveId, isNotNull);
    expect(controller.pendingUploads, 0);
    expect(controller.storage, isNull);
    quotaGate!.complete();
  });

  test(
      'Drive outage on repeated backup queues a retry instead of reporting success',
      () async {
    await startDrive();
    uploadSucceeds = false;
    await controller.backupNow();
    expect(controller.error, isNotNull);
    expect(controller.records.single.driveId, isNull);
    expect(controller.pendingUploads, 1);
    expect(controller.cloudRecords, isEmpty);
    uploadSucceeds = true;
    await controller.retryUpload(controller.records.single);
    expect(controller.pendingUploads, 0);
    expect(uploads, 1);
  });

  test(
      'scheduled, manual and exit backups update one verified local and Drive copy',
      () async {
    recoveryLinker.linked = true;
    uploadSucceeds = true;
    final key = BackupCipher.generate();
    final scheduled = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () async {},
        keyProvider: () async => key);
    addTearDown(scheduled.dispose);
    await scheduled.initialize();
    String? localPath;
    BackupRecord? first;
    for (var i = 1; i <= 4; i++) {
      final now = DateTime.now();
      await scheduled.saveSettings(BackupSettings(
          localFolder: fixture.locations.local.path,
          googleDriveEnabled: true,
          schedule: BackupSchedule(
              frequency: BackupFrequency.daily,
              hour: 0,
              lastCompletedAt: now.subtract(const Duration(days: 2)))));
      await File('${fixture.locations.resources[2].path}/item.jpg')
          .writeAsBytes([i, 2, 3]);
      if (i == 2) {
        await scheduled.backupNow();
      } else if (i == 3) {
        await scheduled.backupForExit(uploadNow: true);
      } else {
        await scheduled.scheduledTick(now);
      }
      final current = scheduled.records.single;
      localPath ??= current.localPath;
      first ??= current;
      expect(current.localPath, localPath);
      expect(current.driveId, 'verified-drive-backup');
      expect(current.automatic, i == 1 || i == 4);
      expect(cloud, hasLength(1));
      expect(
          fixture.locations.local
              .listSync()
              .where((entry) => entry.path.endsWith('.lotusbackup')),
          hasLength(1));
      expect(scheduled.error, isNull);
    }
    expect(uploads, 4);
    expect(cloud.length, 1);
    expect(scheduled.records.length, 1);
    expect(() => scheduled.requireLatestRestore(first!.createdAt, first.id),
        throwsStateError);
    await expectLater(scheduled.retryUpload(first!), throwsStateError);
    await scheduled.backupNow();
    expect(uploads, 4);
    expect(scheduled.pendingUploads, 0);
    final latest = scheduled.records.first;
    expect(latest.driveId, 'verified-drive-backup');
    final file = await scheduled.drive
        .download(latest, Directory('${fixture.directory.path}/download'));
    expect(await BackupCipher.protected(file), isTrue);
    final verified = await scheduled.inspect(file);
    expect(verified.id, latest.id);
    expect(
        await File(
                '${verified.resourcePath(fixture.locations.resources[2])}/item.jpg')
            .readAsBytes(),
        [4, 2, 3]);
    for (final record in scheduled.records) {
      expect(await File(record.localPath!).exists(), isTrue);
    }
  });

  test(
      'offline edits replace the pending snapshot and retry only the latest stock',
      () async {
    recoveryLinker.linked = true;
    final key = BackupCipher.generate();
    final c = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () async {},
        keyProvider: () async => key);
    addTearDown(c.dispose);
    await c.initialize();
    await c.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path, googleDriveEnabled: true));
    uploadSucceeds = true;
    await c.backupNow();
    final first = c.records.single;
    uploadSucceeds = false;
    for (final n in [5, 6]) {
      await File('${fixture.locations.resources[2].path}/item.jpg')
          .writeAsBytes([n, 9]);
      await c.backupForExit(uploadNow: false);
      expect(c.pendingUploads, 1);
      expect(c.records.single.localPath, first.localPath);
    }
    final latest = c.records.single;
    uploadSucceeds = true;
    await c.scheduledTick(DateTime.now());
    expect(c.pendingUploads, 0);
    expect(cloud, hasLength(1));
    expect(c.records.single.driveId, first.driveId);
    expect(c.records.single.id, latest.id);
    expect(uploads, 2);
    final file = await c.drive.download(
        c.records.single, Directory('${fixture.directory.path}/download'));
    final checked = await c.inspect(file);
    expect(
        await File(
                '${checked.resourcePath(fixture.locations.resources[2])}/item.jpg')
            .readAsBytes(),
        [6, 9]);
  });

  test(
      'interrupted local publication repairs the catalog without losing legacy backups',
      () async {
    final store = controller.store;
    final legacy = await controller.backupForExit(uploadNow: false);
    final original = await File(legacy.localPath!).readAsBytes();
    final key = BackupCipher.generate();
    final c = BackupCoordinator(
        locations: fixture.locations,
        store: store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () async {},
        keyProvider: () async => key);
    addTearDown(c.dispose);
    await c.initialize();
    await c.backupNow();
    final current = c.records.first;
    expect(current.rolling, isTrue);
    final file = File(current.localPath!);
    final path = fixture.locations.root.path;
    final receipt = File('$path/publish-latest.json');
    await writeBackupJson(
        receipt, {'next': current.toJson(), 'source': current.toJson()});
    await store.replaceCatalog([legacy]);
    final repaired = await BackupStore(fixture.locations).records();
    expect(repaired.first.id, current.id);
    expect(repaired.last.id, legacy.id);
    expect(await receipt.exists(), isFalse);
    await file.writeAsBytes([5, 4, 3]);
    await c.backupNow();
    expect(c.records.first.localPath, isNot(current.localPath));
    expect(await file.readAsBytes(), [5, 4, 3]);
    expect(await File(legacy.localPath!).readAsBytes(), original);
    await expectLater(
        c.prepareRestore(File(legacy.localPath!),
            sourceDate: legacy.createdAt, expectedId: legacy.id),
        throwsStateError);
    expect(await c.restore.pending.exists(), isFalse);
  });

  test(
      'Drive-only backups replace the cloud file and clear only verified staging',
      () async {
    uploadSucceeds = true;
    recoveryLinker.linked = true;
    final key = BackupCipher.generate();
    final c = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () async {},
        keyProvider: () async => key);
    addTearDown(c.dispose);
    await c.initialize();
    await c.saveSettings(BackupSettings(
        localFolder: fixture.locations.local.path,
        localEnabled: false,
        googleDriveEnabled: true));
    for (final n in [1, 2, 3]) {
      await File('${fixture.locations.resources[2].path}/item.jpg')
          .writeAsBytes([n]);
      await c.backupNow();
      expect(c.records.single.driveId, 'verified-drive-backup');
      expect(c.records.single.localPath, isNull);
      expect(cloud, hasLength(1));
    }
    expect(uploads, 3);
  });

  test('Drive-only reuses unchanged verified content and checks server bytes',
      () async {
    await startDrive(local: false);
    await controller.backupNow();
    expect(uploads, 1);
    expect(controller.records.single.localPath, isNull);
    expect(controller.storage?.used, 3500);
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    cloud.first['sha256Checksum'] = 'b' * 64;
    await controller.backupNow();
    expect(uploads, 2);
  });

  test(
      'Drive-only offline retry confirms previous identical contents without uploading twice',
      () async {
    await startDrive(local: false);
    final id = controller.records.single.id;
    uploadSucceeds = false;
    await controller.backupNow();
    final staged = controller.records.first;
    expect(await File(staged.localPath!).exists(), isTrue);
    uploadSucceeds = true;
    await controller.retryUpload(staged);
    expect(controller.records.single.id, id);
    expect(controller.pendingUploads, 0);
    expect(uploads, 1);
    expect(await File(staged.localPath!).exists(), isFalse);
  });

  test('refresh removes a missing cloud copy and keeps the local retry',
      () async {
    await startDrive();
    cloud.clear();
    await controller.refreshCloud();
    expect(controller.cloudRecords, isEmpty);
    expect(controller.records.single.driveId, isNull);
    expect(controller.pendingUploads, 1);
    await controller.retryUpload(controller.records.single);
    expect(uploads, 2);
  });

  test('previous local backup ignores session changes but catches a new sale',
      () async {
    final db = sqlite3.open(fixture.locations.resources.first.path);
    addTearDown(db.dispose);
    db.execute('CREATE TABLE business_day_sessions(opened_at INTEGER)');
    db.execute('INSERT INTO business_day_sessions VALUES(1)');
    await startDrive();
    final saved = controller.records.single;
    final legacy = await BackupMovement(fixture.locations, 'local')
        .current(await fixture.preferences.read(), legacy: true);
    controller.records = [
      BackupRecord.fromJson({...saved.toJson(), 'movementId': legacy}),
    ];
    db.execute('INSERT INTO business_day_sessions VALUES(2)');
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    final monitor = watchReminders();
    final now = saved.createdAt.add(const Duration(hours: 25));
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
    db.execute('INSERT INTO bills(id,amount) VALUES(2,50000)');
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    await monitor.check(controller, now, refresh: true);
    expect(monitor.value, isNotNull);
    expect(uploads, 1);
    expect(controller.records.single.id, saved.id);
  });

  test('previous Drive-only backup still accepts an exact match', () async {
    await startDrive(local: false);
    final saved = controller.records.single;
    expect(saved.localPath, isNull);
    final legacy = await BackupMovement(fixture.locations, 'local')
        .current(await fixture.preferences.read(), legacy: true);
    controller.records = [
      BackupRecord.fromJson({...saved.toJson(), 'movementId': legacy}),
    ];
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    fixture.preferences.values['currency'] = 'USD';
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    expect(uploads, 1);
  });

  test('opening another day or cancelling exit is not a saved closing',
      () async {
    final db = sqlite3.open(fixture.locations.resources.first.path);
    addTearDown(db.dispose);
    db.execute('CREATE TABLE finance_session_closures(closing_cash INTEGER)');
    await controller.backupNow();
    final saved = controller.records.single;
    db.execute('CREATE TABLE business_day_sessions(opened_at INTEGER)');
    db.execute('INSERT INTO business_day_sessions VALUES(1)');
    db.execute('CREATE TABLE business_day_exit_requests(day_key TEXT)');
    db.execute("INSERT INTO business_day_exit_requests VALUES('20261228')");
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    db.execute('UPDATE business_day_sessions SET opened_at=2');
    db.execute('DELETE FROM business_day_exit_requests');
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    final monitor = watchReminders();
    final now = saved.createdAt.add(const Duration(hours: 25));
    await monitor.check(controller, now);
    expect(monitor.value, isNull);
    db.execute('INSERT INTO finance_session_closures VALUES(3500)');
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    await monitor.check(controller, now, refresh: true);
    expect(monitor.value, isNotNull);
  });

  test(
      'logout checks every committed table against the saved snapshot, even in WAL',
      () async {
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    final db = sqlite3.open(fixture.locations.resources[0].path);
    final shop = sqlite3.open(fixture.locations.resources[1].path);
    addTearDown(db.dispose);
    addTearDown(shop.dispose);
    db.execute('PRAGMA journal_mode=WAL');
    for (final table in [
      'purchases',
      'stock_item_units',
      'girvi_loans',
      'girvi_interest',
      'order_advances',
      'cash_transactions',
      'bank_transactions'
    ]) {
      db.execute('CREATE TABLE $table(id INTEGER PRIMARY KEY, amount INTEGER)');
    }
    await controller.backupNow();
    final first = controller.records.single;
    expect(first.movementId, isNotNull);
    // Reopen the catalog later, with no changes. This must not create a copy.
    controller.records = await controller.store.records();
    db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    db.execute('CREATE TABLE notification_acknowledgements(is_read INTEGER)');
    db.execute('INSERT INTO notification_acknowledgements VALUES (1)');
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    expect(controller.records.single.id, first.id);
    for (final statement in [
      'UPDATE bills SET amount=50000 WHERE id=1',
      'INSERT INTO purchases VALUES(1, 800)',
      'INSERT INTO stock_item_units VALUES(1, 4)',
      'UPDATE stock_item_units SET amount=3 WHERE id=1',
      'INSERT INTO girvi_loans VALUES(1, 10000)',
      'INSERT INTO girvi_interest VALUES(1, 200)',
      'INSERT INTO order_advances VALUES(1, 5000)',
      'INSERT INTO cash_transactions VALUES(1, 100)',
      'INSERT INTO bank_transactions VALUES(1, 100)',
      'DELETE FROM girvi_interest WHERE id=1',
    ]) {
      db.execute(statement);
      expect(await controller.isLogoutBackupCurrent(), isFalse,
          reason: statement);
      await controller.backupNow();
      expect(await controller.isLogoutBackupCurrent(), isTrue,
          reason: statement);
    }
    db.execute('BEGIN');
    db.execute('DELETE FROM bills');
    db.execute('ROLLBACK');
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    shop.execute("UPDATE local_owner_account SET username='other'");
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    await controller.backupNow();
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    fixture.preferences.values['currency'] = 'USD';
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    expect(fixture.amount(), 50000);
  });

  test(
      'logout supports legacy archives and asks when local data is not protected',
      () async {
    await controller.backupNow();
    final saved = controller.records.single;
    controller.records = [
      BackupRecord.fromJson(saved.toJson()..remove('movementId'))
    ];
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    controller.records = [
      BackupRecord.fromJson({...saved.toJson(), 'missingMediaCount': 1})
    ];
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    controller.records = [saved];
    await File(saved.localPath!).delete();
    expect(await controller.isLogoutBackupCurrent(), isFalse);
  });

  test('unchanged backup is reused, changed media and damaged copies are not',
      () async {
    final first = await controller.backupForExit(uploadNow: false);
    final same = await controller.backupForExit(uploadNow: false);
    expect(same.id, first.id);
    expect(controller.records, hasLength(1));
    await File('${fixture.locations.resources[2].path}/item.jpg')
        .writeAsBytes([9, 2, 3, 4]);
    expect(await controller.isLogoutBackupCurrent(), isFalse);
    final changed = await controller.backupForExit(uploadNow: false);
    expect(await controller.isLogoutBackupCurrent(), isTrue);
    expect(changed.id, isNot(first.id));
    await File(changed.localPath!).writeAsBytes([1, 2, 3]);
    expect(await controller.isLogoutBackupCurrent(), isFalse);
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
    expect(await controller.isLogoutBackupCurrent(), isTrue);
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

  test('storage reads check the local owner once and never wait on Firebase',
      () async {
    SharedPreferences.setMockInitialValues({});
    var localChecks = 0;
    var allowed = true;
    final local = BackupCoordinator(
        locations: fixture.locations,
        store: controller.store,
        preferences: fixture.preferences,
        drive: controller.drive,
        restore: controller.restore,
        requireOwner: () async =>
            fail('Unexpected remote auth for a local read'),
        requireLocalOwner: () async {
          localChecks++;
          if (!allowed) throw StateError('No active owner');
        });
    addTearDown(local.dispose);
    await local.initialize();
    final inspector = StorageInspector(local,
        CacheMaintenance(AppTemporaryFiles(systemTemp: fixture.directory)));
    expect((await inspector.inspect()).databases, isNotEmpty);
    expect(localChecks, 1);
    allowed = false;
    await expectLater(
        inspector.inspect(onLocalReady: (_) => fail('Owner required')),
        throwsStateError);
    expect(localChecks, 2);
  });

  test('storage health checks catch replaced archives and preserve records',
      () async {
    SharedPreferences.setMockInitialValues({});
    expect(controller.settings!.schedule.frequency, BackupFrequency.daily);
    final inspector = StorageInspector(controller,
        CacheMaintenance(AppTemporaryFiles(systemTemp: fixture.directory)));
    await controller.backupNow();
    StorageSummary? early;
    final status =
        await inspector.inspect(onLocalReady: (value) => early = value);
    expect(early!.databases, status.databases);
    expect(early!.backupBytes, status.backupBytes);
    expect(early!.archiveMatches, isNull);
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
    expect(await controller.isLogoutBackupCurrent(), isTrue);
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
