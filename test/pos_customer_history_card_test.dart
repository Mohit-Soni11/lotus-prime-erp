import 'dart:io';

import 'package:flutter/material.dart';
import 'package:drift/native.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_customer_details_panel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'package:lotus_erp/models/customer/customer_profile/customer_profile_model.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/customer_history/pos_customer_history_card.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/customer_history/pos_advance_invoice_card.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/customer_history/pos_advance_invoice_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return Directory.systemTemp.path;
        }
        return null;
      },
    );
  });

  testWidgets('state code request is optional and resets with the bill',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final ctrl = PosBillingController(database: db, initializeWorkspace: false);
    addTearDown(() async {
      ctrl.dispose();
      await db.close();
    });
    ctrl.billType = BillType.gst;
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PosCustomerDetailsPanel(ctrl: ctrl))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    final toggle = find.byType(CheckboxListTile);
    expect(toggle, findsOneWidget);
    expect(ctrl.recipientDetailsRequested, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(ctrl.recipientDetailsRequested, isTrue);
    ctrl.clearEntirePOS(refreshInvoicePreview: false);
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    ctrl.billType = BillType.gst;
    expect(ctrl.recipientDetailsRequested, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('customer account card displays active booking advances',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PosBillingController(initializeWorkspace: false);
    addTearDown(controller.dispose);

    controller.customerHistory = CustomerProfileModel(
      id: 1,
      name: 'Reyansh Soni',
      mobile: '9304479436',
      type: 'Regular',
      createdAt: DateTime(2026, 9, 8),
      initials: 'RS',
      outstanding: 2500,
      dues: [
        CustomerDueModel(
          billId: 101,
          billNo: 'AJ-26-011',
          totalAmount: 12500,
          paidAmount: 10000,
          billDate: DateTime(2026, 9, 7),
        ),
      ],
      advanceOrders: [
        CustomerAdvanceOrderModel(
          id: 11,
          orderNo: 'AJ-BK-26-0008',
          itemName: 'Gold Ring',
          metalType: 'GOLD',
          purity: '22KT',
          approxWeight: 10,
          lockedRate: 6500,
          bookingType: 'LOCKED',
          status: AdvanceOrderStatus.pending,
          totalAdvancePaid: 12000,
          estimatedTotal: 65000,
          createdAt: DateTime(2026, 9, 8),
        ),
        CustomerAdvanceOrderModel(
          id: 12,
          orderNo: 'AJ-BK-26-0009',
          itemName: 'Silver Chain',
          metalType: 'SILVER',
          purity: '925',
          approxWeight: 35,
          lockedRate: 0,
          bookingType: 'OPEN',
          status: AdvanceOrderStatus.ready,
          totalAdvancePaid: 5000,
          estimatedTotal: 0,
          createdAt: DateTime(2026, 9, 9),
        ),
        CustomerAdvanceOrderModel(
          id: 13,
          orderNo: 'AJ-BK-26-0010',
          itemName: 'Gold Bangle',
          metalType: 'GOLD',
          purity: '22KT',
          approxWeight: 18,
          lockedRate: 7200,
          bookingType: 'LOCKED',
          status: AdvanceOrderStatus.pending,
          totalAdvancePaid: 18000,
          estimatedTotal: 129600,
          createdAt: DateTime(2026, 9, 10),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1220,
            child: PosCustomerHistoryCard(ctrl: controller),
          ),
        ),
      ),
    );

    expect(find.text('Booking Advance Invoices'), findsOneWidget);
    expect(find.text('AJ-BK-26-0008'), findsOneWidget);
    expect(find.text('AJ-BK-26-0009'), findsOneWidget);
    expect(find.text('AJ-BK-26-0010'), findsOneWidget);
    expect(find.text('3 invoices'), findsOneWidget);
    expect(find.text('1 invoice'), findsOneWidget);
    expect(find.text('Total Bookings'), findsOneWidget);
    expect(find.text('Total Advance'), findsOneWidget);
    expect(find.text('₹35,000.00'), findsOneWidget);
    expect(find.text('Conversion Ready'), findsNothing);
    expect(find.text('Rate Locked'), findsNWidgets(2));
    expect(find.text('Open Rate'), findsNWidgets(2));
    expect(find.text('At sale'), findsOneWidget);
    expect(find.text('₹6,500/g'), findsOneWidget);
    expect(find.text('₹12,000'), findsOneWidget);
    expect(find.text('View Booking'), findsNWidgets(3));
    expect(find.text('Use in Sale'), findsNWidgets(3));
    expect(
      tester.getSize(find.byType(PosAdvanceInvoiceCard).first).height,
      lessThan(250),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking card actions open PDF and sale conversion separately',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PosBillingController(initializeWorkspace: false);
    addTearDown(controller.dispose);
    final order = CustomerAdvanceOrderModel(
      id: 7,
      orderNo: 'AJ-BK-26-0007',
      itemName: 'Silver Payal',
      metalType: 'SILVER',
      purity: '925',
      approxWeight: 82,
      lockedRate: 82,
      bookingType: 'LOCKED',
      status: AdvanceOrderStatus.pending,
      totalAdvancePaid: 12000,
      estimatedTotal: 6724,
      createdAt: DateTime(2026, 11, 12),
    );
    var pdfOpens = 0;
    var saleLoads = 0;
    var saleCancels = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PosAdvanceInvoiceSection(
            controller: controller,
            orders: [order],
            onViewBooking: (_) async {
              pdfOpens++;
            },
            onUseInSale: (_) async {
              saleLoads++;
              controller.convertedAdvanceOrderId = order.id;
            },
            onCancelSaleDraft: (_) async {
              saleCancels++;
              controller.clearEntirePOS(
                  isHolding: false, refreshInvoicePreview: false);
            },
          ),
        ),
      ),
    ));

    expect(
      tester.getSize(find.byType(PosAdvanceInvoiceSection)).height,
      lessThan(390),
    );
    final bookingCard = tester.getSize(find.byType(PosAdvanceInvoiceCard));
    expect(bookingCard.width, 330);
    expect(bookingCard.height, greaterThan(200));
    expect(
      tester.getTopLeft(find.byType(PosAdvanceInvoiceCard)).dy,
      greaterThan(
        tester.getBottomRight(find.text('Booking Advance Invoices')).dy,
      ),
    );

    await tester.tap(find.text('View Booking'));
    await tester.pump();
    expect(pdfOpens, 1);
    expect(saleLoads, 0);

    await tester.tap(find.text('Use in Sale'));
    await tester.pump();
    expect(pdfOpens, 1);
    expect(saleLoads, 1);
    expect(find.text('Sale Draft Loaded'), findsOneWidget);
    expect(find.text('Use in Sale'), findsNothing);
    expect(find.text('Cancel Draft'), findsOneWidget);

    await tester.tap(find.text('Cancel Draft'));
    await tester.pump();
    expect(saleCancels, 1);
    expect(find.text('Use in Sale'), findsOneWidget);
    expect(find.text('Sale Draft Loaded'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking invoice cards remain usable at compact width',
      (tester) async {
    tester.view.physicalSize = const Size(320, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PosBillingController(initializeWorkspace: false);
    addTearDown(controller.dispose);
    final order = CustomerAdvanceOrderModel(
      id: 7,
      orderNo: 'AJ-BK-26-0007',
      itemName: 'Silver Payal',
      metalType: 'SILVER',
      purity: '925',
      approxWeight: 82,
      lockedRate: 0,
      bookingType: 'OPEN',
      status: AdvanceOrderStatus.pending,
      totalAdvancePaid: 12000,
      estimatedTotal: 0,
      createdAt: DateTime(2026, 11, 12),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PosAdvanceInvoiceSection(
            controller: controller,
            orders: [order],
            onViewBooking: (_) async {},
            onUseInSale: (_) async {},
          ),
        ),
      ),
    ));

    expect(find.text('Open Rate'), findsNWidgets(2));
    expect(find.text('View Booking'), findsOneWidget);
    expect(find.text('Use in Sale'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
