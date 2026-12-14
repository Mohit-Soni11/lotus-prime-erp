import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/app_temporary_files.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory sandbox;
  late AppTemporaryFiles cache;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('lotus-cache-test-');
    cache = AppTemporaryFiles(systemTemp: sandbox);
  });
  tearDown(() async {
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  test('share files stay isolated from persistent data and each other',
      () async {
    final first = await cache.writeShare('invoice.pdf', [1, 2]);
    final second = await cache.writeShare('invoice.pdf', [3]);
    expect(first.path, isNot(second.path));
    expect(p.isWithin(cache.root.path, first.path), isTrue);
    expect(await first.readAsBytes(), [1, 2]);
    expect(await second.readAsBytes(), [3]);
    await expectLater(cache.writeShare('../bad.pdf', [1]), throwsArgumentError);
  });

  test('pruning removes only expired owned sessions', () async {
    final old = await cache.createSession(AppTemporaryFiles.shares);
    final unrelated = File(p.join(cache.root.path, 'Shares', 'unrelated.txt'));
    await unrelated.writeAsString('keep');

    await cache.pruneExpired(now: DateTime.now().add(const Duration(days: 8)));

    expect(await old.exists(), isFalse);
    expect(await unrelated.exists(), isTrue);
  });

  test('recent sessions remain available for pending share actions', () async {
    final recent = await cache.createSession(AppTemporaryFiles.shares);
    await cache.pruneExpired();
    expect(await recent.exists(), isTrue);
  });
}
