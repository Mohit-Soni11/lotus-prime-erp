import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/authentication/application/auth_service.dart';
import 'package:lotus_erp/features/authentication/data/local_account_repository.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'package:lotus_erp/features/company_sync/presentation/device_recovery_dialog.dart';
import 'cloud_auth_fixture.dart';

void main() {
  Future<AuthService> open(WidgetTester tester,
      {required bool waiting, bool frozen = false}) async {
    final auth = AuthService.withGateway(LocalAccountRepository(),
        sessionStore: TestSessions(), cloud: TestFirebase());
    final time = DateTime.now().millisecondsSinceEpoch;
    auth.recovery = RecoveryRequired(
        SyncHead(1, 'other', 'copy', 'hash', 10, 'key',
            savedAt: time,
            frozen: frozen,
            until: time + (waiting ? 600000 : -1000)),
        'tag');
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showDialog<bool>(
                        context: context,
                        builder: (_) => DeviceRecoveryDialog(
                            email: 'owner@example.com', auth: auth)),
                    child: const Text('Start'))))));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    return auth;
  }

  for (final waiting in [true, false]) {
    testWidgets(
        'owner confirmation required for ${waiting ? "lock" : "takeover"}',
        (tester) async {
      final auth = await open(tester, waiting: waiting);
      expect(
          find.text(
              waiting ? 'Lock previous laptop' : 'Recover and take control'),
          findsOneWidget);
      bool canProceed() =>
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed !=
          null;
      expect(canProceed(), isFalse);
      await tester.enterText(find.byType(TextField), 'confirmation');
      await tester.pump();
      expect(canProceed(), isFalse);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(canProceed(), isTrue);
      if (waiting) {
        auth.recovery = const RecoveryRequired(
            SyncHead(1, 'other', 'copy', 'hash', 10, 'key', until: 1), 'tag');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Recover and take control'), findsOneWidget);
        expect(canProceed(), isFalse,
            reason: 'Lock consent cannot authorize recovery');
      }
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DeviceRecoveryDialog), findsNothing);
    });
  }

  testWidgets(
      'planned Drive transfer shows a restore prompt without a lost device warning',
      (tester) async {
    final auth = await open(tester, waiting: false);
    auth.recovery = const DriveRestoreRequired(
        SyncHead(2, SyncHead.released, 'copy', 'hash', 32, 'key'), 'tag');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Business data found'), findsOneWidget);
    expect(find.text('Restore business data'), findsOneWidget);
    expect(find.textContaining('same Google account'), findsOneWidget);
    expect(find.textContaining('old laptop'), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a frozen device must wait for offline expiry', (tester) async {
    await open(tester, waiting: true, frozen: true);
    expect(find.text('Previous laptop locked'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
