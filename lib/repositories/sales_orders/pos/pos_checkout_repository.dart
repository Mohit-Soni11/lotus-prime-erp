import 'sales_payment_guard.dart';
import 'package:lotus_erp/database/db/schema/invoice_series_sql.dart';
import 'package:drift/drift.dart';
import 'package:lotus_erp/core/domain/money.dart';
import 'pos_metal_settlement_repository.dart';
import 'sales_bill_edit_audit.dart';
import 'package:lotus_erp/repositories/reports/day_book_bill_issue_snapshot_repository.dart';

import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/transactions/data/finance_transaction_numbering.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/pos_item_unit_profile.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/sales_invoice_tax_policy.dart';
import '../../../features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import '../../../features/sales_pos/domain/services/pos_money_math.dart';
import '../../../features/sales_pos/domain/services/pos_number_formatter.dart';
import '../../../features/sales_pos/domain/services/pos_number_parser.dart';
import '../../../models/finance/bank_book/bank_book_enums.dart' as bank_book;
import '../../../models/finance/cash_book/cash_book_enums.dart' as cash_book;
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart'
    as stock;
part 'checkout/checkout_payments.dart';
part 'checkout/payment_reversals.dart';
part 'checkout/payment_ledger.dart';
part 'checkout/checkout_stock.dart';
part 'checkout/stock_unit_movements.dart';
part 'checkout/stock_lot_reconciliation.dart';
part 'checkout/stock_lot_movements.dart';
part 'checkout/stock_movement_snapshots.dart';
part 'checkout/stock_lot_models.dart';
part 'checkout/invoice_series.dart';
part 'checkout/invoice_amounts.dart';
part 'checkout/invoice_mapping.dart';
part 'checkout/invoice_posting.dart';

class PosCheckoutCommitResult {
  final int billId;
  final String invoiceNumber;
  final int invoiceSequence;

  const PosCheckoutCommitResult({
    required this.billId,
    required this.invoiceNumber,
    required this.invoiceSequence,
  });
}

class PosEditableBill {
  const PosEditableBill({
    required this.bill,
    required this.items,
    required this.tradeInItems,
    required this.metalAllocations,
    this.laterReceipts = 0,
  });

  final double laterReceipts;
  final Bill bill;
  final List<BillItem> items;
  final List<BillTradeInItem> tradeInItems;
  final List<PosInvoiceMetalPaymentAllocation> metalAllocations;
}

class PosCheckoutRepository {
  final AppDatabase _db;
  late final _payments = _CheckoutPayments(_db);
  late final _stock = _CheckoutStock(_db);
  late final _series = _CheckoutInvoiceSeries(_db);
  late final PosMetalSettlementRepository _metalSettlements;
  late final SalesBillEditAudit _billEditAudit;

  PosCheckoutRepository({AppDatabase? db}) : _db = db ?? AppDatabase() {
    _metalSettlements = PosMetalSettlementRepository(_db);
    _billEditAudit = SalesBillEditAudit(_db);
  }

  Future<int> fetchNextInvoiceSequence({
    required String shopInitials,
    required String financialYear,
    required BillType billType,
  }) async {
    final resolved = await _series._resolveInvoiceNumber(
      shopInitials: shopInitials,
      financialYear: financialYear,
      billType: billType,
    );
    return resolved.sequence;
  }

  Future<PosCheckoutCommitResult> finalizeSale({
    required PosInvoiceModel invoice,
    required int? customerId,
    int? sourceAdvanceOrderId,
    String? sourceAdvanceOrderNo,
  }) async {
    await _db.ensureSalesCustomerMetalSettlementSchema();
    await _metalSettlements.ensureSchema();
    return _db.transaction(() async {
      final resolved = await _series._resolveInvoiceNumber(
        shopInitials: _series._shopInitialsFromBillNo(invoice.invoiceNumber),
        financialYear: _series._financialYearFromBillNo(
          invoice.invoiceNumber,
          invoice.invoiceDate,
        ),
        billType: invoice.billType,
        preferredInvoiceNumber: invoice.invoiceNumber,
      );
      final money = _moneySnapshot(invoice);

      if (sourceAdvanceOrderId == null &&
          (sourceAdvanceOrderNo != null || money.advancePaid != 0)) {
        throw StateError(
            'A booking ID is required to apply a booking advance.');
      }
      final bookingNumber = sourceAdvanceOrderId == null
          ? null
          : await SalesPaymentGuard(_db).claimBooking(
              orderId: sourceAdvanceOrderId,
              orderNumber: sourceAdvanceOrderNo,
              invoiceNumber: resolved.billNumber,
              customerId: customerId,
              credit: money.advancePaid,
            );
      final billId = await _db.into(_db.bills).insert(
            BillsCompanion(
              billNo: Value(resolved.billNumber),
              customerId: Value(customerId),
              customerName: Value(
                invoice.customerName.trim().isNotEmpty
                    ? invoice.customerName.trim()
                    : null,
              ),
              mobile: Value(
                invoice.customerMobile.trim().isNotEmpty
                    ? invoice.customerMobile.trim()
                    : null,
              ),
              customerGstinSnapshot: Value(_nullable(invoice.customerGstin)),
              placeOfSupplySnapshot: Value(_nullable(
                invoice.placeOfSupply.trim().isNotEmpty
                    ? invoice.placeOfSupply
                    : invoice.customerCity,
              )),
              customerStateCodeSnapshot: Value(
                _nullable(invoice.customerStateCode),
              ),
              shopGstinSnapshot: Value(_nullable(invoice.shopGstin)),
              shopStateCodeSnapshot: Value(_nullable(invoice.shopStateCode)),
              billingMode: Value(_dbBillingMode(invoice.billingMode)),
              billType: Value(_dbBillType(invoice.billType)),
              documentType: Value(invoice.documentType.storageValue),
              gstPricingMode: Value(invoice.gstPricingMode.storageValue),
              taxTreatment: Value(_dbTaxTreatment(invoice.billType)),
              paymentStatus: Value(_resolvePaymentStatus(money)),
              totalAmount: Value(money.grossAmount),
              discount: Value(money.discountAmount),
              taxableAmount: Value(money.taxableAmount),
              cgstAmount: Value(money.cgst),
              sgstAmount: Value(money.sgst),
              igstAmount: Value(money.igst),
              gstAmount: Value(money.totalGst),
              gstExclusiveSalesAmount: Value(
                invoice.billType == BillType.gst &&
                        invoice.gstPricingMode == GstPricingMode.exclusive
                    ? money.taxableAmount
                    : 0.0,
              ),
              gstInclusiveSalesAmount: Value(
                invoice.billType == BillType.gst &&
                        invoice.gstPricingMode == GstPricingMode.inclusive
                    ? money.taxableAmount
                    : 0.0,
              ),
              outputGstLiabilitySnapshot: Value(money.totalGst),
              makingTotal: Value(money.totalMakingCharge),
              roundOffAmount: Value(money.roundOffAmount),
              finalAmount: Value(money.netPayable),
              paidAmount: Value(money.totalPaid),
              cashPaid: Value(money.cashPaid),
              upiPaid: Value(money.upiPaid),
              cardPaid: Value(money.cardPaid),
              advancePaid: Value(money.advancePaid),
              dueAmount: Value(money.dueAmount),
              tradeInDeduction: Value(money.tradeInDeduction),
              tradeInMode: Value(_dbTradeInMode(invoice.tradeInMode)),
              billDate: Value(invoice.invoiceDate),
              promiseDate: Value(invoice.promiseDate),
              sourceAdvanceOrderId: Value(sourceAdvanceOrderId),
              sourceAdvanceOrderNo: Value(bookingNumber),
              status: const Value('ACTIVE'),
            ),
          );
      await _metalSettlements.replace(billId, invoice.metalPaymentAllocations);

      await _postInvoice(
        billId: billId,
        invoice: invoice,
        money: money,
        billNumber: resolved.billNumber,
        customerId: customerId,
      );

      return PosCheckoutCommitResult(
        billId: billId,
        invoiceNumber: resolved.billNumber,
        invoiceSequence: resolved.sequence,
      );
    });
  }

  Future<PosEditableBill?> fetchEditableBill(int billId) async {
    await _metalSettlements.ensureSchema();
    final bill = await (_db.select(_db.bills)
          ..where((tbl) => tbl.id.equals(billId)))
        .getSingleOrNull();
    if (bill == null) return null;

    final items = await (_db.select(_db.billItems)
          ..where((tbl) => tbl.billId.equals(billId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.lineNo)]))
        .get();
    final tradeInItems = await (_db.select(_db.billTradeInItems)
          ..where((tbl) => tbl.billId.equals(billId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.lineNo)]))
        .get();
    final metalAllocations = await _metalSettlements.load(billId);

    return PosEditableBill(
      bill: bill,
      items: items,
      tradeInItems: tradeInItems,
      metalAllocations: metalAllocations,
      laterReceipts: await SalesPaymentGuard(_db).laterReceipts(bill.billNo),
    );
  }

  Future<List<SaleItemModel>> fetchPrintableSaleItems(int billId) async {
    final rows = await (_db.select(_db.billItems)
          ..where((tbl) => tbl.billId.equals(billId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.lineNo)]))
        .get();

    final byLine = <int, SaleItemModel>{
      for (final row in rows) row.lineNo: _saleItemFromBillItem(row),
    };
    final recovered = await _recoverReturnedPrintableSaleItems(
      billId: billId,
      existingLineNumbers: byLine.keys.toSet(),
    );
    byLine.addAll(recovered);
    final lineNumbers = byLine.keys.toList()..sort();
    return [
      for (final lineNo in lineNumbers) byLine[lineNo]!,
    ];
  }

  Future<bool> _hasPostedReturnReversal(int billId) async {
    await _db.ensureReturnReversalSchema();
    final row = await _db.customSelect(
      '''
      SELECT 1
      FROM return_vouchers
      WHERE source_type = 'SALES_INVOICE'
        AND source_id = ?
        AND status <> 'VOIDED'
      LIMIT 1
      ''',
      variables: [Variable.withInt(billId)],
    ).getSingleOrNull();
    return row != null;
  }

  Future<Map<int, SaleItemModel>> _recoverReturnedPrintableSaleItems({
    required int billId,
    required Set<int> existingLineNumbers,
  }) async {
    await _db.ensureReturnReversalSchema();
    final rows = await _db.customSelect(
      '''
      SELECT
        source_line_no,
        metal_type,
        item_description,
        huid,
        quantity,
        quantity_unit_code,
        purity,
        sold_net_weight,
        rate,
        available_making_amount,
        making_returned_amount,
        sold_item_value
      FROM return_voucher_lines
      WHERE source_type = 'SALES_INVOICE'
        AND source_id = ?
        AND status <> 'VOIDED'
      ORDER BY source_line_no ASC
      ''',
      variables: [Variable.withInt(billId)],
    ).get();

    final recovered = <int, SaleItemModel>{};
    for (final row in rows) {
      final lineNo = row.read<int>('source_line_no');
      if (existingLineNumbers.contains(lineNo) ||
          recovered.containsKey(lineNo)) {
        continue;
      }
      recovered[lineNo] = _saleItemFromReturnVoucherLine(row);
    }
    return recovered;
  }

  Future<void> updateSale({
    required int billId,
    required PosInvoiceModel invoice,
    required int? customerId,
    double? expectedReceipts,
  }) async {
    await _db.ensureSalesCustomerMetalSettlementSchema();
    await _metalSettlements.ensureSchema();
    await _billEditAudit.ensureSchema();
    await _db.transaction(() async {
      final existingBill = await (_db.select(_db.bills)
            ..where((tbl) => tbl.id.equals(billId)))
          .getSingleOrNull();
      if (existingBill == null) {
        throw StateError('Sales bill #$billId no longer exists.');
      }
      if (await _hasPostedReturnReversal(existingBill.id)) {
        throw StateError(
          'Sales bill ${existingBill.billNo} has linked return/reversal documents and is locked. Create a linked adjustment document instead of editing the original invoice.',
        );
      }

      final preserveMetal =
          await _preserveProcessedMetal(existingBill, invoice, customerId);
      final receipts =
          await SalesPaymentGuard(_db).laterReceipts(existingBill.billNo);
      if (expectedReceipts != null &&
          _roundMoney(expectedReceipts) != receipts) {
        throw StateError(
            'A payment changed during editing. Reload this invoice.');
      }
      if ((receipts > 0 || existingBill.sourceAdvanceOrderId != null) &&
          customerId != existingBill.customerId) {
        throw StateError(
            'An invoice with linked payments cannot change customer.');
      }
      final money = _moneySnapshot(invoice, laterReceipts: receipts);
      if (money.advancePaid != _roundMoney(existingBill.advancePaid) ||
          (money.advancePaid > 0 && customerId != existingBill.customerId)) {
        throw StateError('The linked booking advance cannot be changed.');
      }
      if (receipts > 0 &&
          (money.balanceAmount < 0 ||
              money.netPayable != _roundMoney(existingBill.finalAmount) ||
              money.discountAmount != _roundMoney(existingBill.discount))) {
        throw StateError(
            'This invoice has later receipts. Use a linked adjustment for changes to its value.');
      }
      final existingItems = await (_db.select(_db.billItems)
            ..where((tbl) => tbl.billId.equals(billId)))
          .get();

      await _stock._restoreLinkedStock(
        existingItems,
        sourceId: billId.toString(),
        sourceNumber: existingBill.billNo,
      );
      await _payments._voidAutoGeneratedSalePaymentEntries(existingBill.billNo);
      await _payments
          ._voidAutoGeneratedRefundPayableEntries(existingBill.billNo);
      await _payments
          ._voidAutoGeneratedCustomerChangeEntries(existingBill.billNo);

      await (_db.update(_db.bills)..where((tbl) => tbl.id.equals(billId)))
          .write(
        BillsCompanion(
          billNo: Value(existingBill.billNo),
          customerId: Value(customerId),
          customerName: Value(
            invoice.customerName.trim().isNotEmpty
                ? invoice.customerName.trim()
                : null,
          ),
          mobile: Value(
            invoice.customerMobile.trim().isNotEmpty
                ? invoice.customerMobile.trim()
                : null,
          ),
          customerGstinSnapshot: Value(_nullable(invoice.customerGstin)),
          placeOfSupplySnapshot: Value(_nullable(
            invoice.placeOfSupply.trim().isNotEmpty
                ? invoice.placeOfSupply
                : invoice.customerCity,
          )),
          customerStateCodeSnapshot:
              Value(_nullable(invoice.customerStateCode)),
          shopGstinSnapshot: Value(_nullable(invoice.shopGstin)),
          shopStateCodeSnapshot: Value(_nullable(invoice.shopStateCode)),
          billingMode: Value(_dbBillingMode(invoice.billingMode)),
          billType: Value(_dbBillType(invoice.billType)),
          documentType: Value(invoice.documentType.storageValue),
          gstPricingMode: Value(invoice.gstPricingMode.storageValue),
          taxTreatment: Value(_dbTaxTreatment(invoice.billType)),
          paymentStatus: Value(_resolvePaymentStatus(money)),
          totalAmount: Value(money.grossAmount),
          discount: Value(money.discountAmount),
          taxableAmount: Value(money.taxableAmount),
          cgstAmount: Value(money.cgst),
          sgstAmount: Value(money.sgst),
          igstAmount: Value(money.igst),
          gstAmount: Value(money.totalGst),
          gstExclusiveSalesAmount: Value(
            invoice.billType == BillType.gst &&
                    invoice.gstPricingMode == GstPricingMode.exclusive
                ? money.taxableAmount
                : 0.0,
          ),
          gstInclusiveSalesAmount: Value(
            invoice.billType == BillType.gst &&
                    invoice.gstPricingMode == GstPricingMode.inclusive
                ? money.taxableAmount
                : 0.0,
          ),
          outputGstLiabilitySnapshot: Value(money.totalGst),
          makingTotal: Value(money.totalMakingCharge),
          roundOffAmount: Value(money.roundOffAmount),
          finalAmount: Value(money.netPayable),
          paidAmount: Value(money.totalPaid),
          cashPaid: Value(money.cashPaid),
          upiPaid: Value(money.upiPaid),
          cardPaid: Value(money.cardPaid),
          advancePaid: Value(money.advancePaid),
          dueAmount: Value(money.dueAmount),
          tradeInDeduction: Value(money.tradeInDeduction),
          tradeInMode: Value(_dbTradeInMode(invoice.tradeInMode)),
          billDate: Value(invoice.invoiceDate),
          promiseDate: Value(money.dueAmount > 0 ? invoice.promiseDate : null),
          status: const Value('ACTIVE'),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _billEditAudit.recordEdit(billId, DateTime.now());
      await _metalSettlements.replace(billId, invoice.metalPaymentAllocations);

      await (_db.delete(_db.billItems)
            ..where((tbl) => tbl.billId.equals(billId)))
          .go();
      if (!preserveMetal) {
        await (_db.delete(_db.billTradeInItems)
              ..where((tbl) => tbl.billId.equals(billId)))
            .go();
      }

      await _postInvoice(
        billId: billId,
        invoice: invoice,
        money: money,
        billNumber: existingBill.billNo,
        customerId: customerId,
        preserveMetal: preserveMetal,
        laterReceipts: receipts,
      );
    });
  }
}
