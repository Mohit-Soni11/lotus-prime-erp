import 'dart:async';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/notifications/application/notification_center_controller.dart';
import 'package:lotus_erp/features/notifications/domain/notification_item.dart';
import 'package:lotus_erp/features/notifications/presentation/notification_center_screen.dart';
import 'package:lotus_erp/features/notifications/presentation/notification_theme.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_reminder.dart';

BackupReminder _alert(BackupUrgency urgency) =>
    (since: DateTime.utc(2026, 12, 20), urgency: urgency, first: false);

void main() {
  test(
      'only the owner gets one protected reminder, unread again at escalation and removed on backup',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final alerts =
        ValueNotifier<BackupReminder?>(_alert(BackupUrgency.reminder));
    final center = NotificationCenterController(db, reminder: alerts);
    addTearDown(() async {
      center.dispose();
      alerts.dispose();
      await db.close();
    });
    Future<List<NotificationItem>> next() => center.stream
        .map((rows) => rows.where((item) => item.isBackupReminder).toList())
        .first
        .timeout(const Duration(seconds: 8));
    var pending = next();
    await center.start('staff');
    expect(await pending, isEmpty);
    pending = next();
    await center.start('OWNER');
    final row = (await pending).single;
    expect(row.isProtected, isTrue);
    expect(row.isRead, isFalse);
    pending = next();
    await center.markRead(row);
    expect((await pending).single.isRead, isTrue);
    pending = next();
    await center.clearMessages();
    expect((await pending).single.isRead, isTrue);
    for (final severity in [BackupUrgency.warning, BackupUrgency.critical]) {
      pending = next();
      alerts.value = _alert(severity);
      final updated = (await pending).single;
      expect(updated.isRead, isFalse);
      expect(updated.storageKey, row.storageKey);
      expect(
          updated.desc,
          contains(
              severity == BackupUrgency.warning ? '48 hours' : '72 hours'));
      await center.markRead(updated);
    }
    pending = next();
    alerts.value = null;
    expect(await pending, isEmpty);
  });

  testWidgets(
      'Back Up Now starts one backup and a successful save clears the live card',
      (tester) async {
    final rows = StreamController<List<NotificationItem>>.broadcast();
    addTearDown(rows.close);
    final finished = Completer<String>();
    var attempts = 0;
    NotificationItem item(BackupUrgency level) =>
        NotificationCenterController.backupItem(_alert(level));
    await tester.pumpWidget(MaterialApp(
        home: NotificationCenterScreen(
      initialItems: [item(BackupUrgency.reminder)],
      stream: rows.stream,
      onMarkAllRead: () async {},
      onSelect: (_) => fail('Button should start a backup directly'),
      onBackup: () {
        attempts++;
        return finished.future;
      },
    )));
    for (final stage in BackupUrgency.values) {
      rows.add([item(stage)]);
      await tester.pumpAndSettle();
      expect(find.text('Back Up Now'), findsOneWidget);
      final icon = tester.widget<Icon>(find.byIcon(Icons.backup_outlined));
      expect(
          icon.color,
          [
            NotificationTheme.gold,
            Colors.orange,
            NotificationTheme.red
          ][stage.index]);
    }
    await tester.tap(find.text('Back Up Now'));
    await tester.pump();
    await tester.tap(find.text('Back Up Now'));
    expect(attempts, 1);
    rows.add([]);
    finished.complete('Backup verified.');
    await tester.pumpAndSettle();
    expect(find.text('Back Up Now'), findsNothing);
    expect(find.text('Backup verified.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed Back Up Now stays visible and permits retry',
      (tester) async {
    final item =
        NotificationCenterController.backupItem(_alert(BackupUrgency.critical));
    await tester.pumpWidget(MaterialApp(
        home: NotificationCenterScreen(
      initialItems: [item],
      stream: const Stream.empty(),
      onMarkAllRead: () async {},
      onSelect: (_) {},
      onBackup: () async => throw StateError('Failed backup'),
    )));
    await tester.tap(find.text('Back Up Now'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Could not complete the backup'), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Back Up Now'))
            .onPressed,
        isNotNull);
  });
}
