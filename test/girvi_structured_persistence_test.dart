import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/girvi/new_girvi_controller.dart';
import 'package:lotus_erp/models/girvi/girvi_enums.dart';
import 'package:lotus_erp/models/girvi/girvi_persistence_models.dart';
import 'package:lotus_erp/repositories/girvi/girvi_details_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('structured Girvi persistence', () {
    late AppDatabase db;
    late GirviDetailsRepository repository;
    late int bankAccountId;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repository = GirviDetailsRepository(db);
      bankAccountId =
          await db.into(db.bankAccounts).insert(BankAccountsCompanion.insert(
                accountName: 'Girvi test bank',
                bankName: 'Test Bank',
                accountNumber: 'GIRVI-TEST-001',
              ));
    });

    tearDown(() async {
      await db.close();
    });

    test('structured items retain weight without changing the loan amount',
        () async {
      final controller = NewGirviController(db);
      addTearDown(controller.dispose);
      controller.onLoanAmountChanged('25000');
      controller.syncStructuredItems(
        itemCount: 1,
        grossWeight: 12,
        stoneWeight: 2,
        metalType: MetalType.gold,
        metalPurity: MetalPurity.k22,
      );
      expect(controller.netWeight, 10);
      expect(controller.loanAmount, 25000);
    });

    test('saves every item, photo and mixed disbursement atomically', () async {
      final customerId = await _insertCustomer(db);

      final loanId = await repository.createLoanWithDetails(
        loan: _loanInsert(
          ticketNo: 'GRV-0001',
          customerId: customerId,
          itemDescription: 'Ring and payal',
          loanAmount: 30000,
        ),
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        expectedLoanAmount: 30000,
      );

      final details = await repository.getLoanDetails(loanId);

      expect(details, isNotNull);
      expect(details!.items, hasLength(2));
      expect(details.items[0].item.itemName, 'Gold ring');
      expect(details.items[0].item.huidNumber, 'HUID-GOLD-1');
      expect(details.items[0].photos.map((photo) => photo.filePath),
          ['/photos/ring-front.jpg', '/photos/ring-back.jpg']);
      expect(details.items[1].item.itemName, 'Silver payal');
      expect(details.items[1].photos.single.filePath, '/photos/payal.jpg');
      expect(details.disbursements, hasLength(2));
      expect(details.disbursements[0].mode, 'Cash');
      expect(details.disbursements[0].amount, 10000);
      expect(details.disbursements[1].mode, 'UPI');
      expect(details.disbursements[1].amount, 20000);
      final cash = await db.select(db.cashTransactions).get();
      final bank = await db.select(db.bankTransactions).get();
      expect(cash.single.type, 'EXPENSE');
      expect(cash.single.category, 'GIRVI_GIVEN');
      expect(cash.single.amount, 10000);
      expect(bank.single.type, 'DEBIT');
      expect(bank.single.amount, 20000);
    });

    test('non-cash disbursement rolls back when no bank account exists',
        () async {
      await db.delete(db.bankAccounts).go();
      final customerId = await _insertCustomer(db);
      await expectLater(
        repository.createLoanWithDetails(
          loan: _loanInsert(
            ticketNo: 'GRV-NO-BANK',
            customerId: customerId,
            itemDescription: 'Ring and payal',
            loanAmount: 30000,
          ),
          items: _twoItems(),
          disbursements: _mixedDisbursements(bankAccountId),
          expectedLoanAmount: 30000,
        ),
        throwsStateError,
      );
      expect(await db.select(db.girviLoans).get(), isEmpty);
      expect(await db.select(db.cashTransactions).get(), isEmpty);
      expect(await db.select(db.bankTransactions).get(), isEmpty);
    });

    test('keeps pledged custody items separate from saleable stock inventory',
        () async {
      final customerId = await _insertCustomer(db);

      final loanId = await repository.createLoanWithDetails(
        loan: _loanInsert(
          ticketNo: 'GRV-CUSTODY-001',
          customerId: customerId,
          itemDescription: 'Custody gold ring',
          loanAmount: 30000,
        ),
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        expectedLoanAmount: 30000,
      );

      final details = await repository.getLoanDetails(loanId);
      final stockItems = await db.select(db.stockItems).get();
      final stockMovements = await db.select(db.stockMovements).get();

      expect(details, isNotNull);
      expect(details!.items, hasLength(2));
      expect(stockItems, isEmpty);
      expect(stockMovements, isEmpty);
    });

    test('funded ticket cannot replace item, photo or disbursement details',
        () async {
      final customerId = await _insertCustomer(db);
      final loanId = await repository.createLoanWithDetails(
        loan: _loanInsert(
          ticketNo: 'GRV-0002',
          customerId: customerId,
          itemDescription: 'Original items',
          loanAmount: 30000,
        ),
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        expectedLoanAmount: 30000,
      );

      await expectLater(
          repository.updateLoanWithDetails(
            loanId: loanId,
            loan: const GirviLoansCompanion(
              itemDescription: drift.Value('Updated chain'),
              itemCount: drift.Value(1),
              metalType: drift.Value('Gold'),
              metalPurity: drift.Value('22K'),
              grossWeight: drift.Value(12),
              stoneWeight: drift.Value(1),
              netWeight: drift.Value(11),
              loanAmount: drift.Value(25000),
              disbursementMode: drift.Value('Cheque Rs 25000.00'),
            ),
            items: const [
              GirviLoanItemInput(
                serialNo: 1,
                itemName: 'Gold chain',
                metalType: 'Gold',
                purity: '22K',
                purityFactor: 0.916,
                pieces: 1,
                grossWeight: 12,
                lessWeight: 1,
                netWeight: 11,
                photoPaths: ['/photos/chain.jpg'],
              ),
            ],
            disbursements: const [
              GirviDisbursementInput(
                sequenceNo: 1,
                mode: 'Cheque',
                displayLabel: 'Cheque',
                amount: 25000,
                referenceNo: 'CHQ-55',
              ),
            ],
            expectedLoanAmount: 25000,
          ),
          throwsStateError);

      final details = await repository.getLoanDetails(loanId);
      final allPhotos = await db.select(db.girviItemPhotos).get();

      expect(details!.loan.itemDescription, 'Original items');
      expect(details.items, hasLength(2));
      expect(allPhotos, hasLength(3));
      expect(details.disbursements, hasLength(2));
    });

    test('invalid update leaves the existing structured record untouched',
        () async {
      final customerId = await _insertCustomer(db);
      final loanId = await repository.createLoanWithDetails(
        loan: _loanInsert(
          ticketNo: 'GRV-0003',
          customerId: customerId,
          itemDescription: 'Original items',
          loanAmount: 30000,
        ),
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        expectedLoanAmount: 30000,
      );

      await expectLater(
        repository.updateLoanWithDetails(
          loanId: loanId,
          loan: const GirviLoansCompanion(
            itemDescription: drift.Value('Should not persist'),
          ),
          items: [_twoItems().first, _twoItems().first],
          disbursements: _mixedDisbursements(bankAccountId),
          expectedLoanAmount: 30000,
        ),
        throwsArgumentError,
      );

      final details = await repository.getLoanDetails(loanId);
      expect(details!.loan.itemDescription, 'Original items');
      expect(details.items, hasLength(2));
      expect(details.disbursements, hasLength(2));
    });

    test('New Girvi controller writes mixed item details to child tables',
        () async {
      final customerId = await _insertCustomer(db);
      final customer = await (db.select(db.customers)
            ..where((row) => row.id.equals(customerId)))
          .getSingle();
      final controller = NewGirviController(db);
      addTearDown(controller.dispose);
      await controller.initialize();
      controller.selectCustomer(customer);
      controller.onGrossWeightChanged('15');
      controller.onStoneWeightChanged('0');
      controller.onLoanAmountChanged('30000');
      controller.onInterestRateChanged('5');
      controller.onDurationChanged('8');

      final saved = await controller.saveLoan(
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        invoiceGenerated: true,
        idProofNumber: 'KYC-123',
        idProofImagePath: '/kyc/card.jpg',
        notes: 'Keep in locker 2',
      );
      final details =
          await repository.getLoanDetailsByTicket(controller.ticketNo);

      expect(saved, isTrue);
      expect(details, isNotNull);
      final savedDetails = details!;
      expect(controller.lastSavedLoanId, savedDetails.loan.id);
      expect(savedDetails.loan.itemDescription,
          contains('Serial Number 1 - Gold ring'));
      expect(savedDetails.loan.itemDescription, isNot(contains('#1')));
      expect(savedDetails.loan.metalType, 'Mixed');
      expect(savedDetails.loan.metalPurity, 'Mixed');
      expect(savedDetails.loan.itemCount, 3);
      expect(savedDetails.loan.itemPhotoPath, '/photos/ring-front.jpg');
      expect(savedDetails.items, hasLength(2));
      expect(savedDetails.disbursements, hasLength(2));
    });

    test('New Girvi controller rejects editing an issued ticket', () async {
      final customerId = await _insertCustomer(db);
      final loanId = await repository.createLoanWithDetails(
        loan: _loanInsert(
          ticketNo: 'GRV-EDIT-1',
          customerId: customerId,
          itemDescription: 'Original items',
          loanAmount: 30000,
        ).copyWith(
          invoiceGenerated: const drift.Value(true),
          interestRate: const drift.Value(1.5),
          durationMonths: const drift.Value(6),
          idProofType: const drift.Value('Aadhaar Card'),
          idProofNumber: const drift.Value('AAD-001'),
          notes: const drift.Value('Original note'),
        ),
        items: _twoItems(),
        disbursements: _mixedDisbursements(bankAccountId),
        expectedLoanAmount: 30000,
      );
      final controller = NewGirviController(db);
      addTearDown(controller.dispose);

      final loaded = await controller.initializeForEdit(loanId);

      final loans = await db.select(db.girviLoans).get();
      final details = await repository.getLoanDetails(loanId);

      expect(loaded, isFalse);
      expect(controller.isEditMode, isTrue);
      expect(controller.errorMessage, contains('cannot be edited'));
      expect(controller.lastSavedLoanId, loanId);
      expect(loans, hasLength(1));
      final updatedDetails = details!;
      expect(updatedDetails.loan.ticketNo, 'GRV-EDIT-1');
      expect(updatedDetails.loan.itemDescription, 'Original items');
      expect(updatedDetails.loan.loanAmount, 30000);
      expect(updatedDetails.loan.invoiceGenerated, isTrue);
      expect(updatedDetails.loan.idProofNumber, 'AAD-001');
      expect(updatedDetails.loan.notes, 'Original note');
      expect(updatedDetails.items, hasLength(2));
      expect(updatedDetails.disbursements, hasLength(2));
    });
  });

  test('v20 migration backfills legacy Girvi details without losing data',
      () async {
    sqfliteFfiInit();
    final tempDir = await Directory.systemTemp.createTemp('girvi_v20_');
    final dbFile = File('${tempDir.path}/legacy.sqlite');
    final legacyDb = await databaseFactoryFfi.openDatabase(dbFile.path);
    await legacyDb.execute('''
      CREATE TABLE girvi_loans (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        ticket_no TEXT NOT NULL UNIQUE,
        customer_id INTEGER NOT NULL,
        item_description TEXT NOT NULL,
        item_count INTEGER NOT NULL DEFAULT 1,
        huid_number TEXT,
        item_photo_path TEXT,
        metal_type TEXT NOT NULL DEFAULT 'Gold',
        metal_purity TEXT NOT NULL DEFAULT '22K',
        gross_weight REAL NOT NULL DEFAULT 0,
        stone_weight REAL NOT NULL DEFAULT 0,
        net_weight REAL NOT NULL DEFAULT 0,
        rate_per_gram REAL NOT NULL DEFAULT 0,
        total_value REAL NOT NULL DEFAULT 0,
        loan_amount REAL NOT NULL DEFAULT 0,
        disbursement_mode TEXT NOT NULL DEFAULT 'Cash',
        created_at INTEGER NOT NULL,
        updated_at INTEGER
      )
    ''');
    await legacyDb.insert('girvi_loans', {
      'ticket_no': 'OLD-GRV-1',
      'customer_id': 1,
      'item_description': 'Legacy gold ring',
      'item_count': 1,
      'huid_number': 'OLD-HUID',
      'item_photo_path': '/legacy/ring.jpg',
      'metal_type': 'Gold',
      'metal_purity': '22K',
      'gross_weight': 8.5,
      'stone_weight': 0.5,
      'net_weight': 8.0,
      'rate_per_gram': 6000.0,
      'total_value': 48000.0,
      'loan_amount': 20000.0,
      'disbursement_mode': 'Cash Rs 20000.00',
      'created_at': 0,
    });
    await legacyDb.execute('PRAGMA user_version = 20');
    await legacyDb.close();

    final migrated =
        AppDatabase.forTesting(NativeDatabase.createInBackground(dbFile));
    addTearDown(() async {
      await migrated.close();
      await tempDir.delete(recursive: true);
    });

    final items = await migrated.select(migrated.girviLoanItems).get();
    final photos = await migrated.select(migrated.girviItemPhotos).get();
    final disbursements =
        await migrated.select(migrated.girviDisbursements).get();

    expect(items, hasLength(1));
    expect(items.single.itemName, 'Legacy gold ring');
    expect(items.single.huidNumber, 'OLD-HUID');
    expect(items.single.isLegacy, isTrue);
    expect(photos.single.filePath, '/legacy/ring.jpg');
    expect(photos.single.isLegacy, isTrue);
    expect(disbursements.single.amount, 20000);
    expect(disbursements.single.details, 'Cash Rs 20000.00');
    expect(disbursements.single.isLegacy, isTrue);
  });
}

Future<int> _insertCustomer(AppDatabase db) {
  return db.into(db.customers).insert(
        CustomersCompanion.insert(
          name: 'Structured Customer',
          mobile: '9999999999',
        ),
      );
}

GirviLoansCompanion _loanInsert({
  required String ticketNo,
  required int customerId,
  required String itemDescription,
  required double loanAmount,
}) {
  return GirviLoansCompanion.insert(
    ticketNo: ticketNo,
    customerId: customerId,
    itemDescription: itemDescription,
    itemCount: const drift.Value(3),
    metalType: const drift.Value('Mixed'),
    metalPurity: const drift.Value('Mixed'),
    grossWeight: const drift.Value(15),
    stoneWeight: const drift.Value(0),
    netWeight: const drift.Value(15),
    loanAmount: drift.Value(loanAmount),
    disbursementMode: const drift.Value('Cash + UPI'),
  );
}

List<GirviLoanItemInput> _twoItems() {
  return const [
    GirviLoanItemInput(
      serialNo: 1,
      itemName: 'Gold ring',
      metalType: 'Gold',
      purity: '22K',
      purityFactor: 0.916,
      pieces: 1,
      huidNumber: 'HUID-GOLD-1',
      grossWeight: 5,
      lessWeight: 0,
      netWeight: 5,
      photoPaths: ['/photos/ring-front.jpg', '/photos/ring-back.jpg'],
    ),
    GirviLoanItemInput(
      serialNo: 2,
      itemName: 'Silver payal',
      metalType: 'Silver',
      purity: '925',
      purityFactor: 0.925,
      pieces: 2,
      grossWeight: 10,
      lessWeight: 0,
      netWeight: 10,
      photoPaths: ['/photos/payal.jpg'],
    ),
  ];
}

List<GirviDisbursementInput> _mixedDisbursements(int bankAccountId) {
  return [
    const GirviDisbursementInput(
      sequenceNo: 1,
      mode: 'Cash',
      displayLabel: 'Cash',
      amount: 10000,
    ),
    GirviDisbursementInput(
      sequenceNo: 2,
      mode: 'UPI',
      displayLabel: 'UPI',
      amount: 20000,
      referenceNo: 'UPI-REF-1',
      bankAccountId: bankAccountId,
    ),
  ];
}
