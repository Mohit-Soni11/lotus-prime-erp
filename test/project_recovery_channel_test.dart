import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';

void main() {
  test('installed recovery reads the selected project channel only for import',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final paths = <String>[];
    server.listen((request) async {
      paths.add('${request.method} ${request.uri.path}');
      request.response.headers.set('ETag', '"empty"');
      request.response.write('null');
      await request.response.close();
    });
    const id = '00000000-0000-4000-8000-000000000001';
    final client = RealtimeStore.loopback('owner', 'fixture', server.port,
        production: true);
    addTearDown(client.close);
    expect(await client.recoverySecret(id), isNull);
    expect(await client.recoverySecret(id, projectImport: true), isNull);
    await expectLater(
        client.recoverySecret(id, projectImport: true, create: 'x'),
        throwsA(isA<SyncFailure>()));
    expect((await client.current()).head, isNull);
    expect(paths, [
      'GET /companySyncV1/production/owner/copies/$id/c0.json',
      'GET /companySyncV1/development/owner/copies/$id/c0.json',
      'GET /companySyncV1/production/owner/head.json',
    ]);
  });
}
