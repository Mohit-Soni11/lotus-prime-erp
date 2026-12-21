import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/app_temporary_files.dart';
import 'package:lotus_erp/core/storage/cache_maintenance.dart';
import 'package:lotus_erp/core/storage/production_storage_bootstrap.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/data/storage_inspector.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/presentation/storage_screen.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Managed storage', () {
    late Directory sandbox;
    late AppTemporaryFiles files;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sandbox = await Directory.systemTemp.createTemp('lotus-maintenance-');
      files = AppTemporaryFiles(systemTemp: sandbox);
    });
    tearDown(() => sandbox.delete(recursive: true));

    test('cleanup excludes user files, unknown sessions and mixed contents',
        () async {
      final pdf = await files.writeShare('invoice.pdf', [1, 2]);
      final edited = await files.createSession(AppTemporaryFiles.imageEdits);
      await File(p.join(edited.path, 'crop_1.png')).writeAsBytes([3]);
      final mixed = await files.writeShare('important.pdf', [1, 2, 3]);
      final db = await File(p.join(mixed.parent.path, 'shop.db'))
          .writeAsString('keep');
      final legacy =
          await Directory(p.join(files.root.path, 'Shares', 'session_old'))
              .create();
      final old =
          await File(p.join(legacy.path, 'export.pdf')).writeAsString('keep');
      final future = DateTime.now().add(const Duration(days: 2));
      expect((await files.inspect()).eligible, 0);
      expect((await files.inspect(now: future)).eligible, 3);
      expect(await pdf.exists(), isTrue);
      final result = await files.inspect(now: future, clean: true);
      expect(result.removed, 3);
      expect(result.skipped, 1);
      expect(await pdf.exists(), isFalse);
      expect(await mixed.exists(), isTrue);
      expect(await db.readAsString(), 'keep');
      expect(await old.readAsString(), 'keep');
    });

    test('retention is saved and cleanup requests share one job', () async {
      final service = CacheMaintenance(files);
      expect(await service.days(), 1);
      await service.setDays(7);
      expect(await CacheMaintenance(files).days(), 7);
      await expectLater(service.setDays(0), throwsArgumentError);
      final first = service.clean();
      expect(identical(service.clean(), first), isTrue);
      await first;
    });

    test('a missing profile never hides installed data behind a new shop',
        () async {
      final install = Directory(p.join(sandbox.path, 'Lotus ERP'));
      final root = await Directory(p.join(install.path, 'Business Data'))
          .create(recursive: true);
      final record =
          await File(p.join(root.path, 'stock.db')).writeAsString('original');
      final metadata = Directory(p.join(sandbox.path, 'settings'));
      final startup = ProductionStorageBootstrap(metadata,
          installedRoot: install, protectedTemporaryDirectories: const []);
      await expectLater(startup.resolve(), throwsFormatException);
      expect(await record.readAsString(), 'original');
      expect(await metadata.exists(), isFalse);
    });

    test('backup cannot be stored in disposable or live folders', () {
      final locations = BackupLocations(
          root: sandbox,
          resources: const [],
          protectedFolders: [files.root.path]);
      expect(
          () =>
              locations.validateDestination(p.join(files.root.path, 'archive')),
          throwsStateError);
      expect(() => locations.validateDestination(locations.work.path),
          throwsStateError);
      locations.validateDestination(locations.local.path);
    });
  });

  for (final width in [480.0, 1280.0]) {
    testWidgets('storage controls fit a ${width.toInt()} pixel window',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var cleaned = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StorageOverview(
        summary: const StorageSummary({'business.sqlite': 'Checks passed'},
            3400, CacheReport({'Shares': 27}, 27, 0, 1), 3, null, null, 0),
        folder: r'D:\Backup',
        schedule: 'daily',
        onClean: () => cleaned = true,
        onManage: () {},
        onDays: (_) {},
      ))));
      expect(find.text('Checks passed'), findsOneWidget);
      expect(find.text('No copy recorded'), findsOneWidget);
      final button = find.textContaining('Clear expired files');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      expect(cleaned, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
