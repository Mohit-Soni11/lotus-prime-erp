import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/app_temporary_files.dart';
import 'package:lotus_erp/core/storage/cache_maintenance.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_workspace_theme.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/data/storage_inspector.dart';
import 'package:lotus_erp/features/settings/storage_maintenance/presentation/storage_screen.dart';
import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Backup extends Fake implements BackupCoordinator {
  @override
  BackupSettings? settings = const BackupSettings(localFolder: r'D:\Backups');
  @override
  bool busy = false;
  @override
  bool restorePending = false;
  @override
  Future<void> Function() get requireOwner => () async {};
}

class _Inspector extends StorageInspector {
  _Inspector(_Backup backup, Directory sandbox)
      : super(backup, CacheMaintenance(AppTemporaryFiles(systemTemp: sandbox)));

  int inspections = 0;
  Completer<void>? pending;
  bool healthy = true;
  int eligible = 2048;
  @override
  Future<StorageSummary> inspect(
      {void Function(StorageSummary)? onLocalReady}) async {
    checkAvailable();
    inspections++;
    await pending?.future;
    return StorageSummary(
        {
          'business.sqlite': 'Checks passed',
          'erp_master_db.db': healthy ? 'Checks passed' : 'Review required',
        },
        4354123,
        CacheReport({
          AppTemporaryFiles.shares: 34232,
          AppTemporaryFiles.imageEdits: 745782
        }, eligible, 0, 0),
        await cache.days(),
        BackupRecord(
            id: 'local',
            name: 'copy',
            createdAt: DateTime(2026, 12, 25, 17, 59),
            size: 35320,
            sha256: 'test',
            missingMediaCount: healthy ? 0 : 2),
        healthy,
        35320);
  }
}

void main() {
  late Directory sandbox;
  late _Backup backup;
  late _Inspector inspector;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sandbox = await Directory.systemTemp.createTemp('lotus-storage-ui-');
    backup = _Backup();
    inspector = _Inspector(backup, sandbox);
  });
  tearDown(() => sandbox.delete(recursive: true));

  void setWindow(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  testWidgets(
      'storage uses the module header, pulse, equal cards, refresh and back',
      (tester) async {
    setWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => StorageScreen(inspector: inspector))),
                  child: const Text('Settings'),
                )))));
    inspector.pending = Completer<void>();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Checking storage'), findsNothing);
    expect(find.text('Storage overview'), findsOneWidget);
    expect(find.text('Temporary files'), findsOneWidget);
    expect(find.text('Checks passed'), findsNothing);
    expect(find.text('No copy recorded'), findsNothing);
    expect(find.text('Matches'), findsNothing);
    inspector.pending!.complete();
    await tester.pumpAndSettle();
    final bar =
        tester.widget<LotusModuleAppBar>(find.byType(LotusModuleAppBar));
    expect(bar.icon, Icons.storage_rounded);
    expect(find.text('STORAGE & MAINTENANCE'), findsOneWidget);
    expect(find.text('SYSTEM ONLINE'), findsOneWidget);
    final dot = find.byKey(const ValueKey('system-online-dot'));
    final opacity = tester.widget<AnimatedOpacity>(dot).opacity;
    await tester.pump(const Duration(milliseconds: 930));
    expect(tester.widget<AnimatedOpacity>(dot).opacity, isNot(opacity));
    Finder panel(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(BackupPanel));
    final left = tester.getRect(panel('Database health'));
    final right = tester.getRect(panel('Backup protection'));
    expect(left.top, right.top);
    expect(left.size, right.size);
    expect(left.right, lessThan(right.left));
    expect(find.text('Matches'), findsOneWidget);
    for (final label in [
      'Databases',
      'Local backups',
      'PDF copies',
      'Photo edit copies',
      'Download copies',
      'Backup schedule'
    ]) {
      final style = tester.widget<Text>(find.text(label)).style!;
      expect(style.color, Colors.black);
      expect(style.fontSize, 15);
      expect(style.fontWeight, FontWeight.w700);
    }
    expect(find.textContaining('Last checked'), findsOneWidget);
    inspector.healthy = false;
    await tester.tap(find.text('Refresh checks'));
    await tester.pumpAndSettle();
    expect(inspector.inspections, 2);
    expect(find.text('Review required'), findsOneWidget);
    expect(find.text('Missing or changed'), findsOneWidget);
    expect(find.text('2 files'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('storage retries after a busy backup and protects cleanup',
      (tester) async {
    backup.busy = true;
    await tester
        .pumpWidget(MaterialApp(home: StorageScreen(inspector: inspector)));
    await tester.pumpAndSettle();
    expect(find.text('DATA UNAVAILABLE'), findsOneWidget);
    expect(inspector.inspections, 0);
    backup.busy = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('SYSTEM ONLINE'), findsOneWidget);
    final days = find.byType(DropdownButton<int>);
    await tester.ensureVisible(days);
    await tester.pumpAndSettle();
    await tester.tap(days);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep for 7 days').last);
    await tester.pumpAndSettle();
    expect(await inspector.cache.days(), 7);
    final clean = find.textContaining('Clear temporary copies (');
    await tester.ensureVisible(clean);
    await tester.pumpAndSettle();
    await tester.tap(clean);
    await tester.pumpAndSettle();
    expect(find.text('Clear temporary copies?'), findsOneWidget);
    expect(find.textContaining('older than 7 days'), findsOneWidget);
    expect(
        find.textContaining(
            'Saved customer records, photos, invoices and backups are kept.'),
        findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(inspector.inspections, 2);
    await tester.tap(clean);
    await tester.pumpAndSettle();
    backup.restorePending = true;
    await tester.tap(find.text('Clear copies'));
    await tester.pumpAndSettle();
    expect(find.text('DATA UNAVAILABLE'), findsOneWidget);
    expect(inspector.inspections, 2);
  });

  for (final width in [360.0, 980.0, 1120.0]) {
    testWidgets('storage fits long folders at $width px with larger text',
        (tester) async {
      setWindow(tester, Size(width, 600));
      inspector.eligible = 0;
      backup.settings =
          BackupSettings(localFolder: 'Backups/${'company' * 25}');
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(width == 360 ? 1.4 : 1.2)),
              child: child!),
          home: StorageScreen(inspector: inspector)));
      await tester.pumpAndSettle();
      expect(find.text(backup.settings!.localFolder), findsOneWidget);
      final button = find.ancestor(
          of: find.text('Clear temporary copies (0 B)'),
          matching: find.byWidgetPredicate((w) => w is FilledButton));
      await tester.ensureVisible(button);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
