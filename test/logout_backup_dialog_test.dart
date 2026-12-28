import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_exit_dialog.dart';

class _Backups extends ChangeNotifier implements BackupCoordinator {
  bool current = false;
  bool fail = false;
  bool changedDuringSave = false;
  bool? uploaded;
  int checks = 0;
  @override
  bool busy = false;
  @override
  bool get signingIn => false;
  @override
  bool get restorePending => false;
  @override
  int get pendingUploads => 0;
  @override
  BackupSettings get settings => const BackupSettings(
      localFolder: 'Local backups', googleDriveEnabled: true);

  @override
  Future<bool> isLogoutBackupCurrent({BackupRecord? justSaved}) async {
    checks++;
    return current;
  }

  @override
  Future<BackupRecord> backupForExit(
      {required bool uploadNow, String? folder}) async {
    uploaded = uploadNow;
    if (fail) throw StateError('Folder unavailable');
    current = !changedDuringSave;
    return BackupRecord(
        id: '1',
        name: 'copy',
        createdAt: DateTime.now(),
        size: 5,
        sha256: 'test',
        driveId: uploadNow ? 'drive' : null);
  }

  void scheduledBackupDone() {
    current = true;
    busy = false;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Backups controller;
  bool? approved;
  setUp(() {
    controller = _Backups();
    approved = null;
  });
  Future<void> logout(WidgetTester tester, {bool closing = false}) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () async {
                        approved = await showDialog<bool>(
                          context: context,
                          builder: (_) => BackupExitDialog(
                              controller: controller, logout: !closing),
                        );
                      },
                      child: const Text('Logout'),
                    )))));
    await tester.tap(find.text('Logout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('unchanged logout goes straight through without a new backup',
      (tester) async {
    controller.current = true;
    await logout(tester);
    expect(approved, isTrue);
    expect(controller.uploaded, isNull);
    expect(find.text('Back up and log out'), findsNothing);
  });

  testWidgets('unchanged window close skips the backup prompt and save',
      (tester) async {
    controller.current = true;
    await logout(tester, closing: true);
    expect(approved, isTrue);
    expect(controller.checks, 1);
    expect(controller.uploaded, isNull);
    expect(find.text('Back up and close'), findsNothing);
  });

  testWidgets('close waits for a scheduled copy instead of asking twice',
      (tester) async {
    controller.busy = true;
    await logout(tester, closing: true);
    expect(approved, isNull);
    expect(find.text('Back up and close'), findsNothing);
    controller.scheduledBackupDone();
    await tester.pumpAndSettle();
    expect(approved, isTrue);
    expect(controller.uploaded, isNull);
  });

  testWidgets('close prompts on changes and rechecks after saving',
      (tester) async {
    controller.changedDuringSave = true;
    await logout(tester, closing: true);
    expect(find.text('Back up and close'), findsOneWidget);
    await tester.tap(find.text('Local Backup & Close'));
    await tester.pumpAndSettle();
    expect(approved, isNull);
    expect(find.textContaining('latest records could not be confirmed'),
        findsOneWidget);
    controller.changedDuringSave = false;
    await tester.tap(find.text('Local Backup & Close'));
    await tester.pumpAndSettle();
    expect(approved, isTrue);
  });

  testWidgets(
      'scheduled backup completing during logout avoids a second prompt',
      (tester) async {
    controller.busy = true;
    await logout(tester);
    expect(approved, isNull);
    expect(find.text('Checking latest backup'), findsOneWidget);
    controller.scheduledBackupDone();
    await tester.pumpAndSettle();
    expect(approved, isTrue);
    expect(controller.uploaded, isNull);
  });

  testWidgets('new movement shows both destinations, cancel stays logged in',
      (tester) async {
    await logout(tester);
    expect(find.text('Back up and log out'), findsOneWidget);
    expect(find.text('Local + Drive & Log out'), findsOneWidget);
    expect(find.text('Local Backup & Log out'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(approved, isFalse);
    expect(controller.uploaded, isNull);
  });

  for (final drive in [false, true]) {
    testWidgets('save, check again and log out with Drive = $drive',
        (tester) async {
      await logout(tester);
      await tester.tap(find
          .text(drive ? 'Local + Drive & Log out' : 'Local Backup & Log out'));
      await tester.pumpAndSettle();
      expect(controller.uploaded, drive);
      expect(controller.checks, 2);
      expect(approved, isTrue);
    });
  }

  testWidgets('failed backup and late movement both keep the session open',
      (tester) async {
    controller.fail = true;
    await logout(tester);
    await tester.tap(find.text('Local Backup & Log out'));
    await tester.pumpAndSettle();
    expect(approved, isNull);
    expect(find.text('Folder unavailable'), findsOneWidget);
    controller.fail = false;
    controller.changedDuringSave = true;
    await tester.tap(find.text('Local Backup & Log out'));
    await tester.pumpAndSettle();
    expect(approved, isNull);
    expect(find.textContaining('latest records could not be confirmed'),
        findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(approved, isFalse);
  });
}
