import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/authentication/domain/cloud_auth_gateway.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/mobile_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'backup_restore_test_support.dart';
import 'google_drive_backup_test_support.dart';

void mobileRecoveryScenarios(
    RealtimeStore Function() owner, RealtimeStore Function() stranger) {
  test(
      'mobile recovery protects old archives, verifies both accounts and leaves billing unchanged',
      () async {
    const session =
        CloudSession('mobileRecovery', 'owner@example.test', 'test', '');
    const number = '9000000001';
    final key = BackupCipher.generate();
    final root = await Directory.systemTemp.createTemp('lotus-mobile-test-');
    addTearDown(() => root.delete(recursive: true));
    final fixture = BackupFixture(root);
    await fixture.seed(amount: 10000);
    final archive = await BackupArchiveService(fixture.locations, key: key)
        .create(fixture.locations.local.path, fixture.preferences.values);
    final original = File(archive.localPath!);
    final saved = await original.readAsBytes();
    final files = <Map<String, dynamic>>[];
    final bodies = <String, List<int>>{};
    Map<String, dynamic>? pending;
    var email = session.email;
    var subject = 'google-owner';
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (uri.host == 'openidconnect.googleapis.com') {
        return backupJsonResponse(
            {'email': email, 'email_verified': true, 'sub': subject});
      }
      if (method == 'POST') {
        final json = utf8.decode(body);
        expect(json, isNot(contains(number)));
        expect(json, isNot(contains(key)));
        pending = jsonDecode(json) as Map<String, dynamic>;
        return backupJsonResponse({},
            headers: {'location': 'https://www.googleapis.com/upload/session'});
      }
      if (method == 'PUT') {
        final id = 'record-${files.length}';
        final record = {
          ...pending!,
          'id': id,
          'size': '${body.length}',
          'sha256Checksum': sha256.convert(body).toString(),
          'md5Checksum': md5.convert(body).toString()
        };
        files.insert(0, record);
        bodies[id] = body;
        return backupJsonResponse(record);
      }
      if (uri.queryParameters['alt'] == 'media') {
        return BackupHttpResponse(
            200, {}, Stream.value(bodies[uri.pathSegments.last]!));
      }
      expect(method, 'GET');
      return backupJsonResponse({'files': files});
    });
    final drive = GoogleDriveBackupService(
        auth: await connectedTestGoogle(http), http: http);
    MobileRecovery connect([RealtimeStore Function()? account]) =>
        MobileRecovery(drive, session, storeFactory: account ?? owner);
    await expectLater(connect().unlock(number), throwsStateError);
    await connect().enroll(number, key, linkedSubject: subject);
    await connect().enroll(number, key, linkedSubject: subject);
    expect(files.length, 1);
    expect(await connect().unlockProject(number), contains(key));
    await expectLater(connect().unlockProject('9000000002'), throwsStateError);
    expect(await drive.list(), isEmpty);
    final id = files.single['appProperties']['lotusBackupId'] as String;
    expect((await owner().current()).head, isNull);
    expect(await owner().recoverySecret(id), isNot(key));
    await expectLater(
        owner().recoverySecret(id, create: BackupCipher.generate()),
        throwsA(isA<SyncFailure>()));
    await expectLater(connect().unlock('9000000002'), throwsStateError);
    await expectLater(
        connect(stranger).unlock(number), throwsA(isA<SyncFailure>()));
    email = 'other@example.test';
    await expectLater(connect().unlock(number), throwsStateError);
    email = session.email;
    subject = 'changed-google';
    await expectLater(connect().unlock(number), throwsStateError);
    subject = 'google-owner';
    await connect()
        .enroll(number, BackupCipher.generate(), linkedSubject: subject);
    final keys = await connect().unlock(number);
    expect(keys.length, 2);
    final verified = await openWithRecoveryKeys(
        keys,
        (key) =>
            BackupArchiveService(fixture.locations, key: key).verify(original));
    expect(verified.value.id, archive.id);
    expect(verified.key, key);
    expect(await original.readAsBytes(), saved);
    bodies['record-0']![0] ^= 1;
    await expectLater(connect().unlock(number), throwsFormatException);
  });
}
