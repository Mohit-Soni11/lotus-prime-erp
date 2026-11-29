import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/google_connection_lifecycle.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/google_drive_client.dart';

import 'google_drive_backup_test_support.dart';

void main() {
  test('deleted company cannot retain its Google connection', () async {
    final secrets = MemoryBackupSecrets();
    secrets.values['google-tokens'] = jsonEncode({
      'client_id': 'test.apps.googleusercontent.com',
      'refresh_token': 'previous-owner-token',
      'access_token': 'previous-owner-access',
      'email': 'previous@example.test',
      'subject': 'previous-owner',
      'scope': GoogleDriveAuth.driveScope,
    });
    final auth = GoogleDriveAuth(
      http: FakeBackupHttp(
          (uri, method, headers, body) async => backupJsonResponse({})),
      secrets: secrets,
      applicationClient:
          const GoogleDriveClient(clientId: 'test.apps.googleusercontent.com'),
    );
    await auth.load();
    expect(auth.email, 'previous@example.test');

    expect(
        await clearUnownedGoogleConnection(
            auth: auth, hasOwnerAccount: () async => false),
        isTrue);
    expect(auth.connected, isFalse);
    expect(auth.email, isNull);
    expect(secrets.values.containsKey('google-tokens'), isFalse);
  });

  test('existing company retains its Google connection', () async {
    final secrets = MemoryBackupSecrets();
    secrets.values['google-tokens'] = jsonEncode({
      'client_id': 'test.apps.googleusercontent.com',
      'refresh_token': 'owner-token',
      'email': 'owner@example.test',
    });
    final auth = GoogleDriveAuth(
      http: FakeBackupHttp(
          (uri, method, headers, body) async => backupJsonResponse({})),
      secrets: secrets,
      applicationClient:
          const GoogleDriveClient(clientId: 'test.apps.googleusercontent.com'),
    );
    await auth.load();
    expect(
        await clearUnownedGoogleConnection(
            auth: auth, hasOwnerAccount: () async => true),
        isFalse);
    expect(auth.email, 'owner@example.test');
  });
}
