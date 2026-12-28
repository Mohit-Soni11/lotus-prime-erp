import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_isolate_jobs.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lotus_erp/features/business_day/data/business_day_repository.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_day_closure_repository.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_session_closure_repository.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_movement.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/girvi/girvi_repository.dart';
import 'package:lotus_erp/models/girvi/girvi_enums.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_coordinator.dart';
import 'package:lotus_erp/features/settings/backup_restore/application/backup_reminder.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_locations.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_store.dart';
import 'package:lotus_erp/features/settings/backup_restore/domain/backup_record.dart';
import 'backup_restore_test_support.dart';

class MonitorSource implements BackupCoordinator {
  MonitorSource(this.f);
  final BackupFixture f;
  @override
  bool get busy => false;
  @override
  bool get initialized => true;
  @override
  bool get restorePending => false;
  @override
  List<BackupRecord> get records => [];
  @override
  BackupSettings get settings =>
      BackupSettings(localFolder: f.locations.local.path);
  @override
  BackupLocations get locations => f.locations;
  @override
  BusinessPreferences get preferences => f.preferences;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('verified backup stays current through first day open and reopens',
      () async {
    final f = BackupFixture(
        await Directory.systemTemp.createTemp('lotus-logout-audit-'));
    addTearDown(() => f.directory.delete(recursive: true));
    final business = File(f.locations.resources.first.path);
    await business.parent.create(recursive: true);
    final shop = sql.sqlite3.open(f.locations.resources[1].path);
    shop.execute('PRAGMA user_version=2');
    shop.execute('CREATE TABLE local_owner_account (id INTEGER PRIMARY KEY)');
    shop.execute('INSERT INTO local_owner_account VALUES(1)');
    shop.dispose();
    final db = AppDatabase.forTesting(NativeDatabase(business));
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    await FinanceDayClosureRepository(db).migrateLegacyLocks();
    final loc = BackupLocations(root: f.locations.root, resources: [
      BackupResource('business', business.path,
          schemaVersion: db.schemaVersion),
      ...f.locations.resources.skip(1)
    ]);
    Future<Set<String>> tables() async => (await db
            .customSelect("SELECT name FROM sqlite_master WHERE type='table'")
            .get())
        .map((r) => r.read<String>('name'))
        .toSet();
    final before = await tables();
    final key = BackupCipher.generate();
    final archive = BackupArchiveService(loc, key: key);
    Future<BackupRecord> save() => archive.create(loc.local.path, {});
    Future<bool?> matches(BackupRecord r) =>
        CheckLogoutBackupJob(loc, r, {}, key: key, trustDrive: false).matches();
    final movement = BackupMovement(loc, key);
    Future<BackupRecord> asV2(BackupRecord r) async => BackupRecord.fromJson({
          ...r.toJson(),
          'movementId': await movement.current({}, previous: true)
        });
    final first = await save();
    final firstV2 = await asV2(first);
    expect(await matches(first), isTrue);
    final days = BusinessDayRepository(db);
    final now = DateTime.now();
    await days.activeDay(now);
    final after = await tables();
    final changedTables = after.difference(before);
    for (final t in changedTables) {
      final count =
          (await db.customSelect('SELECT count(*) AS n FROM "$t"').getSingle())
              .read<int>('n');
      stdout.writeln('Created $t rows=$count');
    }
    final initial = await matches(first);
    expect(await matches(firstV2), isTrue);
    final second = await save();
    final secondV2 = await asV2(second);
    expect(await matches(secondV2), isTrue);
    expect(await matches(second), isTrue);
    await days.activeDay(now.add(const Duration(minutes: 1)));
    final repeat = await matches(second);
    stdout.writeln(
        'unchanged after first open=$initial, unchanged after repeat open with fresh backup=$repeat');
    expect(repeat, isTrue);
    expect(initial, isTrue);
    expect(
        await FinanceSessionClosureRepository(db).closeSession(now,
            closingCash: 0,
            physicalBank: 0,
            closedBy: 'test-owner',
            denominationCount: const {'coins': 0}),
        isTrue);
    for (final backup in [firstV2, secondV2, second]) {
      expect(await matches(backup), isFalse);
    }
  });
  test('empty real business day open and close, first reminder', () async {
    final f = BackupFixture(
        await Directory.systemTemp.createTemp('lotus-day-audit-'));
    addTearDown(() => f.directory.delete(recursive: true));
    final business = File(f.locations.resources.first.path);
    await business.parent.create(recursive: true);
    final shop = sql.sqlite3.open(f.locations.resources[1].path);
    shop.execute('CREATE TABLE local_owner_account (id INTEGER PRIMARY KEY)');
    shop.dispose();
    final db = AppDatabase.forTesting(NativeDatabase(business));
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    await FinanceDayClosureRepository(db).migrateLegacyLocks();
    await db.customSelect('SELECT 1').get();
    final days = BusinessDayRepository(db);
    final now = DateTime.now();
    final movement = BackupMovement(f.locations, 'local');
    final before = await movement.current({});
    await days.activeDay(now.subtract(const Duration(days: 1)));
    final opened = await movement.current({});
    await days.activeDay(now);
    final reopened = await movement.current({});
    stdout.writeln(
        'first opening changed=${before != opened}, reopening changed=${opened != reopened}');
    final m = BackupReminderMonitor();
    addTearDown(m.dispose);
    final source = MonitorSource(f);
    await m.check(source, now,
        companyCreated: now.subtract(const Duration(days: 2)));
    stdout.writeln('empty company alert=${m.value?.urgency}');
    final saved = await FinanceSessionClosureRepository(db).closeSession(now,
        closingCash: 0,
        physicalBank: 0,
        closedBy: 'test-owner',
        denominationCount: const {'coins': 0});
    final closing = await movement.current({});
    await m.check(source, now,
        companyCreated: now.subtract(const Duration(days: 2)), refresh: true);
    stdout.writeln(
        'real closing saved=$saved changed=${reopened != closing} reminder=${m.value?.urgency}');
    expect(saved, isTrue);
    expect(opened, reopened);
    expect(reopened, isNot(closing));
    expect(m.value, isNotNull);
  });
  test(
      'stale ready status cannot release a pledge with a paisa due on each component',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = GirviRepository(db);
    final now = DateTime.now();
    final id = await _insertLoan(db,
        loanAmount: 1000, startDate: now.subtract(const Duration(days: 1)));
    final due =
        (await repo.getLoansWithCustomer(loanId: id)).single.netInterestDue;
    await repo.recordReleaseSettlement(
        loanId: id,
        principalDue: 1000,
        interestDue: due,
        principalReceived: 999.99,
        interestReceived: due - 0.01,
        paymentMode: GirviPaymentMode.cash,
        paymentDate: now,
        expectedDeliveryDate: now,
        receiptNo: 'REPAIR-1');
    await repo.updateLoan(
        id,
        GirviLoansCompanion(
            status: drift.Value(GirviStatus.readyForDelivery.dbValue),
            releaseDate: drift.Value(now)));
    await expectLater(repo.markGirviDelivered(loanId: id, deliveredAt: now),
        throwsStateError);
    expect(await repo.syncSettlementStatus(), 1);
    expect((await repo.getLoanById(id))!.status,
        GirviStatus.partialRelease.dbValue);
    expect(await repo.syncSettlementStatus(), 0);
    final result = await repo.recordReleaseSettlement(
        loanId: id,
        principalDue: 0.01,
        interestDue: 0.01,
        principalReceived: 0.01,
        interestReceived: 0.01,
        paymentMode: GirviPaymentMode.cash,
        paymentDate: now,
        expectedDeliveryDate: now,
        receiptNo: 'REPAIR-2');
    expect(result.fullySettled, isTrue);
    expect(await repo.syncSettlementStatus(), 0);
    expect(await repo.markGirviDelivered(loanId: id, deliveredAt: now), isTrue);
    expect(await repo.syncSettlementStatus(), 0);
    expect((await repo.getLoanById(id))!.status, GirviStatus.released.dbValue);
  });
  for (final interest in [false, true]) {
    for (final pending in [0, 1, 2, 100]) {
      test(
          'Girvi interest=$interest pending $pending paise survives status sync',
          () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final repository = GirviRepository(db);
        final now = DateTime.now();
        final loanId = await _insertLoan(db,
            loanAmount: 1000, startDate: now.subtract(const Duration(days: 1)));
        final due = (await repository.getLoansWithCustomer(loanId: loanId))
            .single
            .netInterestDue;
        final result = await repository.recordReleaseSettlement(
            loanId: loanId,
            principalDue: 1000,
            interestDue: due,
            principalReceived: 1000 - (interest ? 0 : pending / 100),
            interestReceived: due - (interest ? pending / 100 : 0),
            paymentMode: GirviPaymentMode.cash,
            paymentDate: now,
            expectedDeliveryDate: now,
            receiptNo: 'SYNTHETIC-001');
        final before = (await repository.getLoanById(loanId))!.status;
        await repository.syncSettlementStatus();
        final after = (await repository.getLoanById(loanId))!.status;
        bool delivered = false;
        try {
          delivered = await repository.markGirviDelivered(
              loanId: loanId, deliveredAt: now);
        } on StateError {
          delivered = false;
        }
        stdout.writeln(
            'pending=$pending paise, principalRemaining=${result.principalRemaining} interestRemaining=${result.interestRemaining} status: $before -> $after delivered=$delivered');
        expect(result.fullySettled, pending == 0);
        expect(delivered, pending == 0);
        expect(after, before);
      });
    }
  }
  for (final table in [
    'bills',
    'finance_session_closures',
    'finance_day_closures',
    'purchase_vouchers',
    'business_day_sessions'
  ]) {
    test('first backup reminder $table', () async {
      final f = BackupFixture(
          await Directory.systemTemp.createTemp('lotus-audit-fixture-'));
      addTearDown(() => f.directory.delete(recursive: true));
      await f.seed();
      final db = sql.sqlite3.open(f.locations.resources.first.path);
      try {
        if (table != 'bills') {
          db.execute('DELETE FROM bills');
          db.execute('CREATE TABLE $table (id INTEGER PRIMARY KEY)');
          db.execute('INSERT INTO $table VALUES(1)');
        }
      } finally {
        db.dispose();
      }
      final m = BackupReminderMonitor();
      addTearDown(m.dispose);
      final now = DateTime.now();
      final created = now.subtract(const Duration(hours: 72));
      for (final hours in [23, 24, 48, 72]) {
        await m.check(MonitorSource(f), created.add(Duration(hours: hours)),
            companyCreated: created);
        expect(
            m.value?.urgency,
            table == 'business_day_sessions'
                ? null
                : BackupReminderMonitor.urgency(
                    created, created.add(Duration(hours: hours))));
      }
    });
  }
}

Future<int> _insertLoan(
  AppDatabase db, {
  double loanAmount = 50000,
  double interestRate = 5,
  DateTime? startDate,
}) async {
  final customerId = await db.into(db.customers).insert(
        CustomersCompanion.insert(
          name: 'Interest Entry Customer',
          mobile: '9999999999',
        ),
      );

  return db.into(db.girviLoans).insert(
        GirviLoansCompanion.insert(
          ticketNo: 'GRV-INT-0001',
          customerId: customerId,
          itemDescription: 'Gold chain',
          grossWeight: const drift.Value(12),
          netWeight: const drift.Value(12),
          loanAmount: drift.Value(loanAmount),
          interestRate: drift.Value(interestRate),
          startDate: drift.Value(startDate ?? DateTime(2026, 1, 1)),
        ),
      );
}
