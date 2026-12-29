import 'support/legacy_metal_dispatch.dart';
import 'support/old_metal_recovery.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_controller.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_page_counter.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/metal_dispatch.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/exports/metal_dispatch_pdf.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_lifecycle_controller.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_search/stock_search_models.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_models.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';

void main() {
  late AppDatabase database;
  late PurchaseEntryRepository purchaseRepository;
  late DriftCustomerMetalPurchaseLedgerRepository ledgerRepository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    purchaseRepository = PurchaseEntryRepository(db: database);
    ledgerRepository = DriftCustomerMetalPurchaseLedgerRepository(database);
  });

  tearDown(() => database.close());

  Map<String, String> fields() => {
        'shop': 'Sample Jewellers',
        'shopAddress': 'Sample Road, Patna, Bihar 800001',
        'shopGst': '10ABCDE1234F1Z5',
        'shopState': '10',
        'phone': 'Sample contact',
        'mint': 'Sample Mint A',
        'address': 'Bakarganj, Patna, Bihar 800004',
        'mintUnregistered': 'yes',
        'fromState': '10',
        'toState': '10',
        'mode': 'Bike',
        'carrier': 'Employee',
        'carrierName': 'Sample Employee',
        'purpose': 'Melting & testing',
        'check': DispatchDetails.checks[1],
        'description': 'Old gold jewellery',
        'hsn': '7113',
        'weight': '22.000',
        'value': '82000',
        'seal': 'Packet 001'
      };

  test(
      'review transport for each leg, including interstate and unregistered senders',
      () {
    String? check(Map<String, String> edits) =>
        DispatchDetails({...fields(), ...edits})
            .error(limitMg: 22500, onward: false);
    expect(check({}), isNull);
    for (final k in [
      'mint',
      'address',
      'mode',
      'check',
      'hsn',
      'mintUnregistered',
      'shopGst',
      'carrierName'
    ]) {
      expect(check({k: ''}), isNotNull, reason: k);
    }
    expect(check({'weight': '22.501'}), isNotNull);
    expect(check({'toState': '09'}), isNotNull);
    expect(check({'toState': '09', 'place': 'Uttar Pradesh'}), isNull);
    expect(check({'check': DispatchDetails.checks.first}), isNotNull);
    expect(check({'check': DispatchDetails.checks.last, 'ewb': '12345'}),
        isNotNull);
    expect(check({'check': DispatchDetails.checks.last, 'ewb': '123456789012'}),
        isNull);
    expect(check({'shopGst': '', 'shopUnregistered': 'yes'}), isNull);
    expect(check({'mintGst': '09ABCDE1234F1Z5'}), isNotNull);
  });

  test(
      'Non-GST movement note retains purchase links and checked weights on a second trip',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _insertSalesTradeIn(database,
        billNo: 'G-1', grossWeight: 12.5, netWeight: 12);
    await _insertSalesTradeIn(database,
        billNo: 'G-2', grossWeight: 12.5, netWeight: 12);
    final entries = await ledgerRepository.fetchLedger();
    final fields = {
      'documentKind': 'movementNote',
      'shop': 'Sample Jewellers',
      'shopAddress': 'Patna, Bihar',
      'phone': '0000000000',
      'mint': 'Mint One',
      'address': 'Bakarganj, Patna',
      'purpose': 'Melting & testing',
      'weight': '25.000'
    };
    Future<MetalDispatch> send(Map<String, String> edits) =>
        LegacyMetalDispatch(database, ledgerRepository).seed(
            metal: 'GOLD',
            entries: entries,
            details: DispatchDetails({...fields, ...edits}),
            render: MetalDispatchPdf.build);
    for (final edits in [
      {'weight': '0'},
      {'weight': '25.001'},
      {'weight': '23.999'},
      {'mint': ' '},
      {'address': ''},
      {'shopGst': '10ABCDE1234F1Z5'}
    ]) {
      await expectLater(send(edits), throwsStateError);
    }
    expect(await ledgerRepository.meltingBatches(), isEmpty);
    final note = await send({'weight': '24.750'});
    final original = await ledgerRepository.documentBytes(note.number);
    expect(LotusPdfPageCounter.tryCountPages(original), 1);
    expect(note.number, startsWith('MN/'));
    expect(note.sources, hasLength(2));
    final second = await LegacyMetalDispatch(database, ledgerRepository).seed(
        metal: 'GOLD',
        previous: note,
        details: DispatchDetails({
          ...fields,
          'origin': 'Mint One, Bakarganj, Patna',
          'mint': 'Mint Two',
          'address': 'Second Street, Patna',
          'weight': '23.500',
          'purpose': 'Re-testing'
        }),
        render: MetalDispatchPdf.build);
    expect(second.previous, note.number);
    expect(second.details.weightMg, 23500);
    expect(second.batch, note.batch);
    expect(await ledgerRepository.documentBytes(note.number), original);
    expect(await ledgerRepository.meltingBatches(), hasLength(1));
    expect(
        (await ledgerRepository.documents(note.batch))
            .first
            .details
            .isMovementNote,
        isTrue);
  });

  test(
      '50 gold entries issue one single-page original with optional print set and item list',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (var i = 1; i <= 50; i++) {
      await _insertSalesTradeIn(database,
          billNo: 'S-2026-$i',
          grossWeight: 2,
          netWeight: 2,
          fineWeight: 1.832,
          rate: 8000,
          lineAmount: 16000);
    }
    final entries = await ledgerRepository.fetchLedger();
    expect(entries, hasLength(50));
    final doc = await LegacyMetalDispatch(database, ledgerRepository).seed(
        metal: 'GOLD',
        entries: entries,
        details: DispatchDetails({
          ...fields(),
          'weight': '100.000',
          'value': '800000',
          'carrier': 'Self',
          'carrierName': 'Sample Owner',
          'mode': 'On foot',
          'seal': 'P-01',
          'shop': 'Anjali Jewellers',
          'phone': '+91 00000 00000',
          'mint': 'Sample Assay Centre'
        }),
        render: MetalDispatchPdf.build);
    final saved = (await ledgerRepository.documents(doc.batch)).single;
    expect(saved.layoutVersion, 2);
    expect(
        MetalDispatch.fromJson(saved.toJson()..remove('layoutVersion'))
            .layoutVersion,
        1);
    expect(saved.sources.map((e) => e.reference).toSet(),
        equals(entries.map((e) => e.referenceNo).toSet()));
    expect(saved.sources, hasLength(50));
    expect(saved.sources.fold<int>(0, (sum, e) => sum + e.netMg), 100000);
    final original = await ledgerRepository.documentBytes(doc.number);
    final copies =
        await MetalDispatchPdf.build(saved, output: DispatchOutput.triplicate);
    final sources =
        await MetalDispatchPdf.build(saved, output: DispatchOutput.sources);
    final tag = await MetalDispatchPdf.build(saved, output: DispatchOutput.tag);
    expect(LotusPdfPageCounter.tryCountPages(original), 1);
    expect(LotusPdfPageCounter.tryCountPages(copies), 3);
    expect(LotusPdfPageCounter.tryCountPages(sources), 1);
    expect(LotusPdfPageCounter.tryCountPages(tag), 1);
    expect(await ledgerRepository.documentBytes(doc.number), original);
    expect(await ledgerRepository.meltingBatches(), hasLength(1));
    expect(await ledgerRepository.documents(doc.batch), hasLength(1));
  });

  test(
      'dispatch, failed rendering rollback, onward testing, immutable copies and a single stock lot',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await purchaseRepository.savePurchase(_purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Private seller',
        metal: PurchaseMetalType.gold));
    await _insertSalesTradeIn(database);
    final rows = await ledgerRepository.fetchLedger();
    expect(rows, hasLength(2));
    final details = DispatchDetails(fields());
    await expectLater(
        LegacyMetalDispatch(database, ledgerRepository).seed(
            metal: 'GOLD',
            entries: rows,
            details: details,
            render: (_) => throw StateError('Test PDF failure')),
        throwsStateError);
    expect(await ledgerRepository.meltingBatches(), isEmpty);
    expect((await ledgerRepository.fetchLedger()).every((e) => e.isAvailable),
        isTrue);
    final one = await LegacyMetalDispatch(database, ledgerRepository).seed(
        metal: 'GOLD',
        entries: rows,
        details: details,
        render: MetalDispatchPdf.build);
    expect(one.number, endsWith('/00001'));
    expect(one.sources.map((e) => e.reference),
        containsAll(['CMP-0001', 'SALE-2026-0001']));
    final original = await ledgerRepository.documentBytes(one.number);
    expect(original.length, greaterThan(1000));
    await expectLater(
        LegacyMetalDispatch(database, ledgerRepository).seed(
            metal: 'GOLD',
            entries: rows,
            details: details,
            render: MetalDispatchPdf.build),
        throwsStateError);
    final onward = DispatchDetails({
      ...fields(),
      'mint': 'Second Mint',
      'origin': 'Sample Mint A, Bakarganj, Patna',
      'address': 'Second testing centre, Patna',
      'weight': '21.5',
      'purpose': 'Re-testing',
      'mode': 'On foot',
      'description': 'Melted gold',
      'report': 'Slip A1 / 21.5 g / 92%',
      'hsn': '7108',
      'carrier': 'Self',
      'carrierName': 'Owner'
    });
    Future<MetalDispatch> next(MetalDispatch from) =>
        LegacyMetalDispatch(database, ledgerRepository).seed(
            metal: 'GOLD',
            previous: from,
            details: onward,
            render: MetalDispatchPdf.build);
    final two = await next(one);
    expect(two.previous, one.number);
    expect(two.batch, one.batch);
    expect((await ledgerRepository.documents(one.batch)).map((e) => e.number),
        [two.number, one.number]);
    expect(await ledgerRepository.documentBytes(one.number), original);
    expect(
        (await ledgerRepository.meltingBatches()).single.hasArchivedDocuments,
        isTrue);
    await expectLater(next(one), throwsStateError);
    await expectLater(
        ledgerRepository.recordReceipt(one.batch,
            receivedMg: 21501, purityMilliPercent: 92500, note: 'Mismatch'),
        throwsStateError);
    await ledgerRepository.recordReceipt(one.batch,
        receivedMg: 21500, purityMilliPercent: 92500, note: 'Slip A2');
    await expectLater(next(two), throwsStateError);
    await ledgerRepository.verifyAndPost(
        (await ledgerRepository.meltingBatches()).single,
        note: 'Checked');
    expect(
        (await ledgerRepository.meltingBatches()).single.lotNumber, isNotNull);
    expect((await ledgerRepository.documents(one.batch)), hasLength(2));
    expect(await ledgerRepository.documentBytes(one.number), original);
  });

  test('includes direct customer purchases and sales exchange adjustments only',
      () async {
    final customerPurchase = await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-2026-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Aarav Mehta',
        metal: PurchaseMetalType.gold,
      ),
    );
    final supplierPurchase = await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 2,
        voucherNo: 'SUP-2026-0001',
        source: PurchaseSource.fromSupplier,
        partyName: 'Lotus Bullion Supply',
        metal: PurchaseMetalType.silver,
      ),
    );
    await _insertSalesTradeIn(database);

    expect(customerPurchase, isNotNull);
    expect(supplierPurchase, isNotNull);

    final rows = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );

    expect(rows, hasLength(2));
    expect(
      rows.map((row) => row.referenceNo).toSet(),
      {'CMP-2026-0001', 'SALE-2026-0001'},
    );
    expect(
      rows.map((row) => row.source).toSet(),
      {'Direct Purchase', 'Exchange Adjustment'},
    );
    expect(rows.any((row) => row.referenceNo == 'SUP-2026-0001'), isFalse);
  });

  test(
      'groups silver direct purchases and sales exchange adjustments in silver summary',
      () async {
    final silverPurchase = await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-SIL-2026-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Riya Sharma',
        metal: PurchaseMetalType.silver,
      ),
    );

    await _insertSalesTradeIn(
      database,
      billNo: 'SALE-SIL-2026-0001',
      customerName: 'Kabir Jain',
      metalType: 'SILVER',
      itemDescription: 'Old Silver Anklet',
      grossWeight: 25,
      netWeight: 24,
      purity: 80,
      fineWeight: 19.2,
      rate: 72,
      lineAmount: 1382.4,
    );

    expect(silverPurchase, isNotNull);

    final rows = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );

    final silverRows =
        rows.where((row) => row.metalType.toUpperCase() == 'SILVER').toList();
    final summary = buildCustomerMetalPurchaseSummary(
      metal: CustomerMetalPurchaseMetal.silver,
      entries: silverRows,
    );

    expect(silverRows, hasLength(2));
    expect(
      silverRows.map((row) => row.referenceNo).toSet(),
      {'CMP-SIL-2026-0001', 'SALE-SIL-2026-0001'},
    );
    expect(summary.entryCount, 2);
    expect(summary.customerCount, 2);
    expect(summary.directPurchaseCount, 1);
    expect(summary.tradeInCount, 1);
    expect(summary.grossWeight, closeTo(35, 0.001));
    expect(summary.fineWeight, closeTo(28.36, 0.001));
    expect(summary.amount, closeTo(11382.4, 0.001));
  });

  test('marks POS purchase-from-customer rows as direct purchase source',
      () async {
    await _insertSalesTradeIn(
      database,
      billNo: 'SALE-PUR-2026-0001',
      customerName: 'Ira Kapoor',
      settlementType: 'PURCHASE_FROM_CUSTOMER',
    );

    final rows = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );

    final row = rows.single;
    final summary = buildCustomerMetalPurchaseSummary(
      metal: CustomerMetalPurchaseMetal.gold,
      entries: rows,
    );

    expect(row.source, 'Purchase From Customer');
    expect(summary.directPurchaseCount, 1);
    expect(summary.tradeInCount, 0);
  });

  test('loads read-only voucher detail for direct customer purchases',
      () async {
    final bankAccountId = await database.into(database.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Primary Current',
            bankName: 'HDFC Bank',
            accountNumber: '111122223333',
          ),
        );
    final saved = await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-VIEW-2026-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Tara Soni',
        metal: PurchaseMetalType.gold,
        mobile: '9876543210',
        city: 'Jaipur',
        panNumber: 'ABCDE1234F',
        cashPaid: 6000,
        upiPaid: 2500,
        upiBankAccountId: bankAccountId,
        bankPaid: 0,
        totalPaid: 8500,
        balanceDue: 1500,
        promiseDate: DateTime(2026, 9, 3),
        sellerPhotoPath: r'D:\seller-photo.jpg',
      ),
    );

    expect(saved, isNotNull);

    final detail = await ledgerRepository.fetchVoucherDetail(saved!.voucherId);

    expect(detail, isNotNull);
    expect(detail!.voucherNo, 'CMP-VIEW-2026-0001');
    expect(detail.partyName, 'Tara Soni');
    expect(detail.mobile, '9876543210');
    expect(detail.city, 'Jaipur');
    expect(detail.panNumber, 'ABCDE1234F');
    expect(detail.totalPaid, 8500);
    expect(detail.balanceDue, 1500);
    expect(detail.resolvedPaymentStatus, 'PARTIAL');
    expect(detail.promiseDate, DateTime(2026, 9, 3));
    expect(detail.sellerPhotoPath, r'D:\seller-photo.jpg');
    expect(detail.lines, hasLength(1));
    expect(detail.lines.single.metalType, 'GOLD');
    expect(detail.lines.single.itemDescription, 'GOLD Customer Purchase');
    expect(detail.lines.single.grossWeight, 10);
    expect(detail.lines.single.lessWeight, 0);
    expect(detail.fineWeight, closeTo(9.16, 0.001));
  });

  test('confirmed UPI recovery credits the selected bank exactly once',
      () async {
    final accountId = await database.into(database.bankAccounts).insert(
        BankAccountsCompanion.insert(
            accountName: 'Shop', bankName: 'Bank', accountNumber: 'AUDIT001'));
    await purchaseRepository.savePurchase(_purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'C-RECOVERY-BANK',
        source: PurchaseSource.fromCustomer,
        partyName: 'Test',
        metal: PurchaseMetalType.silver));
    final original = (await ledgerRepository.fetchLedger()).single;
    await recoverMetal(database, original.referenceNo, bank: accountId);
    await expectLater(
        recoverMetal(database, original.referenceNo, bank: accountId),
        throwsStateError);
    final receipt =
        await database.select(database.bankTransactions).getSingle();
    expect(receipt.type, 'CREDIT');
    expect(receipt.paymentMode, 'UPI');
    expect(receipt.accountId, accountId);
    expect(receipt.amount, original.paidAmount);
    expect(
        await database.select(database.cashTransactions).get(), hasLength(1));
    expect(
        await database.select(database.customerRefundPayables).get(), isEmpty);
  });
  test('marks customer metal entry returned without deleting original record',
      () async {
    await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-RET-2026-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Neel Verma',
        metal: PurchaseMetalType.gold,
      ),
    );

    final beforeReturn = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );
    final original = beforeReturn.single;

    await expectLater(
        ledgerRepository.markReturned(original), throwsStateError);
    await expectLater(
        recoverMetal(database, original.referenceNo,
            amount: original.paidAmount - 0.01),
        throwsStateError);
    await expectLater(recoverMetal(database, original.referenceNo, bank: 999),
        throwsStateError);
    expect((await database.select(database.cashTransactions).get()).length, 1);
    await recoverMetal(database, original.referenceNo);
    await expectLater(
        recoverMetal(database, original.referenceNo), throwsStateError);
    final cash = await database.select(database.cashTransactions).get();
    expect(cash.length, 2);
    expect(cash.singleWhere((r) => r.type == 'INCOME').amount,
        original.paidAmount);
    expect(
        await database.select(database.customerRefundPayables).get(), isEmpty);

    final afterReturn = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );
    final returned = afterReturn.single;
    final activeSummary = buildCustomerMetalPurchaseSummary(
      metal: CustomerMetalPurchaseMetal.gold,
      entries: afterReturn.where((entry) => !entry.isReturned).toList(),
    );

    expect(returned.referenceNo, 'CMP-RET-2026-0001');
    expect(returned.sourceDocumentId, isPositive);
    expect(returned.isReturned, isTrue);
    expect(returned.returnedAt, isNotNull);
    expect(activeSummary.entryCount, 0);
    expect(activeSummary.grossWeight, 0);
    expect(activeSummary.amount, 0);
    final returnedUnits = await database.customSelect(
      'SELECT status FROM stock_item_units WHERE purchase_voucher_id = ?',
      variables: [Variable.withInt(returned.sourceDocumentId)],
    ).get();
    expect(returnedUnits, isNotEmpty);
    expect(
        returnedUnits
            .every((unit) => unit.read<String>('status') == 'Returned'),
        isTrue);
  });

  test(
      'net-rate receipts preserve unknown fine, validate units and require verification',
      () async {
    await _insertSalesTradeIn(database,
        metalType: 'SILVER',
        purity: 0,
        fineWeight: 0,
        rate: 40,
        lineAmount: 480);
    final rows = await ledgerRepository.fetchLedger();
    final number = await ledgerRepository.createMeltingBatch(
        metalType: 'SILVER', entries: rows);
    Future<void> receive(int mg, int assay) =>
        ledgerRepository.recordReceipt(number,
            receivedMg: mg, purityMilliPercent: assay, note: 'Silver');
    for (final pair in [
      (0, 90000),
      (12001, 92000),
      (11000, 0),
      (11000, 100001)
    ]) {
      await expectLater(receive(pair.$1, pair.$2), throwsStateError);
    }
    expect((await ledgerRepository.meltingBatches()).single.lotNumber, isNull);
    await receive(11000, 92000);
    await expectLater(receive(11000, 92000), throwsStateError);
    final batch = (await ledgerRepository.meltingBatches()).single;
    expect(batch.fineLossMg, isNull);
    expect(batch.weightLossMg, 1000);
    await expectLater(
        ledgerRepository.verifyAndPost(batch, note: ''), throwsStateError);
    await ledgerRepository.verifyAndPost(batch,
        note: 'Original purchase at net rate');
    expect((await ledgerRepository.meltingBatches()).single.lotNumber,
        'RAW-$number');
    expect((await database.select(database.stockItems).get()), isEmpty);
  });

  test(
      'one lot for multiple lines, excludes void sales and rolls back a failed stock post',
      () async {
    await _insertSalesTradeIn(database, billNo: 'A');
    await _insertSalesTradeIn(database, billNo: 'B');
    await _insertSalesTradeIn(database, billNo: 'C');
    await database
        .customStatement("UPDATE bills SET status='VOID' WHERE bill_no='C'");
    final rows = await ledgerRepository.fetchLedger();
    expect(rows.length, 2);
    final number = await ledgerRepository.createMeltingBatch(
        metalType: 'GOLD', entries: rows);
    await ledgerRepository.recordReceipt(number,
        receivedMg: 23000, purityMilliPercent: 96000, note: '');
    final batch = (await ledgerRepository.meltingBatches()).single;
    expect(batch.inputMg, 24000);
    expect(batch.fineLossMg, -96);
    await expectLater(
        ledgerRepository.verifyAndPost(batch, note: ''), throwsStateError);
    await database.customStatement(
        "CREATE TRIGGER test_fail BEFORE INSERT ON raw_metal_lots BEGIN SELECT RAISE(ABORT,'forced failure'); END");
    await expectLater(
        ledgerRepository.verifyAndPost(batch, note: 'Assay verified'),
        throwsA(anything));
    expect((await ledgerRepository.meltingBatches()).single.stage, batch.stage);
    await database.customStatement("DROP TRIGGER test_fail");
    await ledgerRepository.verifyAndPost(batch, note: 'Assay verified');
    expect((await ledgerRepository.meltingBatches()).single.lotNumber,
        'RAW-$number');
  });

  test(
      'legacy closed records never create stock and edited references require review',
      () async {
    await _insertSalesTradeIn(database);
    final entries = await ledgerRepository.fetchLedger();
    final e = entries.single;
    await database.customStatement("""INSERT INTO customer_metal_melting_batches
      (batch_no,metal_type,item_count,status,created_at) VALUES ('LEGACY','GOLD',1,'MELTED_CLOSED',1)""");
    await database.customStatement(
        """INSERT INTO customer_metal_melting_batch_lines
      (batch_id,batch_no,source,source_entry_id,reference_no,customer_name,metal_type,transferred_at)
      VALUES (1,'LEGACY',?,?,?,'Seller','GOLD',1)""",
        [e.source, e.id, e.referenceNo]);
    expect(
        (await ledgerRepository.fetchLedger()).single.isMeltingClosed, isTrue);
    expect(await ledgerRepository.meltingBatches(), isEmpty);
    await database.customStatement('UPDATE bill_old_gold_items SET id=9001');
    final edited = await ledgerRepository.fetchLedger();
    expect(edited.single.metalFlowStatusLabel, 'Review required');
    expect(edited.single.isAvailable, isFalse);
    await expectLater(
        ledgerRepository.createMeltingBatch(metalType: 'GOLD', entries: edited),
        throwsStateError);
    expect(await ledgerRepository.meltingBatches(), isEmpty);
  });

  test('two of five gold items on one voucher can be melted independently',
      () async {
    await purchaseRepository.savePurchase(_purchaseDraft(
      sequenceNo: 5,
      voucherNo: 'CMP-0005',
      source: PurchaseSource.fromCustomer,
      partyName: 'Single seller',
      metal: PurchaseMetalType.gold,
      additionalMetals: List.filled(4, PurchaseMetalType.gold),
      cashPaid: 50000,
      totalPaid: 50000,
    ));
    const gold = CustomerMetalPurchaseMetal.gold;
    final report =
        CustomerMetalPurchaseLedgerController(repository: ledgerRepository);
    addTearDown(report.dispose);
    await report.fetchData();
    final items = report.entriesForMetal(gold);
    expect(items, hasLength(5));
    expect(items.map((e) => e.referenceNo).toSet(), {'CMP-0005'});
    final selected = [items[1], items[3]];
    final sentIds = selected.map((e) => e.id).toSet();
    final remainingIds = {items[0].id, items[2].id, items[4].id};
    final first =
        await report.createMeltingBatch(metal: gold, selectedEntries: selected);

    Future<void> checkRemaining(String sentStatus) async {
      await report.fetchData();
      expect(
          report.entriesForMetal(gold).map((e) => e.id).toSet(), remainingIds);
      final rows = await report.fetchMeltingCheckoutEntries(metal: gold);
      expect(rows, hasLength(5));
      expect(
          rows.where((e) => e.meltingBatchNo == first).map((e) => e.id).toSet(),
          sentIds);
      expect(
          rows
              .where((e) => e.isAvailable && e.meltingBatchNo == null)
              .map((e) => e.id)
              .toSet(),
          remainingIds);
      final stock = await database
          .customSelect(
              'SELECT purchase_voucher_item_id, status FROM stock_item_units')
          .get();
      expect(stock, hasLength(5));
      expect({
        for (final row in stock)
          row.read<int>('purchase_voucher_item_id'): row.read<String>('status')
      }, {
        for (final id in sentIds) id: sentStatus,
        for (final id in remainingIds) id: 'Processing'
      });
    }

    expect((await ledgerRepository.meltingBatches()).single.inputMg, 20000);
    await checkRemaining('Sent for Melting');
    await ledgerRepository.recordReceipt(first,
        receivedMg: 18600, purityMilliPercent: 98000, note: 'Checked');
    await checkRemaining('Sent for Melting');
    await ledgerRepository.verifyAndPost(
        (await ledgerRepository.meltingBatches()).single,
        note: 'Verified');
    await checkRemaining('Melted');

    final second = await report.createMeltingBatch(
        metal: gold, selectedEntries: report.entriesForMetal(gold));
    expect(second, isNot(first));
    expect(
        report.entries
            .where((e) => e.meltingBatchNo == second)
            .map((e) => e.id)
            .toSet(),
        remainingIds);
    expect(
        report.entries.where((e) => e.isMeltingClosed).map((e) => e.id).toSet(),
        sentIds);
    expect(report.dashboardSummary.voucherCount, 1);
    expect(report.entriesForMetal(gold), isEmpty);
  });

  test(
      'one mixed purchase voucher keeps 3 silver items independent of 5 gold items through posting',
      () async {
    await purchaseRepository.savePurchase(_purchaseDraft(
      sequenceNo: 5,
      voucherNo: 'CMP-0005',
      source: PurchaseSource.fromCustomer,
      partyName: 'Mixed purchase',
      metal: PurchaseMetalType.gold,
      additionalMetals: [
        ...List.filled(4, PurchaseMetalType.gold),
        ...List.filled(3, PurchaseMetalType.silver),
      ],
      cashPaid: 80000,
      totalPaid: 80000,
    ));
    const gold = CustomerMetalPurchaseMetal.gold;
    const silver = CustomerMetalPurchaseMetal.silver;
    final report =
        CustomerMetalPurchaseLedgerController(repository: ledgerRepository);
    addTearDown(report.dispose);
    await report.fetchData();
    expect(report.error, isNull);
    expect(report.entries, hasLength(8));
    expect(report.entries.map((e) => e.referenceNo).toSet(), {'CMP-0005'});
    expect(report.dashboardSummary.voucherCount, 1);
    expect(report.summaryForMetal(gold).entryCount, 5);
    expect(report.summaryForMetal(silver).entryCount, 3);
    final goldItems = report.entriesForMetal(gold);
    final silverIds = report.entriesForMetal(silver).map((e) => e.id).toSet();
    expect(silverIds, hasLength(3));
    await expectLater(
        report.createMeltingBatch(metal: gold, selectedEntries: report.entries),
        throwsStateError);
    expect(await ledgerRepository.meltingBatches(), isEmpty);
    final goldBatch = await report.createMeltingBatch(
        metal: gold, selectedEntries: goldItems);
    await expectLater(
        report.createMeltingBatch(metal: gold, selectedEntries: goldItems),
        throwsStateError);

    Future<void> verifySilverAvailable(String goldStatus) async {
      await report.fetchData();
      expect(report.entriesForMetal(gold), isEmpty);
      expect(report.entries.where((e) => e.meltingBatchNo == goldBatch),
          hasLength(5));
      expect(
          report.entriesForMetal(silver).map((e) => e.id).toSet(), silverIds);
      final rows = await report.fetchMeltingCheckoutEntries(metal: silver);
      expect(rows, hasLength(3));
      expect(
          rows.every((e) => e.isAvailable && e.meltingBatchNo == null), isTrue);
      expect(await ledgerRepository.meltingBatches(metal: 'SILVER'), isEmpty);
      final stock = await database
          .customSelect(
              'SELECT purchase_voucher_item_id, status FROM stock_item_units')
          .get();
      expect(stock, hasLength(8));
      for (final row in stock) {
        expect(
            row.read<String>('status'),
            silverIds.contains(row.read<int>('purchase_voucher_item_id'))
                ? 'Processing'
                : goldStatus);
      }
    }

    final batch = (await ledgerRepository.meltingBatches()).single;
    expect(batch.itemCount, 5);
    expect(batch.inputMg, 50000);
    expect(batch.hasArchivedDocuments, isFalse);
    await verifySilverAvailable('Sent for Melting');
    await ledgerRepository.recordReceipt(goldBatch,
        receivedMg: 46500, purityMilliPercent: 98000, note: 'Checked');
    await ledgerRepository.verifyAndPost(
        (await ledgerRepository.meltingBatches()).single,
        note: 'Verified');
    await verifySilverAvailable('Melted');
    final silverBatch = await report.createMeltingBatch(
        metal: silver, selectedEntries: report.entriesForMetal(silver));
    expect(silverBatch, isNot(goldBatch));
    expect(
        report.entries
            .where((e) => e.meltingBatchNo == silverBatch)
            .map((e) => e.id)
            .toSet(),
        silverIds);
    expect(report.entries.where((e) => e.isMeltingClosed), hasLength(5));
    expect(report.dashboardSummary.voucherCount, 1);
    expect(
        (await ledgerRepository.meltingBatches(metal: 'SILVER')).single.inputMg,
        30000);
    expect(
        await database
            .customSelect('SELECT * FROM metal_dispatch_documents')
            .get(),
        isEmpty);
  });

  test('moves selected customer metal entries into melting batch', () async {
    await purchaseRepository.savePurchase(
      _purchaseDraft(
        sequenceNo: 1,
        voucherNo: 'CMP-MELT-2026-0001',
        source: PurchaseSource.fromCustomer,
        partyName: 'Ayaan Shah',
        metal: PurchaseMetalType.gold,
      ),
    );

    final beforeTransfer = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );

    final batchNo = await ledgerRepository.createMeltingBatch(
      metalType: 'GOLD',
      entries: beforeTransfer,
    );

    final afterTransfer = await ledgerRepository.fetchLedger(
      startDate: DateTime(2020),
      endDate: DateTime(2100, 12, 31),
    );
    final transferred = afterTransfer.single;
    final activeSummary = buildCustomerMetalPurchaseSummary(
      metal: CustomerMetalPurchaseMetal.gold,
      entries: afterTransfer.where((entry) => entry.isAvailable).toList(),
    );

    expect(batchNo, matches(RegExp(r'^MT-\d{2}-\d{2}-001$')));
    expect(transferred.isTransferredToMelting, isTrue);
    expect(transferred.meltingBatchNo, batchNo);
    expect(transferred.transferredToMeltingAt, isNotNull);
    expect(activeSummary.entryCount, 0);
    expect(activeSummary.fineWeight, 0);
    expect(transferred.metalFlowStatusLabel, 'Sent for Melting');
    final stock = StockLifecycleController(database);
    final unit = (await database
            .customSelect("SELECT id FROM stock_item_units")
            .getSingle())
        .read<int>('id');
    for (final status in ['Sent for Melting', 'Melted', 'Available']) {
      final item = StockSearchResult(
          id: unit,
          stockItemId: null,
          purchaseVoucherId: null,
          batchCode: '',
          unitCode: '',
          pieceNo: 1,
          metalType: 'Gold',
          itemType: '',
          segment: '',
          itemName: '',
          huid: '',
          grossWeight: 10,
          lessWeight: 0,
          netWeight: 10,
          purityPercent: 91.6,
          actualFineWeight: 9.16,
          valuationFineWeight: 9.16,
          ratePerGram: 0,
          makingAmount: 0,
          unitCost: 0,
          supplierId: null,
          supplierName: '',
          status: status,
          createdAt: null,
          soldAt: null,
          voucherNo: '',
          supplierInvoiceNo: '',
          taxType: '',
          soldBillNo: '',
          soldCustomerName: '',
          soldBillDate: null,
          soldBillAmount: 0,
          soldProfitAmount: 0);
      if (status != 'Available') expect(stock.actionsFor(item), isEmpty);
      await expectLater(
          stock.applyAction(
              item: item,
              action: const StockLifecycleAction(
                  label: 'Test', targetStatus: 'Reserved', reasonHint: ''),
              reason: 'Test manual action'),
          throwsStateError);
    }
    final sent = await database
        .customSelect("SELECT status FROM stock_item_units")
        .get();
    expect(sent.single.read<String>('status'), 'Sent for Melting');
    await ledgerRepository.recordReceipt(batchNo,
        receivedMg: 9300, purityMilliPercent: 98000, note: 'Refiner 1');
    final resumed = DriftCustomerMetalPurchaseLedgerRepository(database);
    final checked = (await resumed.meltingBatches()).single;
    expect(checked.weightLossMg, 700);
    expect(checked.recoveredFineMg, 9114);
    expect(checked.fineLossMg, 46);
    expect((await resumed.fetchLedger()).single.metalFlowStatusLabel,
        'Melting Received');
    await resumed.verifyAndPost(checked, note: 'Weight checked');
    await expectLater(
        resumed.verifyAndPost(checked, note: 'duplicate'), throwsStateError);
    expect((await resumed.fetchLedger()).single.isMeltingClosed, isTrue);
    final lot =
        await database.customSelect("SELECT * FROM raw_metal_lots").getSingle();
    expect(lot.read<int>('weight_mg'), 9300);
    expect(lot.read<int>('fine_mg'), 9114);
    expect(lot.read<int>('fine_loss_mg'), 46);
    final meltedUnits = await database.customSelect(
      'SELECT status FROM stock_item_units WHERE purchase_voucher_id = ?',
      variables: [Variable.withInt(transferred.sourceDocumentId)],
    ).get();
    expect(meltedUnits, isNotEmpty);
    expect(meltedUnits.every((unit) => unit.read<String>('status') == 'Melted'),
        isTrue);
  });
}

Future<void> _insertSalesTradeIn(
  AppDatabase database, {
  String billNo = 'SALE-2026-0001',
  String customerName = 'Meera Shah',
  String metalType = 'GOLD',
  String itemDescription = 'Old Gold Bangles',
  double grossWeight = 12.5,
  double netWeight = 12.0,
  double purity = 91.6,
  double fineWeight = 10.992,
  double rate = 6550,
  double lineAmount = 72000,
  String settlementType = 'EXCHANGE_ADJUSTMENT',
}) async {
  final billId = await database.into(database.bills).insert(
        BillsCompanion.insert(
          billNo: billNo,
          customerName: Value(customerName),
          billDate: Value(DateTime.now()),
        ),
      );

  await database.into(database.billTradeInItems).insert(
        BillTradeInItemsCompanion.insert(
          billId: billId,
          metalType: Value(metalType),
          settlementType: Value(settlementType),
          itemDescription: Value(itemDescription),
          grossWeight: Value(grossWeight),
          netWeight: Value(netWeight),
          purity: Value(purity),
          fineWeight: Value(fineWeight),
          rate: Value(rate),
          lineAmount: Value(lineAmount),
        ),
      );
}

PurchaseVoucherDraft _purchaseDraft({
  required int sequenceNo,
  required String voucherNo,
  required PurchaseSource source,
  required String partyName,
  required PurchaseMetalType metal,
  List<PurchaseMetalType> additionalMetals = const [],
  String? mobile,
  String? city,
  String? panNumber,
  double cashPaid = 10000,
  double upiPaid = 0,
  int? upiBankAccountId,
  double bankPaid = 0,
  double cardPaid = 0,
  double totalPaid = 10000,
  double balanceDue = 0,
  DateTime? promiseDate,
  String? sellerPhotoPath,
}) {
  final metals = [metal, ...additionalMetals];
  final total = 10000.0 * metals.length;
  return PurchaseVoucherDraft(
    sequenceNo: sequenceNo,
    voucherNo: voucherNo,
    source: source,
    taxType: PurchaseTaxType.normal,
    discountType: PurchaseDiscountType.flatAmount,
    discountValue: 0,
    discountAmount: 0,
    grossAmount: total,
    taxableAmount: total,
    gstAmount: 0,
    cgstAmount: 0,
    sgstAmount: 0,
    grandTotal: total,
    cashPaid: cashPaid,
    upiPaid: upiPaid,
    upiBankAccountId: upiBankAccountId,
    bankPaid: bankPaid,
    cardPaid: cardPaid,
    totalPaid: totalPaid,
    balanceDue: balanceDue,
    promiseDate: promiseDate,
    sellerPhotoPath: sellerPhotoPath,
    party: PurchaseVoucherPartyDraft(
      name: partyName,
      mobile: mobile,
      city: city,
      panNumber: panNumber,
    ),
    items: [
      for (final metal in metals)
        PurchaseVoucherItemDraft(
          metal: metal,
          description: '${metal.displayName} Customer Purchase',
          grossWeight: 10,
          lessWeight: 0,
          netWeight: 10,
          purity: 91.6,
          fineWeight: 9.16,
          rate: 1000,
          lineAmount: 10000,
        ),
    ],
  );
}
