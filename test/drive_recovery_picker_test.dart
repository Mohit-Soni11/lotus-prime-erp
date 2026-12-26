import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/drive_recovery_picker.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/pending_backup_button.dart';

void main() {
  testWidgets(
      'latest Drive preview shows size, missing files and selects the newest backup',
      (tester) async {
    final copies = [
      for (final day in [1, 3, 2])
        BackupRecord(
            id: '$day',
            name: 'copy',
            createdAt: DateTime(2026, 1, day),
            size: 41305,
            sha256: 'hash',
            missingMediaCount: 1)
    ];
    BackupRecord? chosen;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      chosen = await showDialog<BackupRecord>(
                          context: context,
                          builder: (_) => DriveRecoveryPicker(records: copies));
                    },
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('41 KB'), findsOneWidget);
    expect(find.textContaining('Missing attachments'), findsOneWidget);
    expect(find.text('Earlier copies'), findsNothing);
    await tester.tap(find.text('Review latest backup'));
    await tester.pumpAndSettle();
    expect(chosen?.id, '3');
  });
  testWidgets('pending Drive badge opens backup and clears when retries finish',
      (tester) async {
    final count = ValueNotifier(0);
    addTearDown(count.dispose);
    var opened = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PendingBackupButton(
                pending: count, onPressed: () => opened = true))));
    expect(find.byType(IconButton), findsNothing);
    count.value = 3;
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byType(IconButton));
    expect(opened, isTrue);
    count.value = 0;
    await tester.pumpAndSettle();
    expect(find.byType(IconButton), findsNothing);
  });
  testWidgets(
      'Drive recovery offers only the newest capture without mutating history',
      (tester) async {
    BackupRecord record(int day) => BackupRecord(
        id: '$day',
        name: '$day.lotusbackup',
        createdAt: DateTime(2026, 6, day),
        size: day * 1048576,
        sha256: 'test');
    final files = [record(1), record(2)];
    BackupRecord? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    child: const Text('Open'),
                    onPressed: () async {
                      selected = await showDialog<BackupRecord>(
                          context: context,
                          builder: (_) => DriveRecoveryPicker(records: files));
                    })))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Latest on Google Drive'), findsOneWidget);
    expect(find.textContaining('2.0 MB'), findsOneWidget);
    expect(find.textContaining('1.0 MB'), findsNothing);
    await tester.tap(find.text('Review latest backup'));
    await tester.pumpAndSettle();
    expect(selected, files.last);
    expect(files.first.id, '1');
  });
}
