import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/auth/services/auth_result.dart';
import 'package:lotus_erp/ui/auth/services/password_recovery_actions.dart';
import 'package:lotus_erp/ui/auth/widgets/password_recovery_panel.dart';

class _RecoveryActions implements PasswordRecoveryActions {
  Future<AuthResult> Function(String email)? sendOverride;
  @override
  Future<AuthResult> sendPasswordResetEmail(String email) => sendOverride !=
          null
      ? sendOverride!(email)
      : Future.value(const AuthResult(AuthResultCode.success, 'Link sent.'));
}

void main() {
  testWidgets('pending email authorization can be cancelled from recovery',
      (tester) async {
    final actions = _RecoveryActions();
    final pending = Completer<AuthResult>();
    actions.sendOverride = (_) => pending.future;
    var backCalls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 740,
                height: 706,
                child: PasswordRecoveryPanel(
                    authService: actions,
                    onBackToSignIn: () => backCalls++)))));
    await tester.enterText(find.byType(TextField).first, 'owner@example.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pump();
    expect(find.text('Sending recovery link…'), findsOneWidget);
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel and return');
    expect(tester.widget<OutlinedButton>(cancel).onPressed, isNotNull);
    await tester.tap(cancel);

    expect(backCalls, 1);
    pending.complete(const AuthResult(AuthResultCode.failure, 'Cancelled.'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('unexpected email error restores the recovery actions',
      (tester) async {
    final actions = _RecoveryActions()
      ..sendOverride = (_) async => throw StateError('network failed');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 740,
                height: 706,
                child: PasswordRecoveryPanel(
                    authService: actions, onBackToSignIn: () {})))));
    await tester.enterText(find.byType(TextField).first, 'owner@example.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pump();
    expect(
        find.text(
            'Could not send the recovery link. Check your connection and try again.'),
        findsOneWidget);
    expect(find.text('Send Reset Link'), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'Back to Sign In'))
            .onPressed,
        isNotNull);
  });

  testWidgets(
      'browser reset gives instructions, change, resend and sign-in without pasting',
      (tester) async {
    var backCalls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 740,
                height: 706,
                child: PasswordRecoveryPanel(
                    authService: _RecoveryActions(),
                    onBackToSignIn: () => backCalls++)))));
    expect(find.text('Forgot Password'), findsOneWidget);
    expect(find.textContaining('offline'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'owner@example.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Check Your Email'), findsWidgets);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('in your browser'), findsOneWidget);
    expect(find.textContaining('Resend in'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.ensureVisible(find.text('Resend Link'));
    await tester.tap(find.text('Resend Link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Resend in'), findsOneWidget);
    await tester.ensureVisible(find.text('Change'));
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('owner@example.com'), findsOneWidget);
    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Back to Sign In'));
    await tester.tap(find.text('Back to Sign In'));
    expect(backCalls, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
