part of '../pos_billing_controller.dart';

extension _ResetCart on PosBillingController {
  void _clearEntirePOS({
    bool isHolding = false,
    bool refreshInvoicePreview = true,
  }) {
    editingBillId = null;
    editingBillDate = null;
    _laterReceipts = 0;
    editLoadError = null;
    convertedAdvanceOrderId = null;
    convertedAdvanceOrderNo = null;
    _convertedAdvanceSaleItem = null;
    advanceConversionError = null;
    _committedInvoiceNumber = null;
    changeReturnMethod = null;
    tradeInMode = TradeInAdjustMode.cashAdjust;
    customerMetalSettlementType =
        CustomerMetalSettlementType.exchangeAdjustment;
    _settleFirstMetals.clear();
    _metalDiscounts.clear();
    _manualPaidByMetal.clear();
    _manualMetalSettlement = false;
    _recipientDetailsRequested = false;
    selectedCustomer = null;
    customerSuggestions = [];
    customerNotFound = false;
    customerHistory = null;
    isLoadingHistory = false;
    clearAllStockSuggestions();
    promiseDate = null; //  Reset the promise date.
    billType = SalesInvoiceTaxPolicy.defaultBillType;
    gstPricingMode = SalesInvoiceTaxPolicy.defaultGstPricingMode;
    nameCtrl.clear();
    mobileCtrl.clear();
    cityCtrl.clear();
    panCtrl.clear();
    gstCtrl.clear();
    _placeOfSupplyStateCode = '';
    _ensureDefaultPlaceOfSupply(notify: false);

    discountCtrl.clear();
    cashCtrl.clear();
    upiCtrl.clear();
    cardCtrl.clear();
    upiBankAccountId = null;
    cardBankAccountId = null;
    refundBankAccountId = null;
    advCtrl.clear();

    goldBhawCtrl.clear();
    silverBhawCtrl.clear();
    platBhawCtrl.clear();
    diaBhawCtrl.clear();

    if (!isHolding) {
      for (var item in saleItems) {
        item.removeListener(_onChildItemChanged);
        item.dispose();
      }
      for (var item in tradeInItems) {
        item.removeListener(_onChildItemChanged);
        item.dispose();
      }
    }

    saleItems.clear();
    tradeInItems.clear();
    activeRowIndex = -1;
    if (refreshInvoicePreview) {
      unawaited(refreshInvoiceSequencePreview());
    }
    notifyListeners();
  }
}
