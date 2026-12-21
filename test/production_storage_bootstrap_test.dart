import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/production_storage_bootstrap.dart';
import 'package:lotus_erp/core/storage/storage_layout.dart';
import 'package:lotus_erp/core/storage/storage_layout_store.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory sandbox;
  ProductionStorageBootstrap bootstrapFor(Directory app) =>
      ProductionStorageBootstrap(app, protectedTemporaryDirectories: [
        Directory(p.join(sandbox.path, 'simulated-windows-temp'))
      ]);
  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('lotus-bootstrap-test-');
  });
  tearDown(() async {
    if (await sandbox.exists()) await sandbox.delete(recursive: true);
  });

  test('fresh install uses selected folder and keeps it stable', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    await app.create();
    final data = p.join(sandbox.path, 'selected', 'business');
    await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
        .writeAsString(data);
    final bootstrap = bootstrapFor(app);

    expect((await bootstrap.resolve()).path, data);
    final store = StorageLayoutStore(
      File(p.join(app.path, ProductionStorageBootstrap.manifestFileName)),
    );
    final layout = (await store.read())!;
    expect(await store.isAvailable(layout, 'core'), isTrue);
    expect(
      (await File(p.join(
                  app.path, ProductionStorageBootstrap.installerIdFileName))
              .readAsString())
          .trim(),
      layout.installationId,
    );
    expect((await bootstrap.resolve()).path, data);
  });

  test(
      'single-folder setup starts empty and reopens the same shop after reinstall',
      () async {
    final install = await Directory(p.join(sandbox.path, 'Lotus ERP')).create();
    final settings = await Directory(p.join(sandbox.path, 'Profile')).create();
    final root = p.join(install.path, 'Business Data');
    final choice =
        File(p.join(settings.path, ProductionStorageBootstrap.choiceFileName));
    await choice.writeAsString('$root\r\n');
    ProductionStorageBootstrap installed() =>
        ProductionStorageBootstrap(settings,
            installedRoot: install, protectedTemporaryDirectories: const []);
    final first = await installed().resolve();
    expect(first.path, root);
    expect(await first.list().map((f) => p.basename(f.path)).toList(),
        [StorageLayoutStore.markerName]);
    expect(await Directory('${install.path} Data').exists(), isFalse);
    final bill = await File(p.join(root, 'bill.pdf')).writeAsBytes([1, 2, 3]);
    expect(await choice.exists(), isFalse);
    final reopened = await installed().resolve();
    expect(reopened.path, root);
    expect(await bill.readAsBytes(), [1, 2, 3]);
  });

  test('temporary folder cannot become the business-data root', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    await app.create();
    final selected = p.join(sandbox.path, 'simulated-windows-temp', 'business');
    await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
        .writeAsString(selected);

    await expectLater(bootstrapFor(app).resolve(), throwsFormatException);
    expect(await Directory(selected).exists(), isFalse);
  });

  test('old records take precedence over a new installer choice', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    final oldData = Directory(p.join(app.path, 'Data'));
    await oldData.create(recursive: true);
    await File(p.join(oldData.path, 'lotus_erp_pro.sqlite'))
        .writeAsString('existing record');
    await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
        .writeAsString(p.join(sandbox.path, 'new-location'));

    expect((await bootstrapFor(app).resolve()).path, oldData.path);
    expect(
      await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
          .exists(),
      isFalse,
    );
    expect(
      await Directory(p.join(sandbox.path, 'new-location')).exists(),
      isFalse,
    );
    expect(
      await File(p.join(oldData.path, 'lotus_erp_pro.sqlite')).readAsString(),
      'existing record',
    );
  });

  test('missing configured root stops startup without creating data', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    await app.create();
    final selected = Directory(p.join(sandbox.path, 'portable', 'data'));
    await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
        .writeAsString(selected.path);
    final bootstrap = bootstrapFor(app);
    await bootstrap.resolve();
    await selected.rename(p.join(sandbox.path, 'disconnected'));

    await expectLater(
        bootstrap.resolve(), throwsA(isA<StorageUnavailableException>()));
    expect(await selected.exists(), isFalse);
  });

  test('interrupted first launch resumes the same claimed folder', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    await app.create();
    final root = p.join(sandbox.path, 'selected');
    final layout = StorageLayout(
      installationId: 'interruptedInstall01',
      defaultDataRoot: root,
    );
    final pending = StorageLayoutStore(
      File(p.join(app.path, ProductionStorageBootstrap.pendingFileName)),
    );
    await pending.save(layout);
    await pending.claimFreshRoot(layout, 'core');

    final result = await bootstrapFor(app).resolve();

    expect(result.path, root);
    expect(
      await File(p.join(app.path, ProductionStorageBootstrap.pendingFileName))
          .exists(),
      isFalse,
    );
    final persisted = await StorageLayoutStore(
      File(p.join(app.path, ProductionStorageBootstrap.manifestFileName)),
    ).read();
    expect(persisted?.installationId, layout.installationId);
  });

  test('occupied selected folder is rejected without changes', () async {
    final app = Directory(p.join(sandbox.path, 'app'));
    final selected = Directory(p.join(sandbox.path, 'selected'));
    await app.create();
    await selected.create();
    await File(p.join(selected.path, 'unrelated.txt')).writeAsString('safe');
    await File(p.join(app.path, ProductionStorageBootstrap.choiceFileName))
        .writeAsString(selected.path);

    await expectLater(bootstrapFor(app).resolve(), throwsStateError);
    expect(await File(p.join(selected.path, 'unrelated.txt')).readAsString(),
        'safe');
  });
}
