import 'package:lotus_erp/features/stock/shared/data/repositories/inventory_grade_repository.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/stock_transfer_repository.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_transfer/stock_transfer_models.dart';
import 'package:lotus_erp/models/customer/customer_enums/customer_list_enums.dart'
    show CustomerType;
import 'package:lotus_erp/models/customer/customer_list/customer_list_ui_model.dart'
    show CustomerListItemModel;
import 'package:drift/drift.dart' show OrderingTerm, QueryRow, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_lot_sale_reconciliation_service.dart';

import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    as stock;
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart'
    as pos;
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';
import 'package:lotus_erp/repositories/sales_orders/pos/pos_checkout_repository.dart';

import 'package:lotus_erp/features/sales/return_reversal/data/repositories/return_reversal_drift_repository.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_operation_type.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_process.dart';

import 'package:lotus_erp/logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'package:lotus_erp/features/sales_pos/domain/use_cases/validate_pos_invoice_readiness.dart';

void main() {
  late AppDatabase db;
  late PurchaseEntryRepository purchaseRepository;
  late PosCheckoutRepository posRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    purchaseRepository = PurchaseEntryRepository(db: db);
    posRepository = PosCheckoutRepository(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<StockItem> seed({int qty = 10, double weight = 100}) async {
    final saved = await purchaseRepository.savePurchase(_silverDraft(
        voucherNo: 'SS-AUD-0001',
        description: 'Silver Payal',
        quantity: qty,
        grossWeight: weight,
        lessWeight: 0,
        netWeight: weight,
        purity: 60,
        fineWeight: weight * .6,
        wastageFineWeight: 0,
        valuationFineWeight: weight * .6,
        lineAmount: weight * 132.9,
        quantityMode: 'PIECES'));
    if (saved == null) {
      throw StateError(purchaseRepository.lastErrorMessage ?? 'fail');
    }
    return _stockByVoucher(db, 'SS-AUD-0001');
  }

  test('unsold 10 piece stock transfer', () async {
    final s = await seed();
    final r = StockTransferRepository(db);
    final unit = (await r.searchAvailableUnits()).single;
    final form = StockTransferForm(
        fromLocation: unit.currentLocation,
        toLocation: 'Temp Vault',
        transferType: 'Vault Movement',
        carrierName: 'Staff',
        authorizedBy: 'Owner',
        expectedDate: DateTime.now(),
        notes: 'audit');
    await r.createTransfer(form: form, units: [unit]);
    final transfer = (await r.loadRecentTransfers()).single;
    await r.receiveTransfer(transfer: transfer, receivedBy: 'Vault Staff');
    await StockLotSaleReconciliationService(db).reconcile();
    final end = await _stockById(db, s.id);
    final sum = (await InventoryGradeRepository(db)
            .summaries(stock.StockCategory.silver))
        .single;
    expect(sum.soldPieces, 0);
    expect(sum.availablePieces, 10);
    expect(sum.netWeight, 100);
    expect(end.quantity, 10);
  });
  test('new customer, manual advance', () async {
    final s = await seed();
    final unit = await _singleStockUnit(db, s.id);
    final item = _silverSaleItem(
        stockItemId: s.id,
        stockUnitId: unit.read<int>('id'),
        sku: unit.read<String>('unit_code'),
        description: 'Silver Payal',
        pieces: 1,
        grossWeight: 10,
        purity: '',
        rate: 100);
    final ctrl = PosBillingController(database: db, initializeWorkspace: false);
    addTearDown(ctrl.dispose);
    final id = await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'Test', mobile: '9999999999'));
    ctrl.selectedCustomer = CustomerListItemModel(
        id: id,
        name: 'Test',
        mobile: '9999999999',
        city: '',
        state: '',
        type: CustomerType.standard,
        billCount: 0,
        createdAt: DateTime.now(),
        initials: 'T');
    ctrl.saleItems.add(item);
    ctrl.cashCtrl.text = '700';
    ctrl.advCtrl.text = '300';
    expect(ctrl.validateInvoiceReadiness(), contains('booking'));
    expect(ctrl.advancePaidAmount, 0);
    expect(ctrl.balanceDue, 300);
  });

  for (final c in [(2, 20.0), (1, 120.0), (10, 10.0), (1, 10.0)]) {
    test('lot sale and return $c', () async {
      final s = await seed();
      final unit = await _singleStockUnit(db, s.id);
      final item = _silverSaleItem(
          stockItemId: s.id,
          stockUnitId: unit.read<int>('id'),
          sku: unit.read<String>('unit_code'),
          description: 'Silver Payal',
          pieces: c.$1,
          grossWeight: c.$2,
          purity: '',
          rate: 165);
      final ctrl =
          PosBillingController(database: db, initializeWorkspace: false);
      addTearDown(ctrl.dispose);
      ctrl.saleItems.add(item);
      ctrl.cashCtrl.text = item.totalValue.toString();
      final ready = ctrl.validateInvoiceReadiness();
      final link = await ctrl.validateStockLinkReadiness();
      final customerId = await db.into(db.customers).insert(
          CustomersCompanion.insert(
              name: 'Test Customer', mobile: '9999999999'));
      expect(ready, isNull);
      expect(link, isNull);
      if (c.$2 == 120 || c.$1 == 10) {
        await expectLater(
            posRepository.finalizeSale(
                invoice: _invoice(
                    invoiceNumber: 'INV-AUD-0001',
                    saleItems: [item],
                    cashPaid: item.totalValue),
                customerId: customerId),
            throwsStateError);
        expect(await db.select(db.bills).get(), isEmpty);
        expect((await _stockById(db, s.id)).netWeight, 100);
        return;
      }
      await posRepository.finalizeSale(
          invoice: _invoice(
              invoiceNumber: 'INV-AUD-0001',
              saleItems: [item],
              cashPaid: item.totalValue),
          customerId: customerId);
      final bill = await db.select(db.bills).getSingle();
      final line = await db.select(db.billItems).getSingle();
      final after = await _stockById(db, s.id);
      final mv = (await _movementsFor(db, s.id)).last;
      expect(line.netWeight, c.$2);
      expect(mv.fineWeightDelta, closeTo(-c.$2 * .6, .0001));
      expect(after.quantity, 10 - c.$1);
      await StockLotSaleReconciliationService(db).reconcile();
      final transfers = StockTransferRepository(db);
      final available = await transfers.searchAvailableUnits();
      StockTransferForm route(String origin) => StockTransferForm(
          fromLocation: origin,
          toLocation: 'Vault',
          transferType: 'Vault Movement',
          carrierName: 'Staff',
          authorizedBy: 'Owner',
          expectedDate: DateTime.now(),
          notes: '');
      await expectLater(
          transfers.createTransfer(form: route('Wrong'), units: available),
          throwsStateError);
      final moved = await transfers.createTransfer(
          form: route('Main Showroom'), units: available);
      expect(moved.unitCount, after.quantity);
      await StockLotSaleReconciliationService(db).reconcile();
      expect(await transfers.searchAvailableUnits(), isEmpty);
      final inTransit = (await InventoryGradeRepository(db)
              .summaries(stock.StockCategory.silver))
          .single;
      expect(inTransit.availablePieces, 0);
      expect(inTransit.soldPieces, c.$1);
      final rr = ReturnReversalDriftRepository(db);
      await db.ensureReturnReversalSchema();
      final doc = await rr.findSourceDocumentByNumber(bill.billNo);
      final request = ReturnReversalProcessRequest(
          operationType: ReturnReversalOperationType.salesReturn,
          sourceDocument: doc!,
          lines: [
            ReturnReversalProcessLineInput(
                sourceLineNo: 1,
                receivedNetWeight: c.$2,
                huidMatched: true,
                unitMatched: true,
                includeMakingCharge: true,
                stockDisposition: ReturnReversalStockDisposition.addToStock)
          ]);

      final blocked = throwsA(isA<StateError>()
          .having((e) => e.message, 'message', contains('in transit')));
      await expectLater(rr.processReturn(request), blocked);
      await expectLater(
          posRepository.updateSale(
              billId: bill.id,
              invoice: _invoice(
                  invoiceNumber: bill.billNo,
                  saleItems: [item],
                  cashPaid: item.totalValue),
              customerId: customerId),
          blocked);
      expect(await transfers.searchAvailableUnits(), isEmpty);
      expect((await transfers.loadSummary()).inTransitUnits, after.quantity);
      expect((await db.select(db.bills).getSingle()).finalAmount,
          bill.finalAmount);
      final record = (await transfers.loadRecentTransfers()).single;
      if (c.$1 == 2) {
        await transfers.cancelTransfer(
            transfer: record, reason: 'Wrong destination');
      } else {
        await transfers.receiveTransfer(
            transfer: record, receivedBy: 'Manager');
      }
      expect((await _stockById(db, s.id)).quantity, after.quantity);
      final movements = await _movementsFor(db, s.id);
      expect(movements.last.quantityDelta, after.quantity);
      expect(movements[movements.length - 2].quantityDelta, -after.quantity);
      final result = await rr.processReturn(request);
      final end = await _stockById(db, s.id);
      final last = (await _movementsFor(db, s.id)).last;
      final unitEnd = await _singleStockUnit(db, s.id);
      expect(result.status, 'POSTED');
      expect(last.quantityDelta, c.$1);
      expect(last.fineWeightDelta, closeTo(c.$2 * .6, .0001));
      expect(end.quantity, 10);
      expect(end.netWeight, 100);
      expect(unitEnd.read<double>('actual_fine_weight'), closeTo(60, .0001));
      await StockLotSaleReconciliationService(db).reconcile();
      expect((await _stockById(db, s.id)).netWeight, 100);
    });
  }
  test('zero qty purchase', () async {
    await expectLater(seed(qty: 0), throwsStateError);
    expect(await db.select(db.stockItems).get(), isEmpty);
  });
  test('silver tunch and exchange', () async {
    for (final purity in ['700', '750', '70.00%', '35', '925', '']) {
      final i = SaleItemModel(metal: pos.MetalType.silver)
        ..grossCtrl.text = '50'
        ..purityCtrl.text = purity;
      final t = TradeInItemModel(metal: pos.MetalType.silver)
        ..grossCtrl.text = '50'
        ..rateCtrl.text = '40'
        ..purityCtrl.text = purity;
      final error = const PosInvoiceReadinessValidator().validate(
          PosInvoiceReadinessInput(
              saleItems: [],
              tradeInItems: [t],
              billingMode: pos.BillingMode.retail,
              finalPayableAmount: 0,
              hasChangeReturn: false,
              hasConfirmedChangeReturn: false,
              changeReturnMethod: null,
              balanceDue: 0,
              hasSelectedCustomer: true,
              hasPromiseDate: true,
              cashInput: 0,
              upiInput: 0,
              cardInput: 0,
              advanceInput: 0));
      expect(
          i.fineWt,
          {
            '700': 35,
            '750': 37.5,
            '70.00%': 35,
            '35': 17.5,
            '925': 46.25,
            '': 0
          }[purity]);
      if (purity != '70.00%') {
        expect(error, isNull);
        expect(t.fineWt, lessThanOrEqualTo(t.netWt));
      }
      i.dispose();
      t.dispose();
    }
  });
  for (final mode in ['wholesale', 'switch', 'round']) {
    test('tax allocation $mode', () async {
      final ctrl =
          PosBillingController(database: db, initializeWorkspace: false);
      addTearDown(ctrl.dispose);
      final cid = await db.into(db.customers).insert(CustomersCompanion.insert(
          name: 'Test Customer', mobile: '9999999999'));
      ctrl.selectedCustomer = CustomerListItemModel(
          id: cid,
          name: 'Test Customer',
          mobile: '9999999999',
          city: 'Patna',
          state: 'Bihar',
          type: CustomerType.standard,
          billCount: 0,
          createdAt: DateTime.now(),
          initials: 'TC');
      ctrl.gstCtrl.text = '10ABCDE1234F1Z5';
      ctrl.billingMode =
          mode == 'round' ? pos.BillingMode.retail : pos.BillingMode.wholesale;
      ctrl.billType = pos.BillType.gst;
      ctrl.silverBhawCtrl.text = '150000';
      for (int j = 0; j < (mode == 'round' ? 3 : 1); j++) {
        final item = SaleItemModel(metal: pos.MetalType.silver)
          ..grossCtrl.text = mode == 'round' ? '1' : '50'
          ..purityCtrl.text = mode == 'round'
              ? '925'
              : mode == 'switch'
                  ? ''
                  : '925'
          ..rateCtrl.text = mode == 'round' ? '100.20' : '165'
          ..descCtrl.text = 'Chain';
        if (mode != 'round') {
          final s = await seed();
          final unit = await _singleStockUnit(db, s.id);
          item.attachStockReference(
              stockItemId: s.id,
              stockUnitId: unit.read<int>('id'),
              sku: unit.read<String>('unit_code'));
        }
        ctrl.saleItems.add(item);
      }
      ctrl.cashCtrl.text = ctrl.finalPayableAmount.toStringAsFixed(2);
      final invoice = _invoice(
              invoiceNumber: 'TEST-GST',
              saleItems: ctrl.saleItems,
              cashPaid: ctrl.finalPayableAmount)
          .copyWith(
              customerGstin: ctrl.gstCtrl.text,
              metalPaymentAllocations: ctrl.metalPaymentAllocations,
              billingMode: ctrl.billingMode,
              billType: ctrl.billType,
              gstPricingMode: ctrl.gstPricingMode,
              grossAmount: ctrl.grossAmount,
              taxableAmount: ctrl.taxableAmount,
              totalGst: ctrl.totalGst,
              cgst: ctrl.cgst,
              sgst: ctrl.sgst,
              grandTotal: ctrl.grandTotal,
              roundOffAmount: ctrl.roundOffAmount);
      if (mode == 'switch') {
        expect(ctrl.validateInvoiceReadiness(), isNotNull);
        await expectLater(
            posRepository.finalizeSale(invoice: invoice, customerId: cid),
            throwsStateError);
        expect((await db.select(db.stockItems).getSingle()).netWeight, 100);
        return;
      }
      expect(ctrl.validateInvoiceReadiness(), isNull);
      await posRepository.finalizeSale(invoice: invoice, customerId: cid);
      final h = await db
          .customSelect(
              'select total_amount, taxable_amount, gst_amount,final_amount from bills')
          .getSingle();
      final l = await db
          .customSelect(
              'select sum(item_total) as gross,sum(taxable_amount_snapshot) as taxable,sum(gst_amount_snapshot) as tax,sum(invoice_value_snapshot) as total from bill_items')
          .getSingle();
      expect(l.read<double>('gross'),
          closeTo(h.read<double>('total_amount'), .001));
      expect(l.read<double>('taxable'),
          closeTo(h.read<double>('taxable_amount'), .001));
      expect(
          l.read<double>('tax'), closeTo(h.read<double>('gst_amount'), .001));
      expect(l.read<double>('total'),
          closeTo(h.read<double>('final_amount'), .001));
    });
  }
  test('two individually tagged sale units return together', () async {
    final huidPurchase = await purchaseRepository.savePurchase(_silverDraft(
        voucherNo: 'SS-TAG-1',
        description: 'Silver Chain',
        quantity: 2,
        grossWeight: 12,
        lessWeight: 0,
        netWeight: 12,
        purity: 92.5,
        fineWeight: 11.1,
        wastageFineWeight: 0.6,
        valuationFineWeight: 11.7,
        lineAmount: 2588.2,
        huids: const ['SV1234', 'SV5678'],
        stockTrackingMode: PurchaseStockTrackingMode.unit,
        quantityMode: 'PIECES',
        unitLines: const [
          PurchaseVoucherUnitDraft(
              huid: 'SV1234',
              grossWeight: 5.4,
              lessWeight: 0,
              netWeight: 5.4,
              fineWeight: 4.995,
              wastageFineWeight: 0.270,
              valuationFineWeight: 5.265,
              lineAmount: 1165),
          PurchaseVoucherUnitDraft(
              huid: 'SV5678',
              grossWeight: 6.6,
              lessWeight: 0,
              netWeight: 6.6,
              fineWeight: 6.105,
              wastageFineWeight: 0.330,
              valuationFineWeight: 6.435,
              lineAmount: 1423.2),
        ]));
    expect(huidPurchase, isNotNull);
    final s = await _stockByVoucher(db, 'SS-TAG-1');
    final unit = (await _stockUnits(db, s.id)).first;
    final item = _silverSaleItem(
        stockItemId: s.id,
        stockUnitId: unit.read<int>('id'),
        sku: unit.read<String>('unit_code'),
        description: 'Silver Chain',
        pieces: 2,
        grossWeight: 12,
        purity: '',
        rate: 250);
    item.setHuidValues(['SV1234', 'SV5678']);
    item.attachStockReference(
        stockItemId: s.id,
        stockUnitId: unit.read<int>('id'),
        sku: unit.read<String>('unit_code'));
    final cid = await db.into(db.customers).insert(
        CustomersCompanion.insert(name: 'Test Customer', mobile: '9999999999'));
    await posRepository.finalizeSale(
        invoice: _invoice(
            invoiceNumber: 'INV-AUD-0003',
            saleItems: [item],
            cashPaid: item.totalValue),
        customerId: cid);
    final bill = await db.select(db.bills).getSingle();
    final sold = await _stockUnits(db, s.id);
    final rr = ReturnReversalDriftRepository(db);
    await db.ensureReturnReversalSchema();
    final doc = await rr.findSourceDocumentByNumber(bill.billNo);
    final result = await rr.processReturn(ReturnReversalProcessRequest(
        operationType: ReturnReversalOperationType.salesReturn,
        sourceDocument: doc!,
        lines: const [
          ReturnReversalProcessLineInput(
              sourceLineNo: 1,
              receivedNetWeight: 12,
              huidMatched: true,
              unitMatched: true,
              includeMakingCharge: true,
              stockDisposition: ReturnReversalStockDisposition.addToStock)
        ]));
    final end = await _stockById(db, s.id);
    final units = await _stockUnits(db, s.id);
    expect(result.status, 'POSTED');
    expect(sold.every((u) => u.read<String>('status') == 'Sold'), isTrue);
    expect(end.quantity, 2);
    expect(units.every((u) => u.read<String>('status') == 'Available'), isTrue);
  });
  for (final pu in ['', '35', '925']) {
    test('exchange through invoice validation $pu', () async {
      final ctrl =
          PosBillingController(database: db, initializeWorkspace: false);
      addTearDown(ctrl.dispose);
      final i = SaleItemModel(metal: pos.MetalType.gold)
        ..grossCtrl.text = '2'
        ..purityCtrl.text = '22KT'
        ..rateCtrl.text = '12000'
        ..descCtrl.text = 'Ring';
      final t = TradeInItemModel(metal: pos.MetalType.silver)
        ..grossCtrl.text = '50'
        ..rateCtrl.text = '40'
        ..purityCtrl.text = pu;
      ctrl.saleItems.add(i);
      ctrl.tradeInItems.add(t);
      ctrl.cashCtrl.text = ctrl.finalPayableAmount.toStringAsFixed(2);
      final err = ctrl.validateInvoiceReadiness();
      expect(err, isNull);
      expect(t.totalValue, {'': 2000, '35': 700, '925': 1850}[pu]);
    });
  }
}

Future<StockItem> _stockById(AppDatabase db, int id) {
  return (db.select(db.stockItems)..where((tbl) => tbl.id.equals(id)))
      .getSingle();
}

Future<StockItem> _stockByVoucher(AppDatabase db, String voucherNo) async {
  final row = await db.customSelect(
    '''
    SELECT u.stock_item_id AS id
    FROM stock_item_units u
    INNER JOIN purchase_vouchers pv ON pv.id = u.purchase_voucher_id
    WHERE pv.voucher_no = ?
    ORDER BY u.id ASC
    LIMIT 1
    ''',
    variables: [Variable<String>(voucherNo)],
  ).getSingle();
  return _stockById(db, row.read<int>('id'));
}

Future<QueryRow> _singleStockUnit(AppDatabase db, int stockItemId) {
  return db.customSelect(
    '''
    SELECT *
    FROM stock_item_units
    WHERE stock_item_id = ?
    ORDER BY piece_no ASC
    LIMIT 1
    ''',
    variables: [Variable<int>(stockItemId)],
  ).getSingle();
}

Future<List<QueryRow>> _stockUnits(AppDatabase db, int stockItemId) {
  return db.customSelect(
    '''
    SELECT *
    FROM stock_item_units
    WHERE stock_item_id = ?
    ORDER BY piece_no ASC
    ''',
    variables: [Variable<int>(stockItemId)],
  ).get();
}

Future<List<StockMovement>> _movementsFor(AppDatabase db, int stockItemId) {
  return (db.select(db.stockMovements)
        ..where((tbl) => tbl.stockItemId.equals(stockItemId))
        ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
      .get();
}

SaleItemModel _silverSaleItem({
  required int stockItemId,
  required String sku,
  required String description,
  required int pieces,
  required double grossWeight,
  required String purity,
  required double rate,
  int? stockUnitId,
}) {
  final item = SaleItemModel(metal: pos.MetalType.silver);
  item.descCtrl.text = description;
  item.pcsCtrl.text = pieces.toString();
  item.huidCtrl.text = sku;
  item.purityCtrl.text = purity;
  item.grossCtrl.text = _formatNumber(grossWeight);
  item.lessCtrl.text = '0';
  item.rateCtrl.text = _formatNumber(rate);
  item.makingCtrl.text = '0';
  item.attachStockReference(
    stockItemId: stockItemId,
    stockUnitId: stockUnitId,
    sku: sku,
  );
  return item;
}

PosInvoiceModel _invoice({
  required String invoiceNumber,
  required List<SaleItemModel> saleItems,
  required double cashPaid,
}) {
  final grossAmount =
      saleItems.fold<double>(0, (sum, item) => sum + item.totalValue);
  return PosInvoiceModel(
    invoiceNumber: invoiceNumber,
    invoiceDate: DateTime.now(),
    billType: pos.BillType.normal,
    billingMode: pos.BillingMode.retail,
    shopName: 'Lotus Jewellers',
    shopAddress: 'Patna',
    shopPhone: '9000000000',
    shopGstin: '',
    customerName: 'Walk-in Customer',
    customerMobile: '',
    customerCity: 'Patna',
    customerPan: '',
    customerGstin: '',
    tradeInMode: pos.TradeInAdjustMode.cashAdjust,
    saleItems: saleItems,
    tradeInItems: const [],
    grossAmount: grossAmount,
    discountAmount: 0,
    taxableAmount: grossAmount,
    cgst: 0,
    sgst: 0,
    totalGst: 0,
    totalTradeInDeduction: 0,
    grandTotal: grossAmount,
    cashPaid: cashPaid,
    upiPaid: 0,
    cardPaid: 0,
    advancePaid: 0,
    balanceDue: 0,
    totalMakingCharge: 0,
  );
}

PurchaseVoucherDraft _silverDraft({
  required String voucherNo,
  required String description,
  required int quantity,
  required double grossWeight,
  required double lessWeight,
  required double netWeight,
  required double purity,
  required double fineWeight,
  required double wastageFineWeight,
  required double valuationFineWeight,
  required double lineAmount,
  List<String> huids = const [],
  PurchaseStockTrackingMode stockTrackingMode = PurchaseStockTrackingMode.lot,
  String quantityMode = 'PIECES',
  int packetCount = 0,
  int piecesPerPacket = 1,
  List<PurchaseVoucherUnitDraft> unitLines = const [],
}) {
  return PurchaseVoucherDraft(
    sequenceNo: 1,
    voucherNo: voucherNo,
    source: PurchaseSource.fromSupplier,
    taxType: PurchaseTaxType.normal,
    discountType: PurchaseDiscountType.flatAmount,
    discountValue: 0,
    discountAmount: 0,
    grossAmount: lineAmount,
    taxableAmount: lineAmount,
    gstAmount: 0,
    cgstAmount: 0,
    sgstAmount: 0,
    grandTotal: lineAmount,
    cashPaid: lineAmount,
    upiPaid: 0,
    bankPaid: 0,
    cardPaid: 0,
    totalPaid: lineAmount,
    balanceDue: 0,
    ratePerKg: 221500,
    metalPaidGrossWeight: 0,
    metalPaidPurity: 0,
    metalPaidFine: 0,
    metalPaidValue: 0,
    party: const PurchaseVoucherPartyDraft(
      supplierId: null,
      name: 'Lotus Silver Supplier',
    ),
    items: [
      PurchaseVoucherItemDraft(
        metal: PurchaseMetalType.silver,
        description: description,
        companyLabel: 'RAJ',
        segmentLabel: 'Ladies',
        quantity: quantity,
        grossWeight: grossWeight,
        lessWeight: lessWeight,
        netWeight: netWeight,
        purity: purity,
        fineWeight: fineWeight,
        wastageFineWeight: wastageFineWeight,
        valuationFineWeight: valuationFineWeight,
        rate: 221.5,
        lineAmount: lineAmount,
        subCategory: 'Payal',
        huids: huids,
        hsnCode: '7113',
        labourCharge: 0,
        labourType: stock.MakingChargesType.flat,
        purityLabel: '${purity.toStringAsFixed(2)}%',
        effectiveRatePerGram: 221.5,
        gstRate: 0,
        quantityMode: quantityMode,
        packetCount: packetCount,
        piecesPerPacket: piecesPerPacket,
        weightsAreLineTotals: true,
        stockTrackingMode: stockTrackingMode,
        unitLines: unitLines,
      ),
    ],
  );
}

String _formatNumber(double value) {
  if (value == value.roundToDouble()) {
    return value.toStringAsFixed(0);
  }
  return value.toString();
}
