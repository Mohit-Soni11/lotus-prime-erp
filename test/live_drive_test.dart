import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/company_sync/data/sync_drive.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/company_recovery.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_http_transport.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'google_drive_backup_test_support.dart';

void main() {
  const owner = 'owner@example.test';
  const copy = '25190a16-9a34-43ac-b3a6-e039ff40ecbe';
  test(
      'Drive sync verifies upload and isolates ordinary backups and other owners during cleanup',
      () async {
    final dir = await Directory.systemTemp.createTemp('live-drive-');
    addTearDown(() => dir.delete(recursive: true));
    final bytes = utf8.encode('test encrypted archive');
    final file = await File('${dir.path}/company.enc').writeAsBytes(bytes);
    final checksum = sha256.convert(bytes).toString();
    final part = SyncHead(1, 'writer', copy, checksum, bytes.length, 'test');
    final deleted = <String>[];
    Map<String, dynamic>? meta;
    late GoogleSyncDrive live;
    final http = FakeBackupHttp((uri, method, headers, body) async {
      if (method == 'POST') {
        meta = jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
        expect(meta!['appProperties']['lotusProduct'], live.scope);
        return backupJsonResponse({},
            headers: {'location': 'https://www.googleapis.com/upload/session'});
      }
      if (method == 'PUT') {
        expect(body, bytes);
        return backupJsonResponse({
          'id': 'live',
          'size': '${bytes.length}',
          'md5Checksum': md5.convert(bytes).toString(),
          'sha256Checksum': checksum
        });
      }
      if (method == 'DELETE') {
        deleted.add(uri.pathSegments.last);
        return const BackupHttpResponse(204, {}, Stream.empty());
      }
      if (uri.queryParameters['alt'] == 'media') {
        expect(uri.pathSegments.last, 'live');
        return BackupHttpResponse(200, {}, Stream.value(bytes));
      }
      if (uri.host == 'openidconnect.googleapis.com') {
        return backupJsonResponse(
            {'email': owner, 'email_verified': true, 'sub': 'owner-id'});
      }
      Map<String, dynamic> entry(String id, String product) => {
            'id': id,
            'name': 'LotusSync-$copy.bin',
            'size': '${bytes.length}',
            'createdTime': '2026-01-01T01:00:00Z',
            'sha256Checksum': checksum,
            'appProperties': {
              'lotusProduct': product,
              'lotusBackupId': copy,
              'sha256': checksum
            }
          };
      return backupJsonResponse({
        'files': [
          if (meta != null) entry('live', live.scope),
          entry('regular', 'lotus-erp'),
          entry('different', 'lotus-live-dev-${'a' * 32}'),
        ]
      });
    });
    final service = GoogleDriveBackupService(
        auth: await connectedTestGoogle(http), http: http);
    live = GoogleSyncDrive('owner', owner, () async => service);
    final ref = await DriveReference.upload(live, part, file);
    expect(await ref.file.length(), DriveReference.length);
    expect((await service.list()).single.driveId, 'regular');
    final other = GoogleSyncDrive('another', owner, () async => service);
    expect(await other.available(ref.head), isFalse);
    final replacement =
        GoogleSyncDrive('owner', owner, () async => service, interactive: true);
    expect(await replacement.available(ref.head), isTrue);
    expect(await (await replacement.fetch(ref.head, dir)).readAsBytes(), bytes);
    await live.retire({copy});
    expect(deleted, ['live']);
    await expectLater(
        service.list(liveScope: "lotus-erp'"), throwsFormatException);
  });

  test(
      'wrong Google identity is rejected before listing or uploading company data',
      () async {
    final http = FakeBackupHttp((uri, method, headers, body) async {
      expect(uri.host, 'openidconnect.googleapis.com');
      return backupJsonResponse(
          {'email': owner, 'email_verified': true, 'sub': 'owner-id'});
    });
    final service = GoogleDriveBackupService(
        auth: await connectedTestGoogle(http), http: http);
    const wrong = 'someone@example.test';
    final live =
        GoogleSyncDrive('uid', wrong, () async => service, interactive: true);
    await expectLater(
        live.available(const SyncHead(1, 'writer', copy, 'hash', 32, 'key')),
        throwsA(isA<SyncFailure>()));
    await expectLater(
        CompanyRecovery.fromDrive(service, wrong, (_) async => null),
        throwsStateError);
    expect(service.auth.connected, isTrue);
  });
}
