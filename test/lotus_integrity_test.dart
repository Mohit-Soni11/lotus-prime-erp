import 'dart:io';
import 'package:lotus_erp/features/finance/ledger/data/reconciliation_queries.dart';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/due_management/domain/services/bill_due_policy.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/stock_transfer_repository.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    as stock;
import 'package:lotus_erp/features/stock/shared/domain/models/stock_transfer/stock_transfer_models.dart';
import 'package:lotus_erp/models/finance/due_collection_entry/due_collection_entry_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart'
    as pos;
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/repositories/booking_advance/booking_advance_repository.dart';
import 'package:lotus_erp/repositories/finance/due_collection_entry_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_checkout_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_stock_lookup_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late PosCheckoutRepository repository;
  late int customerId;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = PosCheckoutRepository(db: db);
    customerId = await db.into(db.customers).insert(CustomersCompanion.insert(
        name: 'Audit customer', mobile: '9000000000'));
  });
  tearDown(() => db.close());

  Future<void> receipt(int id, double amount,
      {int? bank, double discount = 0}) async {
    final root = await Directory.systemTemp.createTemp('audit_lotus_');
    addTearDown(() => root.delete(recursive: true));
    final result = await DueCollectionEntryRepository(
            db: db,
            issuedInvoiceArchive:
                IssuedInvoiceArchive(directoryProvider: () async => root))
        .saveCollection(
            billId: id,
            amount: amount,
            discountAmount: discount,
            mode: bank == null
                ? DueCollectionPaymentMode.cash
                : DueCollectionPaymentMode.upi,
            bankAccountId: bank,
            nextPromiseDate: null,
            notes: 'Synthetic test');
    expect(result.success, isTrue, reason: result.message);
  }

  test('edit after a later receipt', () async {
    final item = _goldRing();
    addTearDown(item.dispose);
    final invoice = _invoice(item, cashPaid: 800);
    final sale =
        await repository.finalizeSale(invoice: invoice, customerId: customerId);
    await receipt(sale.billId, 200);
    final before = (await db.select(db.bills).get()).single;
    await repository.updateSale(
        billId: sale.billId,
        invoice: invoice.copyWith(invoiceNumber: before.billNo),
        customerId: customerId);
    final after = (await db.select(db.bills).get()).single;
    final ledger = (await db.select(db.cashTransactions).get())
        .where((e) => !e.isVoided)
        .fold<double>(0, (t, e) => t + e.amount);
    expect(before.paidAmount, 1000);
    expect(ledger, 1000);
    expect(await db.customSelect(invoiceChecks).get(), isEmpty);
    expect(after.paidAmount, ledger,
        reason: 'The later receipt must survive an edit.');
    expect(after.dueAmount, 0);
  });

  test('mixed later receipts survive an edit and stale previews are rejected',
      () async {
    final item = _goldRing();
    addTearDown(item.dispose);
    final invoice = _invoice(item, cashPaid: 800);
    final sale =
        await repository.finalizeSale(invoice: invoice, customerId: customerId);
    final bank = await db.into(db.bankAccounts).insert(
        BankAccountsCompanion.insert(
            accountName: 'Test bank', bankName: 'Test', accountNumber: '123'));
    await receipt(sale.billId, 50);
    await receipt(sale.billId, 70, bank: bank);
    final draft = await repository.fetchEditableBill(sale.billId);
    expect(draft!.laterReceipts, 120);
    Future<void> save(double receipts) => repository.updateSale(
        billId: sale.billId,
        customerId: customerId,
        invoice: invoice,
        expectedReceipts: receipts);
    await expectLater(save(50), throwsStateError);
    await save(draft.laterReceipts);
    final bill = (await db.select(db.bills).get()).single;
    expect(bill.paidAmount, 920);
    expect(await db.customSelect(invoiceChecks).get(), isEmpty);
    expect(bill.dueAmount, 80);
    expect(bill.paymentStatus, 'PARTIAL');
    final snapshot = await db
        .customSelect('SELECT issued_due FROM bill_issue_snapshots')
        .getSingle();
    expect(snapshot.read<double>('issued_due'), 200);
    expect(
        (await db.select(db.bankTransactions).get()).single.isVoided, isFalse);
  });

  test('editing after a discounted receipt keeps the original Day Book amount',
      () async {
    final item = _goldRing();
    addTearDown(item.dispose);
    final invoice = _invoice(item, cashPaid: 800);
    final sale =
        await repository.finalizeSale(invoice: invoice, customerId: customerId);
    await receipt(sale.billId, 190, discount: 10);
    await repository.updateSale(
        billId: sale.billId,
        customerId: customerId,
        expectedReceipts: 190,
        invoice: invoice.copyWith(
          invoiceNumber: sale.invoiceNumber,
          discountAmount: 10,
          grandTotal: 990,
          taxableAmount: 990,
          dueCollectionPaid: 190,
          balanceDue: 0,
        ));
    final bill = await db.select(db.bills).getSingle();
    expect(bill.paidAmount, 990);
    expect(await db.customSelect(invoiceChecks).get(), isEmpty);
    expect(bill.dueAmount, 0);
    final issue = await db
        .customSelect(
            'SELECT final_amount, taxable_amount, issued_due FROM bill_issue_snapshots')
        .getSingle();
    expect(issue.read<double>('final_amount'), 1000);
    expect(issue.read<double>('taxable_amount'), 1000);
    expect(issue.read<double>('issued_due'), 200);
  });

  test(
      'audit flags a historically paid bill with an outstanding balance and missing receipt',
      () async {
    await db.into(db.bills).insert(BillsCompanion.insert(
        billNo: 'PAST-1',
        finalAmount: const drift.Value(1000),
        paidAmount: const drift.Value(999.60),
        cashPaid: const drift.Value(999.60),
        dueAmount: const drift.Value(0.40),
        paymentStatus: const drift.Value('PAID')));
    final rows = await db.customSelect(invoiceChecks).get();
    expect(
        rows.map((row) => row.data['issue']),
        unorderedEquals([
          'Invoice payment mismatch',
          'Balance or payment status mismatch'
        ]));
    expect((await db.select(db.bills).getSingle()).dueAmount, 0.4);
  });

  test('balance remaining after payment', () async {
    final id = await db.into(db.bills).insert(BillsCompanion.insert(
        billNo: 'TEST-01',
        totalAmount: const drift.Value(1000),
        finalAmount: const drift.Value(1000),
        paidAmount: const drift.Value(800),
        cashPaid: const drift.Value(800),
        dueAmount: const drift.Value(200),
        paymentStatus: const drift.Value('PARTIAL')));
    await receipt(id, 199.60);
    final b = (await db.select(db.bills).get()).single;
    expect(BillDuePolicy.customerDue(b), closeTo(0.40, 0.0001));
    expect(BillDuePolicy.isVisibleFinanceDue(b), isTrue);
    expect(b.paymentStatus, 'PARTIAL');
    await receipt(id, 0.40);
    final cleared = (await db.select(db.bills).get()).single;
    expect(cleared.paymentStatus, 'PAID');
    expect(cleared.dueAmount, 0);
  });

  test('unlinked advance cannot turn a short receipt into a paid sale',
      () async {
    final item = _goldRing();
    addTearDown(item.dispose);
    await expectLater(
        repository.finalizeSale(
            invoice: _invoice(item, cashPaid: 700, advancePaid: 300),
            customerId: customerId),
        throwsStateError);
    expect(await db.select(db.bills).get(), isEmpty);
    expect(await db.select(db.cashTransactions).get(), isEmpty);
  });

  test('advance can be used once', () async {
    final book = BookingAdvanceRepository(db: db);
    final order = await book.saveBookingDocument(
        customerId: customerId, lines: [_bookingLine(300)]);
    final item = _goldRing();
    addTearDown(item.dispose);
    final invoice = _invoice(item, cashPaid: 700, advancePaid: 300);
    Future<PosCheckoutCommitResult> convert() => repository.finalizeSale(
        invoice: invoice,
        customerId: customerId,
        sourceAdvanceOrderId: order.orderIds.single,
        sourceAdvanceOrderNo: order.bookingNo);
    final sale = await convert();
    final state = (await db.select(db.salesOrders).get()).single.status;
    await book.markConvertedToSale(
        orderId: order.orderIds.single, invoiceNumber: sale.invoiceNumber);
    await expectLater(convert(), throwsStateError);
    final bills = await db.select(db.bills).get();
    expect(bills.length, 1,
        reason: 'The same advance funded two bills. First state was $state.');
    expect(await db.customSelect(bookingChecks).get(), isEmpty);
    await expectLater(
        db.customStatement(
            "INSERT INTO bills(bill_no,source_advance_order_id,bill_date,created_at) VALUES ('RETRY', ?, 1,1)",
            [
              order.orderIds.single
            ]),
        throwsA(
            predicate((e) => e.toString().contains('Booking already linked'))));
    expect(state, 'DELIVERED',
        reason: 'Checkout must close the source booking atomically.');
  });

  test('failed checkout rolls back the booking claim', () async {
    final book = BookingAdvanceRepository(db: db);
    final order = await book.saveBookingDocument(
        customerId: customerId, lines: [_bookingLine(300)]);
    final item = _goldRing();
    addTearDown(item.dispose);
    final invoice = _invoice(item, cashPaid: 700, advancePaid: 300);
    await db.customStatement(
        "CREATE TRIGGER test_failure BEFORE INSERT ON bills BEGIN SELECT RAISE(ABORT, 'test failure'); END");
    await expectLater(
        repository.finalizeSale(
            invoice: invoice,
            customerId: customerId,
            sourceAdvanceOrderId: order.orderIds.single),
        throwsA(isA<Exception>()));
    expect((await db.select(db.salesOrders).get()).single.status, 'PENDING');
    expect(await db.select(db.bills).get(), isEmpty);
    expect((await db.select(db.cashTransactions).get()).single.amount, 300);
  });

  test('split booking ledger', () async {
    final bank = await db.into(db.bankAccounts).insert(
        BankAccountsCompanion.insert(
            accountName: 'Test bank', bankName: 'Audit', accountNumber: '001'));
    final book = BookingAdvanceRepository(db: db);
    await book.saveBookingDocument(
        customerId: customerId,
        lines: List.generate(5, (_) => _bookingLine(100)),
        cashReceived: 0.03,
        upiReceived: 499.97,
        upiBankAccountId: bank);
    final cash = (await db.select(db.cashTransactions).get())
        .fold<double>(0, (a, b) => a + b.amount);
    final upi = (await db.select(db.bankTransactions).get())
        .fold<double>(0, (a, b) => a + b.amount);
    expect(cash, closeTo(0.03, 0.0001));
    expect(upi, closeTo(499.97, 0.0001));
    expect(cash + upi, closeTo(500, 0.0001));
    expect(await db.customSelect(bookingChecks).get(), isEmpty);
    await db.customStatement(
        'UPDATE cash_transactions SET amount=amount+0.01 WHERE id=(SELECT MIN(id) FROM cash_transactions)');
    expect(await db.customSelect(bookingChecks).get(), hasLength(1));
  });

  Future<void> addUnit(int i) async {
    final status = stock.StockStatus.available.label;
    final itemId = await db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
            sku: 'G-$i',
            itemName: 'Test ring',
            category: 'Gold',
            subCategory: 'Retail',
            metalType: const drift.Value('Gold'),
            purity: const drift.Value('22KT'),
            grossWeight: const drift.Value(10),
            netWeight: const drift.Value(10),
            quantity: const drift.Value(1),
            status: drift.Value(status),
            isActive: const drift.Value(true)));
    await db.customStatement('''INSERT INTO stock_item_units
          (stock_item_id,unit_code,piece_no,metal_type,item_name,huid,gross_weight,net_weight,purity_percent,status,created_at)
          VALUES (?,?,1,'Gold','Test ring',?,10,10,91.67,?,?)''', [
      itemId,
      'G-$i-U001',
      'T${i.toString().padLeft(5, "0")}',
      status,
      DateTime(2026, 1, 1).millisecondsSinceEpoch + i
    ]);
  }

  test('concurrent transfer receipts post only once', () async {
    await addUnit(1);
    final transfers = StockTransferRepository(db);
    final units = await transfers.searchAvailableUnits();
    expect(units, hasLength(1));
    final created = await transfers.createTransfer(
        form: StockTransferForm(
            fromLocation: 'Main Showroom',
            toLocation: 'Vault',
            transferType: 'Vault Movement',
            carrierName: 'Staff',
            authorizedBy: 'Owner',
            expectedDate: DateTime.now(),
            notes: 'Audit transfer'),
        units: units);
    final transfer = (await transfers.loadRecentTransfers()).single;
    Future<void> receive() async {
      try {
        await transfers.receiveTransfer(
            transfer: transfer, receivedBy: 'Manager');
      } on StateError {/* A second receipt may be rejected. */}
    }

    await Future.wait([receive(), receive()]);
    final events = await db.customSelect(
        "SELECT movement_type FROM stock_movements WHERE source_number = ? ORDER BY id",
        variables: [drift.Variable.withString(created.transferNo)]).get();
    expect(events.map((e) => e.read<String>('movement_type')),
        ['TRANSFER_OUT', 'TRANSFER_IN']);
    expect(await db.customSelect(transferChecks).get(), isEmpty);
    await expectLater(
        db.customStatement(
            "UPDATE stock_movements SET movement_type='TRANSFER_IN' WHERE movement_type='TRANSFER_OUT'"),
        throwsA(predicate((e) =>
            e.toString().contains('Transfer movement already recorded'))));
    await db.customStatement(
        "UPDATE stock_movements SET net_weight_delta=net_weight_delta+0.001 WHERE movement_type='TRANSFER_IN'");
    expect(await db.customSelect(transferChecks).get(), hasLength(1));
  });

  test('exact HUID stays searchable when new units arrive', () async {
    final repository = PosStockLookupRepository(db: db);
    await db.transaction(() async {
      for (int i = 0; i < 301; i++) {
        await addUnit(i);
      }
    });
    final first = await repository.findExactByHuid(
        query: 'T00000', metal: pos.MetalType.gold);
    final next = await repository.findExactByHuid(
        query: 'T00001', metal: pos.MetalType.gold);
    expect(next, isNotNull);
    final suggestions = await repository.searchByHuid(
        query: 't00000', metal: pos.MetalType.gold);
    expect(suggestions.single.sku, 'G-0-U001');
    expect(
        await repository.findExactByHuid(
            query: 'g-0-u001', metal: pos.MetalType.gold),
        isNotNull);
    expect(first?.huid, 'T00000',
        reason: 'The oldest of 301 units must remain searchable.');
  });
}

BookingAdvanceLineDraft _bookingLine(double amount) => BookingAdvanceLineDraft(
    itemName: 'Test',
    metalType: 'GOLD',
    purity: '22KT',
    approxWeight: 10,
    bookingType: 'LOCKED',
    lockedRate: 100,
    deliveryDate: null,
    notes: null,
    advanceAmount: amount,
    rateOnDate: 100);

SaleItemModel _goldRing() => SaleItemModel(metal: pos.MetalType.gold)
  ..grossCtrl.text = '10'
  ..descCtrl.text = 'Test ring'
  ..rateCtrl.text = '100'
  ..pcsCtrl.text = '1'
  ..purityCtrl.text = '22KT'
  ..lessCtrl.text = '0'
  ..makingCtrl.text = '0';

PosInvoiceModel _invoice(SaleItemModel item,
    {required double cashPaid, double advancePaid = 0}) {
  final total = item.totalValue;
  expect(total, 1000);
  return PosInvoiceModel(
      invoiceNumber: 'ER-SI-26-001',
      invoiceDate: DateTime(2026, 6, 25),
      shopName: 'Test shop',
      shopAddress: '',
      shopPhone: '',
      shopGstin: '',
      billingMode: pos.BillingMode.retail,
      billType: pos.BillType.normal,
      customerName: 'Audit customer',
      customerMobile: '9000000000',
      customerCity: '',
      customerPan: '',
      customerGstin: '',
      saleItems: [item],
      tradeInItems: const [],
      tradeInMode: pos.TradeInAdjustMode.cashAdjust,
      grossAmount: total,
      taxableAmount: total,
      grandTotal: total,
      discountAmount: 0,
      totalMakingCharge: 0,
      totalTradeInDeduction: 0,
      cgst: 0,
      sgst: 0,
      totalGst: 0,
      cashPaid: cashPaid,
      advancePaid: advancePaid,
      cardPaid: 0,
      upiPaid: 0,
      balanceDue: total - cashPaid - advancePaid);
}
