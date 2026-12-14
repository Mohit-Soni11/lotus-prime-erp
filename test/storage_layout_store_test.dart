import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/storage_layout.dart';
import 'package:lotus_erp/core/storage/storage_layout_store.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory sandbox;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('lotus-storage-test-');
  });

  tearDown(() async {
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  test('persists selected roots without opening business data', () async {
    final layout = StorageLayout(
      installationId: 'lotusInstallation01',
      defaultDataRoot: p.join(sandbox.path, 'core'),
      moduleRoots: {'girvi': p.join(sandbox.path, 'girvi')},
    );
    final store = StorageLayoutStore(File(p.join(sandbox.path, 'layout.json')));

    await store.save(layout);
    final loaded = await store.read();

    expect(loaded?.defaultDataRoot, layout.defaultDataRoot);
    expect(loaded?.rootFor('girvi'), layout.rootFor('girvi'));
    expect(await Directory(layout.defaultDataRoot).exists(), isFalse);
    expect(await Directory(layout.rootFor('girvi')).exists(), isFalse);
  });

  test('recovers the last manifest after an interrupted replacement', () async {
    final manifest = File(p.join(sandbox.path, 'layout.json'));
    final store = StorageLayoutStore(manifest);
    final layout = StorageLayout(
      installationId: 'lotusInstallation01',
      defaultDataRoot: p.join(sandbox.path, 'core'),
    );
    await store.save(layout);
    await manifest.rename('${manifest.path}.previous');

    expect((await store.read())?.installationId, layout.installationId);
    expect(await manifest.exists(), isTrue);
  });

  test('disconnected module never gets recreated automatically', () async {
    final girviRoot = p.join(sandbox.path, 'removable', 'girvi');
    final layout = StorageLayout(
      installationId: 'lotusInstallation01',
      defaultDataRoot: p.join(sandbox.path, 'core'),
      moduleRoots: {'girvi': girviRoot},
    );
    final store = StorageLayoutStore(File(p.join(sandbox.path, 'layout.json')));
    await store.claimFreshRoot(layout, 'girvi');
    expect(await store.isAvailable(layout, 'girvi'), isTrue);

    await Directory(girviRoot).rename(p.join(sandbox.path, 'disconnected'));
    expect(await store.isAvailable(layout, 'girvi'), isFalse);
    expect(await Directory(girviRoot).exists(), isFalse);

    await Directory(p.join(sandbox.path, 'disconnected')).rename(girviRoot);
    expect(await store.isAvailable(layout, 'girvi'), isTrue);
  });

  test('rejects wrong marker and an occupied folder', () async {
    final root = Directory(p.join(sandbox.path, 'girvi'));
    final layout = StorageLayout(
      installationId: 'lotusInstallation01',
      defaultDataRoot: p.join(sandbox.path, 'core'),
      moduleRoots: {'girvi': root.path},
    );
    final store = StorageLayoutStore(File(p.join(sandbox.path, 'layout.json')));
    await root.create();
    await File(p.join(root.path, 'unrelated.txt')).writeAsString('keep');
    await expectLater(store.claimFreshRoot(layout, 'girvi'), throwsStateError);
    expect(await File(p.join(root.path, 'unrelated.txt')).exists(), isTrue);

    await File(p.join(root.path, 'unrelated.txt')).delete();
    await store.claimFreshRoot(layout, 'girvi');
    await File(p.join(root.path, StorageLayoutStore.markerName))
        .writeAsString('differentInstallation');
    expect(await store.isAvailable(layout, 'girvi'), isFalse);
    await expectLater(store.claimFreshRoot(layout, 'girvi'), throwsStateError);
  });

  test('rejects drive roots and overlapping module directories', () {
    expect(
      () => StorageLayout(
        installationId: 'lotusInstallation01',
        defaultDataRoot: p.rootPrefix(sandbox.path),
      ),
      throwsFormatException,
    );
    expect(
      () => StorageLayout(
        installationId: 'lotusInstallation01',
        defaultDataRoot: p.join(sandbox.path, 'data'),
        moduleRoots: {'girvi': p.join(sandbox.path, 'data', 'girvi')},
      ),
      throwsFormatException,
    );
  });

  test('normalizes a selected folder before saving it', () {
    final path = p.join(sandbox.path, 'data');
    final layout = StorageLayout(
      installationId: 'lotusInstallation01',
      defaultDataRoot: '  $path${p.separator}  ',
    );
    expect(layout.defaultDataRoot, path);
  });
}
