import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_runtime.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_folder_catalog.dart';
import 'package:lotus_erp/features/settings/backup_restore/presentation/backup_folder_browser.dart';
import 'package:lotus_erp/ui/layout/sidebar/sidebar_backup_card.dart';

class _Catalog extends BackupFolderCatalog {
  const _Catalog() : super('');
  @override
  Future<Map<String, List<String>>> folders({int? customer}) async => {
        'Customers': ['customers'],
        'Girvi': ['girvi_loans']
      };

  @override
  Future<FolderPage> page(String table,
      {int? customer, int offset = 0, String search = ''}) async {
    if (table == 'customers') {
      return (
        rows: <Map<String, Object?>>[
          {'id': 18, 'name': 'Owner Example'}
        ],
        more: false
      );
    }
    return (
      rows: <Map<String, Object?>>[
        {'ticket_no': 'Ticket-$customer', 'status': 'Open'}
      ],
      more: false
    );
  }
}

void main() {
  testWidgets(
      'open a customer folder and follow their girvi account without restoring',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(490, 670));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BackupFolderBrowser(
                catalog: const _Catalog(),
                created: DateTime(2026),
                missing: const ['Original invoice']))));
    await tester.pumpAndSettle();
    expect(find.textContaining('missing or unreadable'), findsOneWidget);
    for (final text in [
      'Customer accounts',
      'Owner Example',
      'Girvi',
      'Girvi Loans'
    ]) {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }
    expect(find.text('Ticket-18'), findsOneWidget);
    expect(find.text('Restore Selected'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'sidebar backup card updates pending count, stays accessible when collapsed',
      (tester) async {
    final status = BackupRuntime.instance.status;
    final before = status.value;
    addTearDown(() => status.value = before);
    var taps = 0;
    for (final collapsed in [false, true]) {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SizedBox(
                  width: collapsed ? 52 : 206,
                  child: SidebarBackupCard(
                      collapsed: collapsed, onTap: () => taps++)))));
      status.value = (
        title: 'Drive pending · 2',
        detail: 'Open to review or retry',
        warning: true,
        busy: false
      );
      await tester.pump();
      if (!collapsed) expect(find.text('Drive pending · 2'), findsOneWidget);
      await tester.tap(find.byType(SidebarBackupCard));
      expect(tester.takeException(), isNull);
    }
    expect(taps, 2);
  });
}
