import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_schedule.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/google_drive_client.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_history_panel.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_exit_dialog.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_protection_panel.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_restore_screen.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_workspace_app_bar.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_workspace_theme.dart';
import 'package:lotus_erp/ui/settings/settings_dashboard/settings_screen.dart';
import 'dart:io';
import 'backup_restore_test_support.dart';
import 'google_drive_backup_test_support.dart';

class _LoopbackHttpOverrides extends HttpOverrides {}

Future<(BackupFixture, BackupCoordinator)> _controller({
  GoogleDriveClient applicationClient = const GoogleDriveClient(clientId: ''),
  Future<bool> Function(Uri)? openBrowser,
  FakeBackupHttp? transport,
  Future<String> Function()? keyProvider,
  Future<void> Function()? requireOwner,
}) async {
  final fixture =
      BackupFixture(await Directory.systemTemp.createTemp('lotus-backup-ui-'));
  await fixture.seed();
  final http = transport ??
      FakeBackupHttp((a, b, c, d) async => backupJsonResponse({'files': []}));
  final controller = BackupCoordinator(
      keyProvider: keyProvider,
      locations: fixture.locations,
      store: BackupStore(fixture.locations),
      preferences: fixture.preferences,
      drive: GoogleDriveBackupService(
          auth: GoogleDriveAuth(
              http: http,
              secrets: MemoryBackupSecrets(),
              applicationClient: applicationClient,
              openBrowser: openBrowser),
          http: http),
      restore: BackupRestoreService(fixture.locations, fixture.preferences,
          clearSession: () async {}),
      requireOwner: requireOwner ?? () async {});
  await controller.initialize();
  return (fixture, controller);
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  testWidgets(
      'restore receipt is visible before any new backup or cloud refresh',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller();
    });
    final controller = data.$2;
    await tester.binding.setSurfaceSize(const Size(1366, 1000));
    addTearDown(() async {
      controller.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    controller.settings = controller.settings!
        .copyWith(restoredFrom: DateTime(2026, 12, 26, 11, 46));
    await tester.pumpWidget(MaterialApp(
        home: BackupRestoreScreen(controller: controller, onBack: () {})));
    await _pump(tester);
    expect(find.text('Restored from'), findsOneWidget);
    expect(find.text('26 Dec 2026, 11:46 AM'), findsOneWidget);
    expect(find.text('No backup yet'), findsNothing);
  });

  testWidgets('background backup keeps folder and schedule editing available',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller();
    });
    final controller = data.$2;
    await tester.binding.setSurfaceSize(const Size(1366, 1000));
    addTearDown(() async {
      controller.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    controller
      ..background = true
      ..busy = true
      ..phase = 'Creating a verified local backup';
    await tester.pumpWidget(MaterialApp(
        home: BackupRestoreScreen(controller: controller, onBack: () {})));
    await _pump(tester);
    expect(find.textContaining('Working in the background'), findsOneWidget);
    expect(find.text('LOADING DATA'), findsNothing);
    expect(
        tester
            .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'Open Folder'))
            .onPressed,
        isNotNull);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Back Up Now'))
            .onPressed,
        isNull);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Save Schedule'))
            .onPressed,
        isNull);
    final frequency = find.byKey(const ValueKey('backup-frequency'));
    await tester.ensureVisible(frequency);
    await tester.tap(frequency);
    await _pump(tester);
    expect(find.text('Weekly'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('exit can stop a pending owner check and enable local backup',
      (tester) async {
    final pending = Completer<void>();
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller(requireOwner: () => pending.future);
    });
    addTearDown(() async {
      data.$2.dispose();
      await data.$1.directory.delete(recursive: true);
    });
    final connection = data.$2.connectGoogle();
    final failed = expectLater(connection, throwsStateError);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: BackupExitDialog(controller: data.$2))));
    final action = find.widgetWithText(FilledButton, 'Local Backup & Close');
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    await tester.tap(find.text('Cancel Google sign-in'));
    await tester.pumpAndSettle();
    await failed;
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    pending.complete();
    await tester.pump();
    expect(data.$2.busy, isFalse);
  });

  testWidgets('backup key dialog rejects the login password before download',
      (tester) async {
    String? result;
    var project = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await requestBackupKey(context,
                          allowMobile: true,
                          onProjectImport: (enabled) => project = enabled);
                    },
                    child: const Text('Recover'))))));
    await tester.tap(find.text('Recover'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'owner-password');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.textContaining('login password cannot unlock'), findsOneWidget);
    expect(result, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(project, isTrue);
    expect(result, '9876543210');
  });
  testWidgets(
      'exit shows configured destinations and cancel keeps the app open',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller();
    });
    addTearDown(() async {
      data.$2.dispose();
      await data.$1.directory.delete(recursive: true);
    });
    bool? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await showDialog<bool>(
                          context: context,
                          builder: (_) =>
                              BackupExitDialog(controller: data.$2));
                    },
                    child: const Text('Exit'))))));
    for (final drive in [false, true]) {
      data.$2.settings = data.$2.settings!.copyWith(googleDriveEnabled: drive);
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Local Backup & Close'), findsOneWidget);
      expect(find.text('Local + Drive & Close'),
          drive ? findsOneWidget : findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
      expect(data.$2.records, isEmpty);
    }
  });

  testWidgets('owner can access backup protection at narrow window widths',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller(keyProvider: () async => 'TEST_KEY');
    });
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() async {
      data.$2.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(MaterialApp(
        home: BackupRestoreScreen(controller: data.$2, onBack: () {})));
    await _pump(tester);
    expect(find.text('Check records'), findsOneWidget);
    expect(find.text('TEST_KEY'), findsNothing);
    expect(find.text('View recovery key'), findsNothing);
    expect(find.text('Set up mobile recovery'), findsNothing);
    await tester.ensureVisible(find.text('Advanced recovery'));
    await tester.tap(find.text('Advanced recovery'));
    await tester.pumpAndSettle();
    expect(find.text('Export emergency recovery file'), findsOneWidget);
    expect(find.text('TEST_KEY'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recovery shows only the latest across all destinations',
      (tester) async {
    final records = [
      BackupRecord(
          id: 'local',
          name: 'local.lotusbackup',
          createdAt: DateTime.utc(2026, 11, 22, 8),
          size: 1024,
          sha256: 'a' * 64,
          localPath: 'C:/Backups/local.lotusbackup'),
      BackupRecord(
          id: 'drive',
          name: 'drive.lotusbackup',
          createdAt: DateTime.utc(2026, 11, 22, 9),
          size: 1024,
          sha256: 'b' * 64,
          driveId: 'drive-backup'),
      BackupRecord(
          id: 'both',
          name: 'both.lotusbackup',
          createdAt: DateTime.utc(2026, 11, 22, 10),
          size: 1024,
          sha256: 'c' * 64,
          localPath: 'C:/Backups/both.lotusbackup',
          driveId: 'both-backup'),
    ];
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BackupHistoryPanel(
                    records: records,
                    enabled: true,
                    connected: true,
                    onRefreshCloud: () {},
                    onRestore: (_) {},
                    onRetryUpload: (_) {},
                    onPickLocal: () {})))));
    await tester.pump();
    expect(find.byKey(const ValueKey('backup-row-local')), findsNothing);
    expect(find.byKey(const ValueKey('backup-row-drive')), findsNothing);
    expect(find.byKey(const ValueKey('backup-row-both')), findsOneWidget);
    expect(find.text('Local + Google Drive'), findsWidgets);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.text('Restore Backup File'), findsOneWidget);
  });

  testWidgets('recovery restores only the backup selected by the user',
      (tester) async {
    final local = BackupRecord(
        id: 'local',
        name: 'local.lotusbackup',
        createdAt: DateTime.utc(2026, 11, 22, 8),
        size: 1024,
        sha256: 'a' * 64,
        localPath: 'C:/Backups/local.lotusbackup');
    final drive = BackupRecord(
        id: 'drive',
        name: 'drive.lotusbackup',
        createdAt: DateTime.utc(2026, 11, 22, 9),
        size: 1024,
        sha256: 'b' * 64,
        driveId: 'drive-backup');
    BackupRecord? restored;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BackupHistoryPanel(
                records: [local, drive],
                enabled: true,
                connected: true,
                onRefreshCloud: () {},
                onRestore: (record) => restored = record,
                onRetryUpload: (_) {},
                onPickLocal: () {}))));

    final restoreSelected = find.widgetWithText(FilledButton, 'Restore Latest');
    expect(tester.widget<FilledButton>(restoreSelected).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('backup-row-drive')));
    await tester.pump();
    await tester.tap(restoreSelected);

    expect(restored?.id, 'drive');
  });

  testWidgets('old copies are never selectable from the latest recovery card',
      (tester) async {
    final older = BackupRecord(
        id: 'older',
        name: 'older.lotusbackup',
        createdAt: DateTime.utc(2026, 11, 21),
        size: 1024,
        sha256: 'a' * 64,
        localPath: 'C:/Backups/older.lotusbackup');
    final latest = BackupRecord(
        id: 'latest',
        name: 'latest.lotusbackup',
        createdAt: DateTime.utc(2026, 11, 22),
        size: 2048,
        sha256: 'b' * 64,
        localPath: 'C:/Backups/latest.lotusbackup');
    BackupRecord? restored;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: BackupHistoryPanel(
                    records: [older, latest],
                    enabled: true,
                    connected: false,
                    onRefreshCloud: () {},
                    onRestore: (record) => restored = record,
                    onRetryUpload: (_) {},
                    onPickLocal: () {})))));
    expect(find.text('Latest backup'), findsOneWidget);
    expect(find.textContaining('Earlier recovery points'), findsNothing);
    expect(find.byKey(const ValueKey('backup-row-older')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('backup-row-latest')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore Latest'));
    expect(restored?.id, 'latest');
  });

  for (final width in [500.0, 1600.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('backup workspace at $width px and $scale text scale',
          (tester) async {
        late (BackupFixture, BackupCoordinator) data;
        await tester.runAsync(() async {
          data = await _controller();
        });
        await tester.binding.setSurfaceSize(Size(width, 1000));
        addTearDown(() async {
          data.$2.dispose();
          await tester
              .runAsync(() => data.$1.directory.delete(recursive: true));
          await tester.binding.setSurfaceSize(null);
        });
        await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
                data: MediaQueryData(
                    size: Size(width, 1000),
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true),
                child:
                    BackupRestoreScreen(controller: data.$2, onBack: () {}))));
        await _pump(tester);
        for (final title in [
          'Local Backup',
          'Google Drive Backup',
          'Backup Schedule',
          'Backups & Recovery'
        ]) {
          await tester.ensureVisible(find.text(title));
          await _pump(tester);
          expect(tester.takeException(), isNull, reason: title);
        }
        if (width >= 1050) {
          Size card(String label) => tester.getSize(find
              .ancestor(
                  of: find.text(label), matching: find.byType(BackupPanel))
              .first);
          expect(card('Local Backup'), card('Google Drive Backup'));
        }
        expect(find.text('BACKUP & RESTORE'), findsOneWidget);
        expect(find.text('Restore Backup File'), findsOneWidget);
        expect(find.text('Back Up Now'), findsOneWidget);
        expect(find.text('Business Data Backup'), findsOneWidget);
        expect(find.text('Backup Type'), findsOneWidget);
        expect(find.text('Next Backup'), findsNothing);
        final theme = Theme.of(tester.element(find.text('Local Backup')));
        expect(theme.brightness, Brightness.light);
        expect(theme.scaffoldBackgroundColor, BackupWorkspaceTheme.canvas);
      });
    }
  }

  testWidgets(
      'schedule saves and Google connection has no developer setup flow',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller();
    });
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() async {
      data.$2.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(MaterialApp(
        home: BackupRestoreScreen(controller: data.$2, onBack: () {})));
    await _pump(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('backup-frequency')));
    await tester.tap(find.byKey(const ValueKey('backup-frequency')));
    await _pump(tester);
    await tester.tap(find.text('Weekly').last);
    await _pump(tester);
    await tester.ensureVisible(find.text('Save Schedule'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Save Schedule'));
    });
    await _pump(tester);
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (data.$2.settings!.schedule.frequency != BackupFrequency.weekly &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pump(const Duration(seconds: 3));
    await _pump(tester);
    expect(data.$2.settings!.schedule.frequency, BackupFrequency.weekly);
    expect(find.text('Edit Schedule'), findsOneWidget);
    expect(find.byKey(const ValueKey('backup-frequency')), findsNothing);
    await tester.ensureVisible(find.text('Edit Schedule'));
    await tester.tap(find.text('Edit Schedule'));
    await _pump(tester);
    expect(find.byKey(const ValueKey('backup-frequency')), findsOneWidget);
    expect(find.text('Set Up Google Drive'), findsNothing);
    expect(find.text('Connection Setup'), findsNothing);
    expect(find.text('Import Desktop Client JSON'), findsNothing);
    await tester.ensureVisible(find.text('Connect Google Account'));
    await tester.tap(find.text('Connect Google Account'));
    await _pump(tester);
    expect(data.$2.drive.auth.connected, isFalse);
    expect(data.$2.error, contains('not available in this build'));
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Connect opens Google directly and shows the connected account',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    var browserOpened = false;
    await tester.runAsync(() async {
      data = await _controller(
          applicationClient: const GoogleDriveClient(
              clientId: 'test.apps.googleusercontent.com'),
          transport: FakeBackupHttp((uri, method, headers, body) async {
            if (uri.path == '/token') {
              return backupJsonResponse({
                'access_token': 'test-access',
                'refresh_token': 'test-refresh',
                'expires_in': 3600,
                'scope': '${GoogleDriveAuth.driveScope} openid email'
              });
            }
            return backupJsonResponse(uri.path == '/v1/userinfo'
                ? {
                    'email': 'owner@example.test',
                    'sub': 'test-owner',
                    'email_verified': true
                  }
                : {'files': []});
          }),
          openBrowser: (uri) async {
            browserOpened = true;
            expect(uri.host, 'accounts.google.com');
            final callback = Uri.parse(uri.queryParameters['redirect_uri']!)
                .replace(queryParameters: {
              'state': uri.queryParameters['state']!,
              'code': 'test-code'
            });
            expect(callback.host, '127.0.0.1');
            final client = _LoopbackHttpOverrides().createHttpClient(null);
            try {
              await (await (await client.getUrl(callback)).close())
                  .drain<void>();
            } finally {
              client.close(force: true);
            }
            return true;
          });
    });
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() async {
      data.$2.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(MaterialApp(
        home: BackupRestoreScreen(controller: data.$2, onBack: () {})));
    await _pump(tester);
    await tester.ensureVisible(find.text('Connect Google Account'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Connect Google Account'));
      await Future.doWhile(() async {
        if (!data.$2.busy) return false;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return true;
      }).timeout(const Duration(seconds: 5));
    });
    await _pump(tester);
    expect(browserOpened, isTrue);
    expect(data.$2.drive.auth.connected, isTrue, reason: data.$2.error);
    expect(data.$2.settings!.googleDriveEnabled, isFalse);
    expect(find.text('owner@example.test'), findsOneWidget);
    expect(find.text('Reconnect Google'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Google Drive Backup not selected'));
      await Future.doWhile(() async {
        if (!data.$2.busy) return false;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return true;
      }).timeout(const Duration(seconds: 5));
    });
    await _pump(tester);
    expect(data.$2.settings!.googleDriveEnabled, isTrue);
    await tester.ensureVisible(find.byTooltip('Local Backup selected'));
    await _pump(tester);
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Local Backup selected'));
      await Future.doWhile(() async {
        if (!data.$2.busy) return false;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return true;
      }).timeout(const Duration(seconds: 5));
    });
    await _pump(tester);
    expect(data.$2.settings!.localEnabled, isFalse);
    expect(data.$2.settings!.googleDriveEnabled, isTrue);
    expect(
        (await tester.runAsync(data.$2.store.settings))!.localEnabled, isFalse);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings backup card opens a root workspace and Back returns',
      (tester) async {
    late (BackupFixture, BackupCoordinator) data;
    await tester.runAsync(() async {
      data = await _controller();
    });
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    final root = GlobalKey<NavigatorState>();
    final router =
        GoRouter(navigatorKey: root, initialLocation: '/settings', routes: [
      ShellRoute(
          builder: (_, __, child) => Row(children: [
                const SizedBox(width: 180, child: Text('Sidebar navigation')),
                Expanded(child: child)
              ]),
          routes: [
            GoRoute(
                path: '/settings',
                builder: (context, _) => SettingsScreen(
                    onNavigate: (id) => context.push(RouteMapper.toPath(id)))),
          ]),
      GoRoute(
          path: RoutePaths.settingsBackupRestore,
          parentNavigatorKey: root,
          builder: (context, _) => BackupRestoreScreen(
              controller: data.$2, onBack: () => context.pop())),
    ]);
    addTearDown(() async {
      router.dispose();
      data.$2.dispose();
      await tester.runAsync(() => data.$1.directory.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await _pump(tester);
    await tester.ensureVisible(find.text('Backup & Restore'));
    await tester.tap(find.text('Backup & Restore'));
    await _pump(tester);
    expect(find.byType(BackupWorkspaceAppBar), findsOneWidget);
    expect(find.text('Sidebar navigation').hitTestable(), findsNothing);
    expect(tester.getSize(find.byType(BackupWorkspaceAppBar)).width, 1280);
    await tester.tap(find.byTooltip('Back'));
    await _pump(tester);
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Sidebar navigation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
