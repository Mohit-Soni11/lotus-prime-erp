import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/auth/widgets/company_creation_panel.dart';
import 'package:lotus_erp/ui/auth/widgets/company_registration_input.dart';

void main() {
  testWidgets('company form validates and submits the email login',
      (tester) async {
    CompanyRegistrationInput? submitted;
    var verificationCount = 0;
    var submissionCount = 0;
    var nextSubmissionStatus = CompanySubmissionStatus.verificationExpired;
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 740,
          height: 706,
          child: CompanyCreationPanel(
            isLoading: false,
            onSubmit: (value) async {
              submitted = value;
              submissionCount++;
              return nextSubmissionStatus;
            },
            onVerifyEmail: (email) async {
              expect(email, 'owner@example.com');
              verificationCount++;
            },
            onCancelVerification: () {},
            onEmailChanged: () {},
            onBackToSignIn: () {},
          ),
        ),
      ),
    ));

    expect(find.text('Create Company'), findsOneWidget);
    expect(find.text('Back to Sign In'), findsOneWidget);
    await tester
        .tap(find.widgetWithText(ElevatedButton, 'Verify & Create Company'));
    await tester.pump();
    expect(submitted, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Shop Owner');
    await tester.enterText(fields.at(1), '9876543210');
    await tester.enterText(fields.at(2), 'Lotus Jewellers');
    await tester.enterText(fields.at(3), 'OWNER@EXAMPLE.COM');
    await tester.enterText(fields.at(4), 'SecurePass123');
    await tester.enterText(fields.at(5), 'SecurePass123');
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Verify & Create Company'))
            .onPressed,
        isNotNull);
    await tester
        .ensureVisible(find.widgetWithText(OutlinedButton, 'Verify Email'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Verify Email'));
    await tester.pumpAndSettle();
    expect(verificationCount, 1);
    expect(submitted, isNull);
    expect(find.text('Email verified and linked to Google Drive backup.'),
        findsOneWidget);
    await tester.enterText(fields.at(3), 'changed@example.com');
    await tester.pump();
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Verify & Create Company'))
            .onPressed,
        isNotNull);
    await tester.enterText(fields.at(3), 'OWNER@EXAMPLE.COM');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Verify Email'));
    await tester.pumpAndSettle();
    expect(verificationCount, 2);
    await tester
        .ensureVisible(find.widgetWithText(ElevatedButton, 'Create Company'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Company'));
    await tester.pump();

    expect(submissionCount, 1);
    expect(find.text('Google verification expired. Verify this email again.'),
        findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Verify & Create Company'))
            .onPressed,
        isNotNull);
    nextSubmissionStatus = CompanySubmissionStatus.created;
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Verify & Create Company'));
    await tester
        .tap(find.widgetWithText(ElevatedButton, 'Verify & Create Company'));
    await tester.pumpAndSettle();
    expect(verificationCount, 3);

    expect(tester.takeException(), isNull);
    expect(submissionCount, 2);
    expect(submitted?.email, 'owner@example.com');
    expect(submitted?.companyName, 'Lotus Jewellers');
    expect(submitted?.mobile, '9876543210');
  });

  testWidgets('email verification controls fit a compact login panel',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(700, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 500,
          height: 650,
          child: CompanyCreationPanel(
            isLoading: false,
            onSubmit: (_) async => CompanySubmissionStatus.created,
            onVerifyEmail: (_) async {},
            onCancelVerification: () {},
            onEmailChanged: () {},
            onBackToSignIn: () {},
          ),
        ),
      ),
    ));

    final emailField = find.byType(TextFormField).at(3);
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'owner@example.com');
    await tester.pump();
    expect(find.widgetWithText(OutlinedButton, 'Verify Email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelled Google verification returns to retry', (tester) async {
    final pending = Completer<void>();
    var cancellations = 0;
    await tester.binding.setSurfaceSize(const Size(700, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 500,
          height: 650,
          child: CompanyCreationPanel(
            isLoading: false,
            onSubmit: (_) async => CompanySubmissionStatus.created,
            onVerifyEmail: (_) => pending.future,
            onCancelVerification: () {
              cancellations++;
              pending
                  .completeError(StateError('Google sign-in was cancelled.'));
            },
            onEmailChanged: () {},
            onBackToSignIn: () {},
          ),
        ),
      ),
    ));

    await tester.enterText(
        find.byType(TextFormField).at(3), 'owner@example.com');
    await tester.pump();
    await tester
        .ensureVisible(find.widgetWithText(OutlinedButton, 'Verify Email'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Verify Email'));
    await tester.pump();
    expect(
        find.widgetWithText(OutlinedButton, 'Cancel & Retry'), findsOneWidget);
    expect(find.textContaining('Verify owner@example.com in your browser'),
        findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel & Retry'));
    await tester.pumpAndSettle();
    expect(cancellations, 1);
    expect(find.widgetWithText(OutlinedButton, 'Verify Email'), findsOneWidget);
    expect(
        find.textContaining('Google sign-in was cancelled.'), findsOneWidget);
  });
}
