import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/emergency_recovery_file.dart';

import 'package:lotus_erp/features/settings/backup_restore/application/company_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'mobile_recovery_scenarios.dart';
import 'google_drive_backup_test_support.dart';
import 'cloud_auth_fixture.dart';
import 'package:lotus_erp/features/authentication/domain/cloud_auth_gateway.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/restore_sign_in.dart';

class _DialogGoogle extends GoogleDriveAuth {
  _DialogGoogle(FakeBackupHttp http)
      : super(http: http, secrets: MemoryBackupSecrets());
  int prompts = 0;
  bool signedIn = false;

  @override
  bool get connected => signedIn;
  @override
  Future<void> signIn() async {
    prompts++;
    signedIn = true;
  }

  @override
  Future<VerifiedGoogleIdentity> verifiedIdentity() async =>
      const VerifiedGoogleIdentity(
          email: 'owner@example.test', subject: 'owner');
  @override
  Future<void> forgetLocalConnection() async => signedIn = false;
}

void main() {
  late HttpServer server;
  final objects = <String, String>{};
  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final path = req.uri.path;
      final response = req.response;
      if (req.uri.queryParameters['auth'] != 'owner') {
        response.statusCode = 403;
      } else if (req.method == 'PUT') {
        if (objects.containsKey(path)) {
          response.statusCode = 403;
        } else {
          objects[path] = await utf8.decoder.bind(req).join();
          response.statusCode = 204;
        }
      } else {
        response.headers.set('etag', '"test"');
        response.write(objects[path] ?? 'null');
      }
      await response.close();
    });
  });
  tearDownAll(() => server.close(force: true));
  mobileRecoveryScenarios(
      () => RealtimeStore.loopback('mobileRecovery', 'owner', server.port),
      () => RealtimeStore.loopback('mobileRecovery', 'other', server.port));

  test(
      'Drive approval is reused for recovery retries and cleared on a mismatch',
      () async {
    final http = FakeBackupHttp((a, b, c, d) async => backupJsonResponse({}));
    final google = _DialogGoogle(http);
    final drive = GoogleDriveBackupService(auth: google, http: http);
    const email = 'owner@example.test';
    await expectLater(
        CompanyRecovery.withVerifiedDrive<void>(
            drive, email, () async => throw StateError('missing legacy link'),
            retainVerified: true),
        throwsStateError);
    await CompanyRecovery.withVerifiedDrive(drive, email, () async {},
        retainVerified: true);
    expect(google.prompts, 1);
    expect(google.connected, isTrue);
    await google.forgetLocalConnection();
    await expectLater(
        CompanyRecovery.withVerifiedDrive(drive, 'other@example.test',
            () async {
          fail('Mismatched owner must not see the backup catalog.');
        }, retainVerified: true),
        throwsStateError);
    expect(google.connected, isFalse);
  });

  test('only a successful matching restart can resume a confirmed login once',
      () async {
    final root = await Directory.systemTemp.createTemp('lotus-resume-');
    addTearDown(() => root.delete(recursive: true));
    final pending = File('${root.path}/request.json');
    await pending.writeAsString(jsonEncode({'id': 'one', 'sha256': 'hash'}));
    final vault = MemoryBackupSecrets();
    final sessions = TestSessions();
    final handoff = RestoreSignIn(vault, sessions);
    const owner =
        CloudSession('owner', 'owner@example.test', 'id', 'test-refresh');
    await handoff.prepare(pending, owner);
    expect(await handoff.take(pending, restarting: false), isNull);
    await handoff.prepare(pending, owner);
    await handoff.finish(await handoff.take(pending, restarting: true),
        applied: false);
    expect(sessions.token, isNull);
    await handoff.prepare(pending, owner);
    await pending.writeAsString(jsonEncode({'id': 'two', 'sha256': 'hash'}));
    expect(await handoff.take(pending, restarting: true), isNull);
    await handoff.prepare(pending, owner);
    await handoff.finish(await handoff.take(pending, restarting: true),
        applied: true);
    expect(sessions.token, owner.refreshToken);
    expect(await handoff.take(pending, restarting: true), isNull);
    expect(await pending.readAsString(), isNot(contains(owner.refreshToken)));
  });

  test(
      'offline emergency file opens with its passphrase and rejects damaged copies',
      () async {
    final root = await Directory.systemTemp.createTemp('lotus-file-test-');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/emergency.lotuskey');
    final key = BackupCipher.generate();
    const password = 'a separate offline passphrase';
    final bytes = await EmergencyRecoveryFile.seal(key, password);
    await file.writeAsBytes(bytes);
    expect(await EmergencyRecoveryFile.open(file, password), key);
    await expectLater(EmergencyRecoveryFile.open(file, 'wrong passphrase'),
        throwsFormatException);
    bytes.last ^= 1;
    await file.writeAsBytes(bytes);
    await expectLater(
        EmergencyRecoveryFile.open(file, password), throwsFormatException);
    await file.writeAsBytes([1, 2, 3]);
    await expectLater(
        EmergencyRecoveryFile.open(file, password), throwsFormatException);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
