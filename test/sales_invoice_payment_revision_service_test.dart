import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/sales_pos/application/documents/sales_invoice_payment_revision_service.dart';
import 'package:lotus_erp/features/sales_pos/application/documents/sales_invoice_due_payment_date_repository.dart';
import 'package:lotus_erp/models/finance/due_collection_entry/due_collection_entry_model.dart';
import 'package:lotus_erp/repositories/finance/due_collection_entry_repository.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('later collection archives a paid revision and preserves issued PDF',
      () async {
    final root = await Directory.systemTemp.createTemp('sales_payment_pdf_');
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => root.path,
    );
    final archive = _CountingIssuedInvoiceArchive(
      directoryProvider: () async => root,
    );
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
      await AppDatabase().close();
      await root.delete(recursive: true);
    });

    final billId = await db.into(db.bills).insert(
          BillsCompanion.insert(
            billNo: 'AJ-26-099',
            customerName: const drift.Value('Test Customer'),
            mobile: const drift.Value('9999999999'),
            billType: const drift.Value('NORMAL'),
            totalAmount: const drift.Value(1000),
            finalAmount: const drift.Value(1000),
            paidAmount: const drift.Value(800),
            cashPaid: const drift.Value(800),
            dueAmount: const drift.Value(200),
            paymentStatus: const drift.Value('PARTIAL'),
          ),
        );
    await db.into(db.billItems).insert(
          BillItemsCompanion.insert(
            billId: billId,
            itemName: 'Gold ring',
            itemTotal: const drift.Value(1000),
            rate: const drift.Value(1000),
            grossWeight: const drift.Value(1),
            netWeight: const drift.Value(1),
            metalType: const drift.Value('GOLD'),
            purity: const drift.Value('22KT'),
          ),
        );
    final original = await (pw.Document()
          ..addPage(pw.Page(build: (_) => pw.Text('Original invoice'))))
        .save();
    await archive.saveIfAbsent(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
      original,
    );
    await archive.saveMetadata(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
      {
        'templateId': 'lotus-classic',
        'format': 'a4',
        'paidAmount': 800,
        'dueAmount': 200,
      },
    );

    final result = await DueCollectionEntryRepository(
      db: db,
      issuedInvoiceArchive: archive,
    ).saveCollection(
      billId: billId,
      amount: 200,
      discountAmount: 0,
      mode: DueCollectionPaymentMode.cash,
      bankAccountId: null,
      nextPromiseDate: null,
      notes: 'Paid in full',
    );
    expect(result.success, isTrue);
    expect(result.message, isNot(contains('pending')));
    final recordedPaymentDate = await SalesInvoiceDuePaymentDateRepository(db)
        .latestForBill('AJ-26-099');
    expect(recordedPaymentDate, isNotNull);
    final service = SalesInvoicePaymentRevisionService(
      database: db,
      archive: archive,
    );
    final revised = await archive.read(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
    );
    expect(revised, isNotNull);
    expect(revised, isNot(orderedEquals(original)));
    final metadata = await archive.readMetadata(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
    );
    expect(metadata, containsPair('dueAmount', 0));
    expect(
        metadata,
        containsPair(
            'lastDuePaymentAt', recordedPaymentDate!.toIso8601String()));
    expect(metadata, containsPair('paymentRevisionVersion', 3));
    final readsBeforeNoChange = archive.readCount;
    expect(await service.synchronize(billId, 'AJ-26-099'), isFalse);
    expect(archive.readCount, readsBeforeNoChange);

    await archive.saveMetadata(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
      {
        ...metadata!,
        'pdfFormatVersion': 18,
        'recipientDetailsRequested': true,
        'customerAddress': 'Ring Road, Patna, Bihar'
      },
    );
    expect(await service.synchronize(billId, 'AJ-26-099'), isTrue);
    expect(
        await archive.readMetadata(
            IssuedInvoiceKind.sales, billId, 'AJ-26-099'),
        allOf(containsPair('customerAddress', 'Ring Road, Patna, Bihar'),
            containsPair('recipientDetailsRequested', true)));
    expect(await service.synchronize(billId, 'AJ-26-099'), isFalse);

    await archive.saveMetadata(
      IssuedInvoiceKind.sales,
      billId,
      'AJ-26-099',
      {
        'templateId': 'lotus-classic',
        'format': 'a4',
        'paidAmount': 1000,
        'dueAmount': 0,
      },
    );
    expect(await service.synchronize(billId, 'AJ-26-099'), isTrue);
    expect(await service.synchronize(billId, 'AJ-26-099'), isFalse);

    final formatBillId = await db.into(db.bills).insert(
          BillsCompanion.insert(
            billNo: 'AJ-26-097',
            customerName: const drift.Value('Test Customer'),
            billType: const drift.Value('NORMAL'),
            totalAmount: const drift.Value(1000),
            finalAmount: const drift.Value(1000),
            paidAmount: const drift.Value(1000),
            cashPaid: const drift.Value(1000),
            dueAmount: const drift.Value(0),
            paymentStatus: const drift.Value('PAID'),
          ),
        );
    await db.into(db.billItems).insert(
          BillItemsCompanion.insert(
            billId: formatBillId,
            itemName: 'Gold ring',
            itemTotal: const drift.Value(1000),
            rate: const drift.Value(1000),
            netWeight: const drift.Value(1),
          ),
        );
    await archive.saveIfAbsent(
      IssuedInvoiceKind.sales,
      formatBillId,
      'AJ-26-097',
      original,
    );
    await archive.saveMetadata(
      IssuedInvoiceKind.sales,
      formatBillId,
      'AJ-26-097',
      {
        'templateId': 'lotus-classic',
        'format': 'a4',
        'paidAmount': 1000,
        'dueAmount': 0,
        'paymentRevisionVersion': 3,
      },
    );
    expect(await service.synchronize(formatBillId, 'AJ-26-097'), isTrue);
    expect(await service.synchronize(formatBillId, 'AJ-26-097'), isFalse);
    final formatMetadata = await archive.readMetadata(
      IssuedInvoiceKind.sales,
      formatBillId,
      'AJ-26-097',
    );
    expect(formatMetadata, containsPair('pdfFormatVersion', 24));

    final legacyBillId = await db.into(db.bills).insert(
          BillsCompanion.insert(
            billNo: 'AJ-26-098',
            customerName: const drift.Value('Test Customer'),
            billType: const drift.Value('NORMAL'),
            totalAmount: const drift.Value(1000),
            finalAmount: const drift.Value(1000),
            paidAmount: const drift.Value(1000),
            cashPaid: const drift.Value(800),
            dueAmount: const drift.Value(0),
            paymentStatus: const drift.Value('PAID'),
          ),
        );
    await db.into(db.billItems).insert(
          BillItemsCompanion.insert(
            billId: legacyBillId,
            itemName: 'Gold ring',
            itemTotal: const drift.Value(1000),
            rate: const drift.Value(1000),
            netWeight: const drift.Value(1),
          ),
        );
    await archive.saveIfAbsent(
      IssuedInvoiceKind.sales,
      legacyBillId,
      'AJ-26-098',
      original,
    );
    expect(await service.synchronize(legacyBillId, 'AJ-26-098'), isTrue);
    expect(await service.synchronize(legacyBillId, 'AJ-26-098'), isFalse);
  });
}

class _CountingIssuedInvoiceArchive extends IssuedInvoiceArchive {
  _CountingIssuedInvoiceArchive({required super.directoryProvider});

  int readCount = 0;

  @override
  Future<Uint8List?> read(
    IssuedInvoiceKind kind,
    int recordId,
    String documentNumber,
  ) {
    readCount++;
    return super.read(kind, recordId, documentNumber);
  }
}
