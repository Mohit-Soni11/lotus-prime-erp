import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:uuid/uuid.dart';

import 'company_sync_scenarios.dart';
import 'mobile_recovery_scenarios.dart';

/// Uses only the loopback Firebase emulator and synthetic owner accounts.
String _mockUser(String uid, {bool verified = true, int age = 0}) {
  String part(Map data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none', 'type': 'JWT'})}.${part({
        'sub': uid,
        'user_id': uid,
        'aud': 'demo-lotus-sync',
        'iss': 'https://securetoken.google.com/demo-lotus-sync',
        'iat': now,
        'auth_time': now - age,
        'exp': now + 3600,
        'email_verified': verified,
        'firebase': {'sign_in_provider': 'password'}
      })}.';
}

void main() {
  final jar = Platform.environment['LOTUS_DATABASE_EMULATOR'];
  if (jar == null) return;
  late int port;
  setUpAll(() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    port = socket.port;
    await socket.close();
    final emulator = await Process.start(
        Platform.environment['LOTUS_JAVA'] ?? 'java',
        ['-jar', jar, '--host', '127.0.0.1', '--port', '$port']);
    addTearDown(() async {
      emulator.kill();
      await emulator.exitCode;
    });
    unawaited(emulator.stdout.drain<void>());
    unawaited(emulator.stderr.drain<void>());
    final http = HttpClient();
    try {
      for (var attempt = 0; attempt < 60; attempt++) {
        try {
          final request = await http.putUrl(Uri.parse(
              'http://127.0.0.1:$port/.settings/rules.json?ns=demo-lotus-sync'));
          request.headers.set('Authorization', 'Bearer owner');
          request.write(
              await File('cloud_sync/database.rules.json').readAsString());
          final response = await request.close();
          expect(response.statusCode, 200,
              reason: await response.transform(utf8.decoder).join());
          return;
        } on SocketException {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      }
      fail('Local Firebase emulator did not start.');
    } finally {
      http.close(force: true);
    }
  });

  RealtimeStore client(String uid, {String? asUser, bool verified = true}) {
    final remote = RealtimeStore.loopback(
        uid, _mockUser(asUser ?? uid, verified: verified), port);
    addTearDown(remote.close);
    return remote;
  }

  test('rules require verified ownership and reject missing payloads',
      () async {
    final owner = client('rules');
    final snapshot = await owner.current();
    expect(snapshot.head, isNull);
    await expectLater(client('rules', asUser: 'another').current(),
        throwsA(isA<SyncFailure>()));
    await expectLater(client('rules', verified: false).current(),
        throwsA(isA<SyncFailure>()));
    final first = SyncHead(1, const Uuid().v4(), const Uuid().v4(), 'a' * 64,
        100, BackupCipher.generate());
    await expectLater(
        owner.commit(snapshot.tag, first), throwsA(isA<SyncFailure>()));
  });
  test(
      'server denies premature takeover, expired login, stale updates and deletion of a required base',
      () async {
    const uid = 'ruleChecks';
    final store = client(uid);
    final stale = RealtimeStore.loopback(uid, _mockUser(uid, age: 600), port);
    addTearDown(stale.close);
    final dir = await Directory.systemTemp.createTemp('lotus-rule-check-');
    addTearDown(() => dir.delete(recursive: true));
    final file = await File('${dir.path}/block').writeAsBytes([1, 2, 3]);
    final device = const Uuid().v4();
    final other = const Uuid().v4();
    final base = SyncHead(
        1, device, const Uuid().v4(), '1' * 64, 3, BackupCipher.generate(),
        until: DateTime.now().millisecondsSinceEpoch + 60000);
    await store.upload(base.copy, file);
    await store.commit((await store.current()).tag, base);
    final parent = await store.current();
    final delta = SyncHead(
        2, device, const Uuid().v4(), '2' * 64, 3, BackupCipher.generate(),
        parents: [base], until: base.until);
    await store.upload(delta.copy, file);
    await store.commit(parent.tag, delta);
    final version = await store.current();
    await expectLater(store.discard(base.copy), throwsA(isA<SyncFailure>()));
    await expectLater(store.commit(version.tag, delta.claim(other)),
        throwsA(isA<SyncFailure>()));
    await expectLater(
        stale.commit(version.tag, delta.freeze()), throwsA(isA<SyncFailure>()));
    await store.commit(version.tag, delta.freeze());
    final frozen = await store.current();
    await expectLater(store.commit(frozen.tag, frozen.head!.claim(device)),
        throwsA(isA<SyncFailure>()));
    await expectLater(store.commit(frozen.tag, frozen.head!.claim(other)),
        throwsA(isA<SyncFailure>()));
    expect((await store.current()).head!.frozen, isTrue);
  });
  syncScenarios((uid) => client(uid));
  mobileRecoveryScenarios(() => client('mobileRecovery'),
      () => client('mobileRecovery', asUser: 'otherOwner'));
}
