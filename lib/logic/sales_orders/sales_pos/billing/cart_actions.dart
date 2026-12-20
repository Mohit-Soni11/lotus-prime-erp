part of '../pos_billing_controller.dart';

extension _CartActions on PosBillingController {
  void _addNewSaleItem() {
    final newItem = SaleItemModel(
      makingChargeType: billingMode == BillingMode.retail
          ? MakingChargeType.percentage
          : MakingChargeType.perGram,
    );
    newItem.addListener(_onChildItemChanged);
    newItem.purityCtrl.text = '24KT';
    saleItems.add(newItem);
    activeRowIndex = saleItems.length - 1;
    notifyListeners();
    unawaited(applySaleItemMasterRate(newItem, force: true));

    Future.delayed(const Duration(milliseconds: 100), () {
      if (tableScrollCtrl.hasClients) {
        tableScrollCtrl.animateTo(tableScrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
      newItem.firstFieldFocus.requestFocus();
    });
  }

  void _removeSaleItem(int index) {
    if (index < 0 || index >= saleItems.length) return;
    if (identical(saleItems[index], _convertedAdvanceSaleItem)) {
      convertedAdvanceOrderId = null;
      convertedAdvanceOrderNo = null;
      _convertedAdvanceSaleItem = null;
      advanceConversionError = null;
      advCtrl.clear();
    }
    saleItems[index].removeListener(_onChildItemChanged);
    saleItems[index].dispose();
    saleItems.removeAt(index);
    _pruneMetalSettlementPreferences();
    if (activeRowIndex >= saleItems.length) {
      activeRowIndex = saleItems.length - 1;
    }
    notifyListeners();
  }

  void _removeActiveItem() {
    if (activeRowIndex != -1 && saleItems.isNotEmpty) {
      int deletedIndex = activeRowIndex;
      removeSaleItem(deletedIndex);
      Future.delayed(const Duration(milliseconds: 50), () {
        if (saleItems.isNotEmpty) {
          int focusIndex = deletedIndex > 0 ? deletedIndex - 1 : 0;
          saleItems[focusIndex].firstFieldFocus.requestFocus();
          activeRowIndex = focusIndex;
        }
      });
    }
  }

  void _addTradeInItem() {
    var newItem = TradeInItemModel();
    newItem.addListener(_onChildItemChanged);
    tradeInItems.add(newItem);
    notifyListeners();
    unawaited(applyTradeInMasterBuyRate(newItem, force: true));
  }

  void _removeTradeInItem(int index) {
    if (index < 0 || index >= tradeInItems.length) return;
    tradeInItems[index].removeListener(_onChildItemChanged);
    tradeInItems[index].dispose();
    tradeInItems.removeAt(index);
    _pruneMetalSettlementPreferences();
    notifyListeners();
  }

  void _toggleTradeInMode(TradeInAdjustMode mode) {
    tradeInMode = mode;
    _clearChangeReturnMethod();
    notifyListeners();
  }

  void _setCustomerMetalSettlementType(CustomerMetalSettlementType type) {
    customerMetalSettlementType = type;
    if (billingMode == BillingMode.retail) {
      tradeInMode = TradeInAdjustMode.cashAdjust;
    }
    _clearChangeReturnMethod();
    notifyListeners();
  }

  void _toggleBillingMode(BillingMode mode) {
    billingMode = mode;
    _clearChangeReturnMethod();
    notifyListeners();
    if (mode == BillingMode.wholesale) {
      unawaited(_prefillWholesaleBhawFromMaster());
    }
  }

  void _toggleBillType(BillType type) {
    if (billType == type) return;
    billType = type;
    gstPricingMode = SalesInvoiceTaxPolicy.gstPricingModeFor(type);
    _clearChangeReturnMethod();
    notifyListeners();
    unawaited(refreshInvoiceSequencePreview());
  }

  void _toggleGstPricingMode(GstPricingMode mode) {
    final changed =
        gstPricingMode != SalesInvoiceTaxPolicy.defaultGstPricingMode ||
            billType != BillType.gst;
    gstPricingMode = SalesInvoiceTaxPolicy.defaultGstPricingMode;
    billType = BillType.gst;
    if (!changed) return;
    _clearChangeReturnMethod();
    notifyListeners();
    unawaited(refreshInvoiceSequencePreview());
  }

  void _toggleDiscountType(DiscountType type) {
    discountType = type;
    _clearChangeReturnMethod();
    notifyListeners();
  }

  bool get _canHoldCurrentBill =>
      !isConvertingAdvance &&
      !isCurrentSaleCommitted &&
      (saleItems.isNotEmpty || tradeInItems.isNotEmpty);

  bool get _hasDraftSaleInput {
    if (isCurrentSaleCommitted) return false;
    if (saleItems.isNotEmpty || tradeInItems.isNotEmpty) return true;
    return promiseDate != null ||
        discountCtrl.text.trim().isNotEmpty ||
        cashCtrl.text.trim().isNotEmpty ||
        upiCtrl.text.trim().isNotEmpty ||
        cardCtrl.text.trim().isNotEmpty ||
        advCtrl.text.trim().isNotEmpty;
  }

  void _setPromiseDate(DateTime? date) {
    promiseDate = date;
    notifyListeners();
  }
}
