import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/logic/finance/due_collection_entry/due_collection_entry_controller.dart';
import 'package:lotus_erp/models/finance/due_collection_entry/due_collection_entry_model.dart';
import 'package:lotus_erp/repositories/finance/due_collection_entry_repository.dart';
import 'package:lotus_erp/ui/finance/due_collection_entry/due_collection_entry_screen.dart';

void main() {
  test('bank option shows holder name and masked account number', () {
    const account = DueCollectionBankAccountModel(
      id: 1,
      accountName: 'Bank Account 1',
      bankName: 'SBI',
      holderName: 'MOHIT KUMAR',
      accountNumber: '123456789658',
      upiId: null,
      isPrimary: true,
    );
    expect(account.selectionLabel, 'SBI · MOHIT KUMAR · xxxx xxxx 9658');
  });

  testWidgets('selected collection stays readable at different window sizes',
      (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = DueCollectionEntryController(
      repository: _FixtureDueRepository(database),
    );
    addTearDown(() async {
      controller.dispose();
      await database.close();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    tester.view.devicePixelRatio = 1;
    for (final (size, textScale) in [
      (const Size(1920, 1080), 1.0),
      (const Size(1200, 750), 1.4),
      (const Size(980, 750), 1.4),
      (const Size(850, 750), 1.4),
      (const Size(480, 800), 1.4),
      (const Size(360, 800), 1.4),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: DueCollectionEntryScreen(controller: controller),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      if (controller.customers.isNotEmpty &&
          controller.selectedCustomer == null) {
        controller.selectCustomer(controller.customers.first);
        await tester.pump();
      }
      controller.setPaymentMode(DueCollectionPaymentMode.bank);
      controller.setBankAccount(1);
      await tester.pump();
      expect(controller.selectedBill, isNotNull);
      expect(find.text('SBI · MOHIT KUMAR · xxxx xxxx 9658'), findsWidgets);
      expect(tester.takeException(), isNull,
          reason: 'Selected collection overflowed at $size, scale $textScale');
    }
  });
}

class _FixtureDueRepository extends DueCollectionEntryRepository {
  _FixtureDueRepository(AppDatabase database) : super(db: database);

  static final bills = [
    DueCollectionBillModel(
      id: 1,
      billNo: 'AJ-TI-26-001',
      customerId: 1,
      customerName: 'REYANSH SONI',
      mobile: '9304479436',
      city: 'Patna',
      address: 'East Lakshmi Nagar, Patna, Bihar, 800027',
      billDate: DateTime.now(),
      promiseDate: DateTime.now().add(const Duration(days: 14)),
      finalAmount: 6234567.28,
      discountAmount: 0,
      paidAmount: 5000000,
      dueAmount: 1234567.28,
      paymentStatus: 'PARTIAL',
      billingMode: 'RETAIL',
      billType: 'GST',
    ),
  ];

  @override
  Stream<List<DueCollectionBillModel>> watchDueBills() => Stream.value(bills);

  @override
  Future<List<DueCollectionBankAccountModel>> fetchBankAccounts() async => [
        const DueCollectionBankAccountModel(
          id: 1,
          accountName: 'Bank Account 1',
          bankName: 'SBI',
          holderName: 'MOHIT KUMAR',
          accountNumber: '123456789658',
          upiId: null,
          isPrimary: true,
        ),
      ];
}
