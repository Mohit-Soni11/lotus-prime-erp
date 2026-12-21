import 'support/old_metal_recovery.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';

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

  for (final step in [
    'return-then-melt',
    'melt-then-return',
    'melt-twice',
    'mix'
  ]) {
    test('old metal state $step', () async {
      await purchaseRepository.savePurchase(_purchaseDraft(
          sequenceNo: 1,
          voucherNo: 'AUDIT-1',
          source: PurchaseSource.fromCustomer,
          partyName: 'Test',
          metal: PurchaseMetalType.gold));
      final entries = await ledgerRepository.fetchLedger(
          startDate: DateTime(2020), endDate: DateTime(2100));
      final e = entries.single;
      Future<String> melt() => ledgerRepository.createMeltingBatch(
          metalType: step == 'mix' ? 'SILVER' : 'GOLD', entries: entries);
      if (step == 'mix') {
        await expectLater(melt(), throwsStateError);
        return;
      }
      if (step == 'return-then-melt') {
        await recoverMetal(database, e.referenceNo);
      } else {
        await melt();
      }
      if (step == 'melt-then-return') {
        await expectLater(
            recoverMetal(database, e.referenceNo), throwsStateError);
        expect(
            (await database.select(database.cashTransactions).get()).length, 1);
      } else {
        await expectLater(melt(), throwsStateError);
      }
      final count = await database
          .customSelect(
              'select count(*) as n from customer_metal_melting_batches')
          .getSingle();
      expect(count.read<int>('n'), step == 'return-then-melt' ? 0 : 1);
    });
  }
}

PurchaseVoucherDraft _purchaseDraft({
  required int sequenceNo,
  required String voucherNo,
  required PurchaseSource source,
  required String partyName,
  required PurchaseMetalType metal,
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
  return PurchaseVoucherDraft(
    sequenceNo: sequenceNo,
    voucherNo: voucherNo,
    source: source,
    taxType: PurchaseTaxType.normal,
    discountType: PurchaseDiscountType.flatAmount,
    discountValue: 0,
    discountAmount: 0,
    grossAmount: 10000,
    taxableAmount: 10000,
    gstAmount: 0,
    cgstAmount: 0,
    sgstAmount: 0,
    grandTotal: 10000,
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
