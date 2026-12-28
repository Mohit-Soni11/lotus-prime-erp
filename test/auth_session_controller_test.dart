import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/router/app_router.dart';
import 'package:lotus_erp/ui/auth/auth_gate_screen.dart';
import 'package:lotus_erp/ui/auth/services/auth_result.dart';
import 'package:lotus_erp/ui/auth/services/auth_session_controller.dart';
import 'package:lotus_erp/ui/auth/services/auth_session_gateway.dart';
import 'package:lotus_erp/ui/startup/startup_progress_app.dart';

class _FakeGateway implements AuthSessionGateway {
  final events = StreamController<String?>.broadcast(sync: true);
  String? userId;
  SessionCheck nextCheck =
      const SessionCheck(SessionCheckStatus.authorized, '');
  AuthResult nextLogin = const AuthResult(AuthResultCode.success, 'Signed in.');
  Completer<AuthResult>? pendingRegistration;
  int signOutCount = 0;

  @override
  Stream<String?> authUserIds() => events.stream;

  @override
  String? get currentUserId => userId;

  void emit(String? id) {
    userId = id;
    events.add(id);
  }

  @override
  Future<SessionCheck> validateCurrentSession() async => nextCheck;

  @override
  Future<AuthResult> loginUser({
    required String username,
    required String password,
  }) async {
    if (nextLogin.isSuccess) emit('owner-1');
    return nextLogin;
  }

  @override
  Future<AuthResult> registerOwner({
    required String username,
    required String password,
    required String ownerName,
    required String mobile,
    String? companyName,
  }) async {
    emit('new-owner');
    if (pendingRegistration case final pending?) {
      return pending.future;
    }
    return const AuthResult(AuthResultCode.success, 'Created.');
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    emit(null);
  }

  Future<void> dispose() => events.close();
}

void main() {
  late _FakeGateway gateway;
  late AuthSessionController session;

  setUp(() {
    gateway = _FakeGateway();
    session = AuthSessionController(gateway: gateway)..start();
  });

  tearDown(() async {
    session.dispose();
    await gateway.dispose();
  });

  for (final destination in [
    AuthSessionStatus.authorized,
    AuthSessionStatus.signedOut,
    AuthSessionStatus.unavailable,
  ]) {
    testWidgets('first route waits for the initial $destination result',
        (tester) async {
      final remote = _FakeGateway();
      final active = AuthSessionController(gateway: remote);
      try {
        AuthSessionStatus? firstStatus;
        final startup = initAuthRouting(controller: active).then((_) {
          firstStatus = active.status;
        });
        await tester.pump(const Duration(seconds: 2));
        expect(firstStatus, isNull);
        if (destination == AuthSessionStatus.unavailable) {
          remote.nextCheck = const SessionCheck(
            SessionCheckStatus.unavailable,
            'Connection unavailable.',
          );
        }
        remote.emit(
            destination == AuthSessionStatus.signedOut ? null : 'owner-1');
        await tester.pump();
        expect(firstStatus, destination);
        await startup;
      } finally {
        active.dispose();
        await remote.dispose();
      }
    });
  }

  testWidgets('slow startup stays locked until the same check succeeds',
      (tester) async {
    final remote = _FakeGateway();
    final active = AuthSessionController(gateway: remote);
    try {
      final startup = initAuthRouting(controller: active);
      await tester.pump(const Duration(seconds: 10));
      await startup;
      expect(active.status, AuthSessionStatus.checking);
      await tester
          .pumpWidget(MaterialApp(home: AuthGateScreen(session: active)));
      expect(
          find.textContaining('Opening your company workspace'), findsNothing);
      expect(find.text('Retry'), findsNothing);
      remote.emit('owner-1');
      await tester.pump();
      expect(active.status, AuthSessionStatus.authorized);
    } finally {
      active.dispose();
      await remote.dispose();
    }
  });

  testWidgets('restore restart retains its keep-open notice', (tester) async {
    await tester.pumpWidget(const RestoreRestartApp());
    expect(find.textContaining('Please keep this window open'), findsOneWidget);
  });

  testWidgets('startup shows no failure while waiting for dashboard or login',
      (tester) async {
    final remote = _FakeGateway();
    final active = AuthSessionController(gateway: remote)..start();
    void expectProgress() {
      expect(find.text('Sign-in unavailable'), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Sign out'), findsNothing);
      expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);
      expect(
          find.textContaining('Opening your company workspace'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    }

    try {
      // Keep the outgoing gate mounted through the frames before route disposal.
      await tester
          .pumpWidget(MaterialApp(home: AuthGateScreen(session: active)));
      expect(active.status, AuthSessionStatus.checking);
      expectProgress();
      remote.emit('owner-1');
      await tester.pump();
      await tester.pump();
      expect(active.status, AuthSessionStatus.authorized);
      expectProgress();

      remote.emit(null);
      await tester.pump();
      expect(active.status, AuthSessionStatus.signedOut);
      expectProgress();
    } finally {
      active.dispose();
      await remote.dispose();
    }
  });

  testWidgets('a real verification failure shows the reason and allows retry',
      (tester) async {
    final remote = _FakeGateway();
    final active = AuthSessionController(gateway: remote)..start();
    try {
      await tester
          .pumpWidget(MaterialApp(home: AuthGateScreen(session: active)));
      remote.nextCheck = const SessionCheck(
        SessionCheckStatus.unavailable,
        'Connection unavailable.',
      );
      remote.emit('owner-1');
      await tester.pump();
      await tester.pump();
      expect(find.text('Sign-in unavailable'), findsOneWidget);
      expect(find.text('Connection unavailable.'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);

      remote.nextCheck = const SessionCheck(SessionCheckStatus.authorized, '');
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(active.status, AuthSessionStatus.authorized);
      expect(find.text('Sign-in unavailable'), findsNothing);
      expect(find.text('Retry'), findsNothing);
    } finally {
      active.dispose();
      await remote.dispose();
    }
  });

  test('restored session reaches dashboard only after validation', () async {
    gateway.emit('owner-1');
    expect(session.status, AuthSessionStatus.checking);
    await Future<void>.delayed(Duration.zero);
    expect(session.status, AuthSessionStatus.authorized);
  });

  testWidgets(
      'active session is rechecked after five minutes and locked on revocation',
      (tester) async {
    final remote = _FakeGateway();
    final active = AuthSessionController(gateway: remote)..start();
    await active.loginUser(username: 'owner', password: 'test');
    remote.nextCheck =
        const SessionCheck(SessionCheckStatus.rejected, 'Revoked');
    await tester.pump(const Duration(minutes: 5));
    expect(active.status, AuthSessionStatus.signedOut);
    expect(remote.signOutCount, 1);
    active.dispose();
    await remote.dispose();
  });

  test('inactive restored account is signed out', () async {
    gateway.nextCheck = const SessionCheck(
      SessionCheckStatus.rejected,
      'Account inactive.',
    );
    gateway.emit('owner-1');
    await Future<void>.delayed(Duration.zero);
    expect(session.status, AuthSessionStatus.signedOut);
    expect(gateway.signOutCount, 1);
  });

  test('temporary validation failure stays locked and can retry', () async {
    gateway.nextCheck = const SessionCheck(
      SessionCheckStatus.unavailable,
      'Connection unavailable.',
    );
    gateway.emit('owner-1');
    await Future<void>.delayed(Duration.zero);
    expect(session.status, AuthSessionStatus.unavailable);
    expect(gateway.signOutCount, 0);

    gateway.nextCheck = const SessionCheck(SessionCheckStatus.authorized, '');
    await session.retry();
    expect(session.status, AuthSessionStatus.authorized);
  });

  test('account creation cannot open the protected workspace', () async {
    gateway.pendingRegistration = Completer<AuthResult>();
    final registration = session.registerOwner(
      username: 'owner',
      password: 'password123',
      ownerName: 'Owner',
      mobile: '9999999999',
    );
    await Future<void>.delayed(Duration.zero);
    expect(session.status, isNot(AuthSessionStatus.authorized));

    gateway.pendingRegistration!.complete(
      const AuthResult(AuthResultCode.success, 'Created.'),
    );
    expect((await registration).accountCreated, isTrue);
    expect(session.status, AuthSessionStatus.signedOut);
  });

  test('validated sign-in opens workspace', () async {
    gateway.emit(null);
    final result = await session.loginUser(
      username: 'owner',
      password: 'password123',
    );
    expect(result.isSuccess, isTrue);
    expect(session.status, AuthSessionStatus.authorized);
  });
}
