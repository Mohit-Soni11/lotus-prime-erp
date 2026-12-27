import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lotus_erp/features/company_sync/application/company_sync.dart';
import 'package:lotus_erp/features/company_sync/application/sync_runtime.dart';
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:lotus_erp/features/company_sync/data/sync_drive.dart';
import 'package:lotus_erp/features/company_sync/data/company_snapshot.dart';
import 'backup_restore_test_support.dart';
import 'support/test_memory_cloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/database/local_database/shop_database_schema.dart';
import 'package:lotus_erp/ui/auth/services/auth_service.dart';
import 'package:lotus_erp/ui/auth/services/auth_result.dart';
import 'package:lotus_erp/ui/auth/services/local_account_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'cloud_auth_fixture.dart';
import 'package:lotus_erp/features/authentication/data/offline_access.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  late Database db;
  late TestFirebase cloud;
  late TestSessions sessions;
  late LocalAccountRepository accounts;
  late AuthService auth;
  const email = 'owner@example.com';
  const initial = 'InitialPass123';
  const changed = 'ChangedPass234';
  AuthService open() =>
      AuthService.withGateway(accounts, sessionStore: sessions, cloud: cloud);
  Future<AuthResult> create() => auth.registerVerifiedCompany(
      email: email,
      password: initial,
      ownerName: 'Owner',
      mobile: '9876543210',
      companyName: 'Shop',
      googleSubject: 'google-subject');
  Future<bool> login(String password) async =>
      (await auth.loginUser(username: email, password: password)).isSuccess;

  setUp(() async {
    db = await openDatabase(inMemoryDatabasePath,
        version: ShopDatabaseSchema.currentVersion,
        onCreate: ShopDatabaseSchema.create);
    accounts =
        LocalAccountRepository(helper: ShopDatabaseHelper.forTesting(db));
    cloud = TestFirebase();
    sessions = TestSessions();
    auth = open();
  });
  tearDown(() => db.close());

  test(
      'installed sign-in reaches recovery after reinstall, never a blank session',
      () async {
    FlutterSecureStorage.setMockInitialValues({});
    const store = WindowsBindingStore();
    await store
        .save(SyncBinding.first('former').change(BillingAccess.active, 7));
    final root = await Directory.systemTemp.createTemp('lotus-login-');
    addTearDown(() => root.delete(recursive: true));
    final empty = BackupFixture(root);
    await empty.seed();
    for (final r in empty.locations.resources) {
      if (r.id == 'shop') {
        final shop = await openDatabase(r.path);
        await shop.delete('local_owner_account');
        await shop.close();
      } else if (r.isDatabase) {
        await File(r.path).delete();
      } else if (await Directory(r.path).exists()) {
        await Directory(r.path).delete(recursive: true);
      }
    }
    cloud.credential = initial;
    final runtime = SyncRuntime.isolated(
        CompanySync(
            CompanySnapshot(empty.locations, empty.preferences,
                () => throw StateError('Must not create a key on sign-in')),
            store),
        connect: (s) => TestMemoryCloud(s.uid),
        drive: () => GoogleSyncDrive(cloud.uid, email,
            () => throw StateError('Recovery UI should request Drive later')));
    addTearDown(runtime.dispose);
    auth = AuthService.withGateway(accounts,
        sessionStore: sessions, cloud: cloud, sync: runtime);
    expect(await login('wrong'), isFalse);
    final result = await auth.loginUser(username: email, password: initial);
    expect(result.code, AuthResultCode.recoveryRequired,
        reason: result.message);
    expect(result.verifiedOwnerId, cloud.uid);
    expect(auth.currentUserId, isNull);
    expect(sessions.token, isNull);
    expect((await store.read())!.uid, 'former');
    expect(await accounts.read(), isNull);
  });

  test(
      'mobile enrollment requires the registered number and current owner password',
      () async {
    await create();
    expect(await login(initial), isTrue);
    await expectLater(
        auth.backupAuthorization(password: 'bad', mobile: '9876543210'),
        throwsException);
    await expectLater(
        auth.backupAuthorization(password: initial, mobile: '1111111111'),
        throwsException);
    final session =
        await auth.backupAuthorization(password: initial, mobile: '9876543210');
    expect(session.uid, cloud.uid);
    expect(session.refreshToken, isEmpty);
    await auth.signOut();
    await expectLater(auth.backupAuthorization(), throwsException);
  });

  test(
      'registration requires cloud access and unique email, no local credentials',
      () async {
    cloud.online = false;
    expect((await create()).isSuccess, isFalse);
    expect(await accounts.read(), isNull);
    cloud.online = true;
    expect((await create()).isSuccess, isTrue);
    expect(auth.currentUserId, isNull);
    final owner = (await accounts.read())!;
    expect(owner['firebase_uid'], cloud.uid);
    expect(
        owner.keys.where((k) =>
            k.contains('hash') || k.contains('salt') || k.contains('token')),
        isEmpty);
    expect(owner.values, isNot(contains(initial)));
    await db.delete('local_owner_account');
    expect((await create()).isSuccess, isFalse);
    expect(await accounts.read(), isNull);
  });

  test(
      'browser password changes take effect without a local reset request or timestamp',
      () async {
    await create();
    final before = await accounts.read();
    expect(await login(initial), isTrue);
    await auth.signOut();
    cloud.credential = changed;
    expect(await login(initial), isFalse);
    expect(await login(changed), isTrue);
    expect(cloud.checks, 3);
    expect(await accounts.read(), before);
    expect((await auth.getUserDetails())?['uid'], before?['uid']);
    expect(sessions.token, cloud.refreshToken);
  });

  test('offline login, UID substitution and other company email fail closed',
      () async {
    await create();
    cloud.online = false;
    expect(await login(initial), isFalse);
    cloud.online = true;
    cloud.uid = 'recreated-account';
    expect(await login(initial), isFalse);
    expect(
        (await auth.loginUser(username: 'other@example.com', password: initial))
            .isSuccess,
        isFalse);
    expect(auth.currentUserId, isNull);
    expect(sessions.token, isNull);
  });

  test(
      'reset email is generic, rate limited, and cannot change the local profile',
      () async {
    await create();
    final before = await accounts.read();
    expect((await auth.sendPasswordResetEmail('other@example.com')).isSuccess,
        isTrue);
    expect(cloud.delivered, 'other@example.com');
    auth = open();
    expect((await auth.sendPasswordResetEmail(' Owner@Example.com ')).isSuccess,
        isTrue);
    expect(cloud.delivered, email);
    expect((await auth.sendPasswordResetEmail(email)).isSuccess, isFalse);
    expect(await accounts.read(), before);
  });

  test(
      'an empty PC can reset and verify an existing owner without opening data',
      () async {
    cloud.credential = initial;
    expect((await auth.sendPasswordResetEmail(' Owner@Example.com ')).isSuccess,
        isTrue);
    expect(cloud.delivered, email);
    expect(await login('incorrect'), isFalse);
    final result = await auth.loginUser(username: email, password: initial);
    expect(result.code, AuthResultCode.recoveryRequired);
    expect(result.verifiedOwnerId, cloud.uid);
    await expectLater(
        auth.backupAuthorization(freshOwner: 'other'), throwsException);
    expect(
        (await auth.backupAuthorization(freshOwner: cloud.uid)).uid, cloud.uid);
    auth.endBackupLogin();
    await expectLater(
        auth.backupAuthorization(freshOwner: cloud.uid), throwsException);
    expect(auth.currentUserId, isNull);
    expect(sessions.token, isNull);
    expect(await accounts.read(), isNull);
  });

  test(
      'one verified login enables normal offline password login across restarts, logout and long outages',
      () async {
    String? saved;
    var now = DateTime.utc(2026, 12, 21);
    final device = OfflineAccess(
        read: () async => saved,
        write: (v) async {
          saved = v;
        });
    AuthService restart() => AuthService.withGateway(accounts,
        sessionStore: sessions,
        cloud: cloud,
        clock: () => now,
        offlineAccess: device);
    auth = restart();
    await create();
    cloud.online = false;
    expect(await login(initial), isFalse);
    cloud.online = true;
    expect(await login(initial), isTrue);
    expect(saved, isNot(contains(initial)));
    expect(saved, isNot(contains(cloud.refreshToken)));
    cloud.online = false;
    now = now.add(const Duration(days: 7));
    expect((await auth.validateCurrentSession()).isAuthorized, isTrue);
    await auth.signOut();
    auth = restart();
    expect(await login('wrong'), isFalse);
    expect(
        (await auth.loginUser(username: 'other@example.com', password: initial))
            .isSuccess,
        isFalse);
    expect(await login(initial), isTrue);
    expect(auth.offline, isTrue);
    expect(sessions.token, isNull);
    expect((await auth.validateCurrentSession()).isAuthorized, isTrue);
    cloud.online = true;
    expect((await auth.validateCurrentSession()).isAuthorized, isTrue);
    expect(auth.offline, isFalse);
    await auth.signOut();
    await db.update('local_owner_account', {'firebase_uid': 'other'});
    cloud.online = false;
    expect(await login(initial), isFalse);
    await db.update('local_owner_account', {'firebase_uid': cloud.uid});
    cloud.online = true;
    cloud.credential = changed;
    expect(await login(initial), isFalse);
    cloud.online = false;
    expect(await login(initial), isFalse);
    expect(auth.currentUserId, isNull);
  });

  test('credential change requires fresh cloud sign-in and ends the session',
      () async {
    await create();
    await login(initial);
    expect(
        (await auth.changePassword(
                currentPassword: 'bad', newPassword: changed))
            .isSuccess,
        isFalse);
    expect(
        (await auth.changePassword(
                currentPassword: initial, newPassword: changed))
            .isSuccess,
        isTrue);
    expect(auth.currentUserId, isNull);
    expect(sessions.token, isNull);
    expect(await login(initial), isFalse);
    expect(await login(changed), isTrue);
  });

  test('session restoration needs a live refresh and matching Firebase owner',
      () async {
    await create();
    await login(initial);
    final uid = auth.currentUserId;
    cloud.online = false;
    expect(await open().authUserIds().first, isNull);
    expect((await auth.validateCurrentSession()).status,
        SessionCheckStatus.unavailable);
    cloud.online = true;
    expect(await open().authUserIds().first, uid);
    cloud.refreshToken = 'revoked';
    expect((await auth.validateCurrentSession()).status,
        SessionCheckStatus.rejected);
    expect(await open().authUserIds().first, isNull);
    expect(sessions.token, isNull);
    sessions.token = cloud.refreshToken;
    cloud.uid = 'other';
    expect(await open().authUserIds().first, isNull);
    expect(sessions.token, isNull);
  });

  test('Drive unlink leaves Firebase password recovery and identity intact',
      () async {
    await create();
    await login(initial);
    await auth.unlinkGoogleRecovery();
    expect(await auth.isRecoveryLinkedToGoogle(), isFalse);
    expect((await accounts.read())?['email'], email);
    expect(
        (await auth.linkRecoveryToGoogleAccount(
                currentPassword: initial,
                email: 'different@example.com',
                googleSubject: 'x'))
            .isSuccess,
        isFalse);
    expect(
        (await auth.linkRecoveryToGoogleAccount(
                currentPassword: initial,
                email: email,
                googleSubject: 'google-subject'))
            .isSuccess,
        isTrue);
    expect(
        await auth.isRecoveryLinkedToGoogle(subject: 'google-subject'), isTrue);
  });

  test('an unlinked legacy owner is protected against automatic takeover',
      () async {
    await db.execute('DROP TABLE local_owner_account');
    await db.execute(
        'CREATE TABLE local_owner_account (id INTEGER PRIMARY KEY, uid TEXT, recovery_email TEXT, password_hash BLOB)');
    await db.insert('local_owner_account', {
      'id': 1,
      'uid': 'existing',
      'recovery_email': email,
      'password_hash': 'fixture'
    });
    await expectLater(
        ShopDatabaseSchema.upgrade(db, 17, 18), throwsFormatException);
    expect((await accounts.read())?['uid'], 'existing');
    expect((await accounts.read())?['password_hash'], 'fixture');
  });

  test(
      'schema 17 migration preserves local IDs and shop identity, discards old credentials',
      () async {
    await db.execute('DROP TABLE local_owner_account');
    await db.execute("""CREATE TABLE local_owner_account(
        id INTEGER PRIMARY KEY, uid TEXT, username TEXT, name TEXT, mobile TEXT,
        recovery_email TEXT, recovery_email_uid TEXT, recovery_google_subject TEXT,
        registration_company_name TEXT, created_at TEXT, updated_at TEXT,
        last_password_changed_at TEXT, password_hash BLOB, password_salt BLOB,
        recovery_hash BLOB, recovery_salt BLOB, email_reset_requested_at INTEGER)""");
    await db.insert('local_owner_account', {
      'id': 1,
      'uid': 'existing',
      'username': email,
      'name': 'Owner',
      'mobile': '9876543210',
      'created_at': 'then',
      'updated_at': 'now',
      'registration_company_name': 'Jewels',
      'recovery_email': email,
      'recovery_google_subject': 'subject',
      'password_hash': 'never-read',
      'email_reset_requested_at': 123
    });
    await ShopDatabaseSchema.upgrade(db, 17, 18);
    final owner = (await accounts.read())!;
    expect(owner['uid'], 'existing');
    expect(owner['registration_company_name'], 'Jewels');
    expect(owner.keys, isNot(contains('email_reset_requested_at')));
    expect(owner.keys.where((k) => k.contains('hash') || k.contains('salt')),
        isEmpty);
    cloud.credential = changed;
    expect(await login(initial), isFalse);
    expect((await accounts.read())?['firebase_uid'], isNull);
    expect(await login(changed), isTrue);
    expect((await accounts.read())?['firebase_uid'], cloud.uid);
    expect(auth.currentUserId, 'existing');
  });
}
