// Windows smoke test with temporary local databases and real Google Drive.
// The optional Firebase test requires a disposable verified QA identity.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:lotus_erp/features/authentication/data/firebase_email_config.dart';
import 'package:lotus_erp/features/authentication/data/firebase_email_recovery_gateway.dart';
import 'package:lotus_erp/features/authentication/domain/cloud_auth_gateway.dart';
import 'package:lotus_erp/features/company_sync/application/sync_runtime.dart';
import 'package:lotus_erp/core/storage/company_workspace.dart';
import 'package:lotus_erp/features/company_sync/application/company_sync.dart';
import 'package:lotus_erp/features/company_sync/data/company_snapshot.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:lotus_erp/features/company_sync/data/sync_drive.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/company_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../test/support/backup_module_data.dart';
import '../test/support/test_memory_cloud.dart';

class _Preferences implements BusinessPreferences {
  Map<String, Object> data = {};
  @override
  Future<Map<String, Object>> read() async => {...data};
  @override
  Future<void> replace(Map<String, Object> values) async {
    data = {...values};
  }
}

class _Binding implements BindingStore {
  SyncBinding? value;
  @override
  Future<SyncBinding?> read() async => value;
  @override
  Future<void> save(SyncBinding binding) async {
    value = SyncBinding.decode(binding.encode());
  }
}

class _Device extends BackupTestPc {
  _Device(super.home);
  final prefs = _Preferences();
  final deviceKey = BackupCipher.generate();
  late final sync = CompanySync(
      CompanySnapshot(locations, prefs, () async => deviceKey), _Binding());
  late final restore = BackupRestoreService(locations, prefs,
      key: deviceKey, clearSession: () async {});
}

class _InterruptedDrive implements SyncDrive {
  _InterruptedDrive(this.real);
  final GoogleSyncDrive real;
  final created = <String>{};
  bool offline = false;
  @override
  Future<bool> available(SyncHead head) => real.available(head);
  @override
  Future<void> put(SyncHead part, File payload) async {
    if (offline) throw const SyncFailure('Simulated outage');
    created.add(part.copy);
    await real.put(part, payload);
  }

  @override
  Future<File> fetch(SyncHead part, Directory scratch) =>
      real.fetch(part, scratch);
  @override
  Future<void> retire(Set<String> copies) =>
      real.retire(copies.intersection(created));
}

// Use the normal upload and verification code but never publish the fixtures
// to the user's recovery list or select a rotation target.
class _ScopedBackupDrive extends GoogleDriveBackupService {
  _ScopedBackupDrive(GoogleDriveBackupService source, this.testDrive)
      : super(auth: source.auth, http: source.http);
  final _InterruptedDrive testDrive;
  bool offline = true;
  int attempts = 0;
  int sent = 0;
  @override
  Future<List<BackupRecord>> list({String? liveScope}) =>
      super.list(liveScope: testDrive.real.scope);

  @override
  Future<String> upload(BackupRecord record,
      {void Function(double)? onProgress,
      bool allowRotation = false,
      String? liveScope}) async {
    check(!allowRotation && liveScope == null, 'Unexpected upload mode');
    attempts++;
    if (offline) throw const SocketException('Simulated offline');
    testDrive.created.add(record.id);
    sent++;
    return super.upload(
        BackupRecord(
            id: record.id,
            name: 'LotusSync-${record.id}.bin',
            createdAt: record.createdAt,
            size: record.size,
            sha256: record.sha256,
            localPath: record.localPath),
        liveScope: testDrive.real.scope,
        onProgress: onProgress);
  }
}

Future<BackupRecord> checkPending(
    _Device pc, _ScopedBackupDrive scoped, String key) async {
  pc.prefs.data['currency'] = 'INR';
  final subject = scoped.auth.subject;
  BackupCoordinator open() => BackupCoordinator(
      locations: pc.locations,
      store: BackupStore(pc.locations),
      preferences: pc.prefs,
      drive: scoped,
      restore: pc.restore,
      requireOwner: () async => check(
          subject != null && scoped.auth.subject == subject,
          'Drive owner changed'),
      keyProvider: () async => key);
  final first = open();
  late BackupRecord pending;
  try {
    await first.initialize();
    await first.saveSettings(BackupSettings(
        localFolder: pc.locations.local.path, googleDriveEnabled: true));
    pending = await first.backupForExit(uploadNow: true);
    check(
        scoped.attempts == 1 &&
            first.pendingUploads == 1 &&
            pending.driveId == null &&
            pending.missingMediaCount == 0 &&
            await File(pending.localPath!).exists(),
        'Offline backup failed');
    note(
        'Simulated outage. Local backup saved ${pending.size} bytes. Restarting coordinator');
  } finally {
    first.dispose();
  }
  final restarted = open();
  try {
    await restarted.initialize();
    check(
        restarted.pendingUploads == 1 &&
            restarted.records.single.id == pending.id,
        'Lost pending upload');
    scoped.offline = false;
    final now = DateTime.now();
    await restarted.scheduledTick(now);
    await restarted.scheduledTick(now.add(const Duration(minutes: 6)));
    final record = restarted.records.single;
    check(
        restarted.pendingUploads == 0 &&
            scoped.sent == 1 &&
            record.driveId != null &&
            record.cloudError == null &&
            record.id == pending.id &&
            record.sha256 == pending.sha256 &&
            await File(pending.localPath!).exists(),
        'Retry or deduplication failed');
    note(
        'Pending backup survived restart. Two scheduler ticks, one successful Drive upload');
    return record;
  } finally {
    restarted.dispose();
  }
}

void check(bool ok, String stage) {
  if (!ok) throw StateError(stage);
}

late File report;
void note(String status) =>
    report.writeAsStringSync('$status\n', mode: FileMode.append, flush: true);

Future<void> main(List<String> args) async {
  final email = Platform.environment['LOTUS_QA_OWNER']?.toLowerCase();
  final folder = Platform.environment['LOTUS_QA_RUN'];
  if (!kDebugMode ||
      !Platform.isWindows ||
      email == null ||
      email.isEmpty ||
      folder == null ||
      !args.contains('--lotus-drive-qa') ||
      !p.isWithin(Directory.systemTemp.path, folder)) {
    exit(2);
  }
  WidgetsFlutterBinding.ensureInitialized();
  report = File(p.join(folder, 'drive-check.log'));
  await report.create(exclusive: true);
  final root = await Directory(folder).createTemp('test-pcs-');
  var result = 1;
  try {
    await CompanyWorkspace.initialize();
    final http = IoBackupHttpTransport();
    final auth = GoogleDriveAuth(
        http: http,
        localDevelopmentConfigPath: 'config/google-drive.local.json');
    note('Loading project Drive connection');
    await auth.load();
    check(auth.connected, 'Project Drive connection unavailable');
    check(auth.email?.toLowerCase() == email, 'Different workspace account');
    final owner = await auth.verifiedIdentity();
    check(owner.email.toLowerCase() == email, 'Different Google identity');
    final drive = GoogleDriveBackupService(auth: auth, http: http);
    note('Owner verified');
    await exercise(root, drive, email,
        live: args.contains('--lotus-firebase-qa'));
    result = 0;
  } catch (e, stack) {
    note(
        'Failed: ${e.runtimeType} ${e is StateError || e is SyncFailure ? e.toString() : ''}');
    for (final line in stack
        .toString()
        .split('\n')
        .where((s) => s.contains('.dart:'))
        .take(5)) {
      note(line);
    }
  } finally {
    await root.delete(recursive: true);
    note('Result $result');
  }
  exit(result);
}

Future<void> exercise(
    Directory root, GoogleDriveBackupService drive, String email,
    {required bool live}) async {
  final scopeId = const Uuid().v4();
  GoogleSyncDrive connection() =>
      GoogleSyncDrive(scopeId, email, () async => drive);
  final testDrive = _InterruptedDrive(connection());
  final scope = testDrive.real.scope;
  Future<List<BackupRecord>> inventory() => drive.list(liveScope: scope);
  check((await inventory()).isEmpty, 'Scope in use');
  final before = await drive.list();
  note('Isolated Drive area ready. Existing backup count ${before.length}');
  final a = _Device(Directory(p.join(root.path, 'a')));
  final b = _Device(Directory(p.join(root.path, 'b')));
  final c = _Device(Directory(p.join(root.path, 'c')));
  await a.initialize(openModules: true);
  await b.initialize();
  await c.initialize();
  a.seed();
  final uid = live ? Platform.environment['LOTUS_QA_UID']! : 'owner';
  Future<CloudSession> login() async {
    if (!live) return CloudSession(uid, email, '', '');
    check(RegExp(r'^lotusqa_[a-f0-9]{32}$').hasMatch(uid), 'Invalid QA UID');
    final gateway = FirebaseEmailRecoveryGateway(
        apiKey: FirebaseEmailConfig.load()!.apiKey);
    final address = '$uid@example.invalid';
    final session =
        await gateway.signIn(address, Platform.environment['LOTUS_QA_PASS']!);
    check(session.uid == uid && session.email == address,
        'Unexpected Firebase identity');
    final renewed = await gateway.refresh(session.refreshToken);
    check(renewed.uid == uid && renewed.email == address,
        'Firebase refresh failed');
    note('Production Firebase test sign-in and session refresh verified');
    return renewed;
  }

  final session = await login();
  final fallback = TestMemoryCloud(uid);
  RealtimeStore connect(CloudSession identity) => live
      ? RealtimeStore.productionTest(identity.uid, identity.idToken)
      : fallback;
  final remote = connect(session);
  RealtimeStore? second;
  try {
    check((await remote.current()).head == null, 'Firebase test path occupied');
    a.use(
        'shop',
        (db) => db.execute(
            'UPDATE local_owner_account SET firebase_uid=?,email=?,username=? WHERE id=1',
            [uid, session.email, session.email]));
    note('Uploading encrypted initial sync checkpoint');
    await a.sync.publish(remote, enable: true, drive: testDrive);
    final first = (await remote.current()).head!;
    check(DriveReference.matches(first), 'No Drive checkpoint');
    check(await a.sync.offlineAllowed(uid), 'No offline grant');
    testDrive.offline = true;
    a.settleAndSell();
    try {
      await a.sync.publish(remote, drive: testDrive);
      throw StateError('Unexpected offline commit');
    } on SyncFailure catch (e) {
      check(e.message == 'Simulated outage', 'Unexpected sync failure');
    }
    check((await remote.current()).head!.copy == first.copy,
        'Failed upload replaced checkpoint');
    check(await a.sync.offlineAllowed(uid), 'Lost offline grant');
    note(
        'Interrupted upload kept original checkpoint. Testing background retry');
    testDrive.offline = false;
    final runtime =
        SyncRuntime.isolated(a.sync, connect: connect, drive: () => testDrive);
    var online = false;
    try {
      await runtime.start(() async {
        if (!online) throw const SocketException('Simulated offline');
        return session;
      }, () => throw StateError('Grant expired during retry'));
      final timer = Stopwatch()..start();
      while (runtime.error == null || runtime.busy) {
        check(timer.elapsed.inSeconds < 10,
            'Offline pending indication timed out');
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      check(runtime.grant.writable, 'Offline billing was blocked');
      note('Offline grant active. Waiting for normal 30-second retry');
      online = true;
      while (runtime.lastSent == null || runtime.busy) {
        check(timer.elapsed.inSeconds < 110, 'Background retry timed out');
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      check(runtime.error == null, 'Pending banner persisted');
      note('Background retry completed in ${timer.elapsed.inSeconds}s');
    } finally {
      runtime.stop();
      runtime.grant.dispose();
      runtime.dispose();
    }
    check((await remote.current()).head!.copy != first.copy,
        'Retry not published');
    a.use('business',
        (db) => db.execute("UPDATE customers SET city='Delhi' WHERE id=1"));
    await a.sync.publish(remote, drive: testDrive);
    final delta = (await remote.current()).head!;
    check(!DriveReference.matches(delta) && delta.parents.isNotEmpty,
        'No transaction delta');
    note('Incremental record published. Verifying transfer');
    await a.sync.publish(remote, drive: testDrive, release: true);
    second = connect(await login());
    final version = await second.current();
    check(
        version.head!.writer == SyncHead.released, 'Billing was not released');
    check(
        await b.sync.open(second,
                fresh: true, drive: connection(), recoverTag: version.tag) ==
            OpenCompany.restart,
        'Transfer not staged');
    check(await b.restore.applyPending() && !await b.restore.applyPending(),
        'Transfer not applied once');
    check(
        await b.sync.open(second, fresh: false, drive: connection()) ==
            OpenCompany.active,
        'New PC not active');
    check(!await a.sync.offlineAllowed(uid), 'Old PC retained billing');
    final active = await second.current();
    try {
      await a.sync.publish(remote, drive: testDrive);
      throw StateError('Old PC could publish');
    } on BillingRevoked {
      check((await second.current()).tag == active.tag,
          'Old PC changed cloud state');
      note('Previous PC blocked, new billing version unchanged');
    }
    compare(a, b);
    note('Transfer verified');
    final key = BackupCipher.generate();
    final scoped = _ScopedBackupDrive(drive, testDrive);
    final record = await checkPending(b, scoped, key);
    check(await scoped.upload(record) == record.driveId, 'Upload duplicated');
    final saved = (await inventory()).singleWhere((r) => r.id == record.id);
    final copy =
        await drive.download(saved, await root.createTemp('download-'));
    final preview = await CompanyRecovery(c.locations)
        .preview(copy, key, ownerId: uid, verifiedSubject: 'subject');
    check(
        preview.id == record.id &&
            preview.review.digest == record.sha256 &&
            preview.missing == 0,
        'Unexpected download');
    await c.restore.prepare(copy,
        recoveryKey: key,
        expectedHash: record.sha256,
        expectedId: record.id,
        emptyOnly: true);
    check(await c.restore.applyPending() && !await c.restore.applyPending(),
        'Restore not applied once');
    compare(a, c);
    check(c.prefs.data['currency'] == 'INR', 'Preferences missing');
    note(
        'Live Drive upload, deduplication, download and full restore verified');
  } finally {
    second?.close();
    remote.close();
    await testDrive.retire(testDrive.created);
    check((await inventory()).isEmpty, 'Test files remaining');
    final after = await drive.list();
    check(
        before.every((old) => after.any((r) =>
            r.driveId == old.driveId &&
            r.id == old.id &&
            r.sha256 == old.sha256)),
        'Existing inventory changed');
    note('Only temporary objects removed. Existing inventory unchanged');
  }
}

void compare(_Device a, _Device b) {
  final expected = a.snapshot();
  final actual = b.snapshot();
  check(actual.length == expected.length, 'Table count');
  for (final entry in expected.entries) {
    check(jsonEncode(entry.value) == jsonEncode(actual[entry.key]),
        'Mismatch: ${entry.key}');
  }
  var count = 0;
  for (final r in a.locations.resources.where((r) => !r.isDatabase)) {
    final dir = Directory(r.path);
    if (!dir.existsSync()) continue;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      final copy =
          File(p.join(b.path(r.id), p.relative(f.path, from: dir.path)));
      check(listEquals(f.readAsBytesSync(), copy.readAsBytesSync()),
          'Attachment mismatch');
      count++;
    }
  }
  note('${expected.length} tables, $count linked files match');
}
