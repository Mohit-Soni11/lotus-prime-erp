import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/database/local_database/shop_database_schema.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_auth.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/google_drive_backup_service.dart';
import 'package:lotus_erp/ui/auth/services/auth_service.dart';
import 'package:lotus_erp/ui/auth/services/company_google_enrollment.dart';
import 'package:lotus_erp/ui/auth/services/local_account_repository.dart';
import 'package:lotus_erp/ui/auth/services/local_session_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'backup_restore_test_support.dart';
import 'google_drive_backup_test_support.dart';

class _MemorySessionStore implements LocalSessionStore {
  @override
  Future<void> clear() async {}
  @override
  Future<String?> readUserId() async => null;
  @override
  Future<void> writeUserId(String userId) async {}
}

class _EnrollmentGoogleAuth extends GoogleDriveAuth {
  _EnrollmentGoogleAuth(this.identity)
      : super(
          http: FakeBackupHttp((a, b, c, d) async => backupJsonResponse({})),
          secrets: MemoryBackupSecrets(),
        );

  VerifiedGoogleIdentity identity;
  bool disconnected = false;
  bool gmailSendAllowed = true;
  bool signInCancelled = false;
  bool connectedState = false;
  int disconnectCount = 0;
  Completer<void>? pendingSignIn;
  Completer<void>? signInStarted;

  @override
  bool get configured => true;
  @override
  bool get connected => connectedState;
  @override
  bool get canSendRecoveryEmail => gmailSendAllowed;
  @override
  Future<void> signIn({bool requestGmailSend = false}) async {
    if (signInCancelled) throw StateError('Google sign-in was cancelled.');
    signInStarted?.complete();
    if (pendingSignIn != null) await pendingSignIn!.future;
    disconnected = false;
    connectedState = true;
  }

  @override
  void cancelSignIn() =>
      pendingSignIn?.completeError(StateError('Google sign-in was cancelled.'));

  @override
  Future<VerifiedGoogleIdentity> verifiedIdentity() async => identity;
  @override
  Future<void> disconnect() async {
    disconnected = true;
    connectedState = false;
    disconnectCount++;
  }

  @override
  Future<void> forgetLocalConnection() => disconnect();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('company is created only after its Google email is verified', () async {
    final db = await openDatabase(inMemoryDatabasePath,
        version: ShopDatabaseSchema.currentVersion,
        onCreate: ShopDatabaseSchema.create);
    addTearDown(db.close);
    final accounts =
        LocalAccountRepository(helper: ShopDatabaseHelper.forTesting(db));
    final auth =
        AuthService.forTesting(accounts, sessionStore: _MemorySessionStore());
    final directory = await Directory.systemTemp.createTemp('lotus-enroll-');
    addTearDown(() => directory.delete(recursive: true));
    final fixture = BackupFixture(directory);
    final http = FakeBackupHttp((a, b, c, d) async => backupJsonResponse({}));
    final google = _EnrollmentGoogleAuth(const VerifiedGoogleIdentity(
        email: 'other@example.com', subject: 'other-google'));
    final backup = BackupCoordinator(
      locations: fixture.locations,
      store: BackupStore(fixture.locations),
      preferences: fixture.preferences,
      drive: GoogleDriveBackupService(auth: google, http: http),
      restore: BackupRestoreService(fixture.locations, fixture.preferences,
          clearSession: () async {}),
      requireOwner: () async {},
    );
    addTearDown(backup.dispose);
    final enrollment = CompanyGoogleEnrollment(
      authService: auth,
      coordinator: () async => backup,
    );

    expect(
        (await enrollment.createVerifiedCompany(
          email: 'owner@example.com',
          password: 'SecurePass123',
          ownerName: 'Owner',
          mobile: '9876543210',
          companyName: 'Lotus Jewellers',
        ))
            .isSuccess,
        isFalse);
    expect(await auth.hasOwnerAccount(), isFalse);

    google.signInCancelled = true;
    await expectLater(
        enrollment.verifyEmail('owner@example.com'), throwsStateError);
    expect(google.disconnected, isTrue);
    expect(await auth.hasOwnerAccount(), isFalse);
    google.signInCancelled = false;

    google.pendingSignIn = Completer<void>();
    google.signInStarted = Completer<void>();
    final pendingVerification = enrollment.verifyEmail('owner@example.com');
    await google.signInStarted!.future;
    enrollment.cancelVerification();
    await expectLater(pendingVerification, throwsStateError);
    expect(google.disconnected, isTrue);
    expect(await auth.hasOwnerAccount(), isFalse);
    google.pendingSignIn = null;
    google.signInStarted = null;

    await expectLater(
        enrollment.verifyEmail('owner@example.com'), throwsStateError);
    expect(google.disconnected, isTrue);
    expect(await auth.hasOwnerAccount(), isFalse);

    google.identity = const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'owner-google');
    google.gmailSendAllowed = false;
    google.connectedState = true;
    final previousDisconnections = google.disconnectCount;
    await enrollment.verifyEmail('owner@example.com');
    expect(google.disconnectCount, previousDisconnections + 1);
    expect(await auth.hasOwnerAccount(), isFalse);
    await enrollment.abandonVerification();
    expect(google.disconnected, isTrue);
    expect(await auth.hasOwnerAccount(), isFalse);

    await enrollment.verifyEmail('owner@example.com');
    google.identity = const VerifiedGoogleIdentity(
        email: 'other@example.com', subject: 'other-google');
    await expectLater(
        enrollment.createVerifiedCompany(
          email: 'owner@example.com',
          password: 'SecurePass123',
          ownerName: 'Owner',
          mobile: '9876543210',
          companyName: 'Lotus Jewellers',
        ),
        throwsStateError);
    expect(await auth.hasOwnerAccount(), isFalse);

    google.identity = const VerifiedGoogleIdentity(
        email: 'owner@example.com', subject: 'owner-google');
    await enrollment.verifyEmail('owner@example.com');
    final created = await enrollment.createVerifiedCompany(
      email: 'owner@example.com',
      password: 'SecurePass123',
      ownerName: 'Owner',
      mobile: '9876543210',
      companyName: 'Lotus Jewellers',
    );
    expect(created.isSuccess, isTrue);
    expect(created.recoveryCode, isNull);
    expect(backup.recoveryLinked, isTrue);
    expect(google.disconnected, isFalse);
    expect((await accounts.read())?['recovery_email'], 'owner@example.com');
    expect((await accounts.read())?['recovery_google_subject'], 'owner-google');
    expect(google.gmailSendAllowed, isFalse);
    expect(backup.settings!.googleDriveEnabled, isTrue);
    expect((await backup.store.settings()).googleDriveEnabled, isTrue);
  });
}
