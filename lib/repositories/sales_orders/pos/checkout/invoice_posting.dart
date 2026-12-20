part of '../pos_checkout_repository.dart';

extension _InvoicePosting on PosCheckoutRepository {
  Future<void> _postInvoice(
      {required int billId,
      required PosInvoiceModel invoice,
      required _PosInvoiceMoneySnapshot money,
      required String billNumber,
      required int? customerId,
      double laterReceipts = 0}) async {
    for (var index = 0; index < invoice.saleItems.length; index++) {
      final item = invoice.saleItems[index];
      final lineTax = _lineTaxSnapshot(item, invoice, money);
      final itemName = item.descCtrl.text.trim().isNotEmpty
          ? item.descCtrl.text.trim()
          : item.metal.displayName;
      final stockUnitCost = await _stock._stockUnitCostForSaleItem(item);
      final stockProfitAmount =
          stockUnitCost > 0 ? item.totalValue - stockUnitCost : 0.0;

      await _db.into(_db.billItems).insert(
            BillItemsCompanion(
              billId: Value(billId),
              lineNo: Value(index + 1),
              metalType: Value(item.metal.displayName),
              itemName: Value(itemName),
              hsnCode: Value(_nullable(item.invoiceHsnCode)),
              huid: Value(
                item.huidText.trim().isNotEmpty ? item.huidText.trim() : null,
              ),
              purity: Value(
                item.purityCtrl.text.trim().isNotEmpty
                    ? item.purityCtrl.text.trim()
                    : '-',
              ),
              quantity: Value(item.pcs),
              quantityUnitCode: Value(item.unitShortName),
              quantityUnitDisplayName: Value(item.invoiceUnitLabelOverride),
              grossWeight: Value(_parseSafeNumber(item.grossCtrl.text)),
              lessWeight: Value(_parseSafeNumber(item.lessCtrl.text)),
              lessWeightPerPiece: Value(item.isLessPerPiece),
              netWeight: Value(item.netWt),
              fineWeight: Value(item.fineWt),
              rate: Value(item.rate),
              makingChargeType: Value(
                _dbMakingChargeType(item.makingChargeType),
              ),
              makingChargeInput: Value(
                _parseSafeNumber(item.makingCtrl.text),
              ),
              makingCharge: Value(item.makingAmt),
              itemTotal: Value(item.totalValue),
              gstPricingModeSnapshot:
                  Value(invoice.gstPricingMode.storageValue),
              taxTreatmentSnapshot: Value(_dbTaxTreatment(invoice.billType)),
              taxableAmountSnapshot: Value(lineTax.taxableAmount),
              gstRateSnapshot: Value(lineTax.gstRate),
              cgstAmountSnapshot: Value(lineTax.cgst),
              sgstAmountSnapshot: Value(lineTax.sgst),
              igstAmountSnapshot: Value(lineTax.igst),
              gstAmountSnapshot: Value(lineTax.totalGst),
              invoiceValueSnapshot: Value(lineTax.invoiceValue),
              linkedStockItemId: Value(item.linkedStockItemId),
              linkedStockUnitId: Value(item.linkedStockUnitId),
              linkedStockSku: Value(item.linkedStockSku),
              stockUnitCost: Value(stockUnitCost),
              stockProfitAmount: Value(stockProfitAmount),
            ),
          );
    }

    await _persistTradeInItems(
      billId: billId,
      tradeInItems: invoice.tradeInItems,
      settlementType: invoice.customerMetalSettlementType,
    );
    await _stock._consumeLinkedStock(
      invoice.saleItems,
      sourceId: billId.toString(),
      sourceNumber: billNumber,
    );
    await _payments._postSalePaymentLedgerEntries(
      invoice: invoice,
      billNumber: billNumber,
    );
    await _payments._postCustomerRefundPayableEntry(
      invoice: invoice,
      billNumber: billNumber,
      customerId: customerId,
    );
    await _payments._postCustomerChangeReturnFinanceEntries(
      invoice: invoice,
      billNumber: billNumber,
    );
    await DayBookBillIssueSnapshotRepository(_db)
        .capture(billId, laterReceipts: laterReceipts);
  }

  Future<void> _persistTradeInItems({
    required int billId,
    required List<TradeInItemModel> tradeInItems,
    required CustomerMetalSettlementType settlementType,
  }) async {
    for (var index = 0; index < tradeInItems.length; index++) {
      final item = tradeInItems[index];
      await _db.into(_db.billTradeInItems).insert(
            BillTradeInItemsCompanion(
              billId: Value(billId),
              lineNo: Value(index + 1),
              metalType: Value(item.metal.displayName),
              settlementType: Value(settlementType.storageValue),
              itemDescription: Value(item.descCtrl.text.trim()),
              grossWeight: Value(_parseSafeNumber(item.grossCtrl.text)),
              lessWeight: Value(_parseSafeNumber(item.lessCtrl.text)),
              netWeight: Value(item.netWt),
              purity: Value(_parseSafeNumber(item.purityCtrl.text)),
              fineWeight: Value(item.fineWt),
              rate: Value(item.rate),
              lineAmount: Value(item.totalValue),
            ),
          );
    }
  }
}
