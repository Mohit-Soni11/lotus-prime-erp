// ==========================================
// FILE: pos_billing_controller.dart
// TYPE: Master Business Logic Controller
// DESCRIPTION: Coordinates POS state, customer search, billing totals, held bills, and invoice readiness.
// ==========================================

import 'package:flutter/material.dart';
import 'dart:async'; //  Timer support for debounced input
import 'package:drift/drift.dart' show Value;

import '../../../features/sales_pos/domain/services/pos_number_formatter.dart';
import '../../../features/sales_pos/domain/services/pos_number_parser.dart';
import '../../../features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import '../../../features/sales_pos/domain/services/pos_metal_payment_allocator.dart';
import '../../../features/sales_pos/domain/services/sales_invoice_tax_policy.dart';
import '../../../features/sales_pos/domain/use_cases/calculate_pos_totals.dart';
import '../../../features/sales_pos/domain/use_cases/pos_metal_tax_breakdown.dart';
import '../../../features/sales_pos/domain/use_cases/validate_pos_invoice_readiness.dart';
import '../../../core/formatting/invoice_address_formatter.dart';
import '../../../core/tax/gst_jurisdiction.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../models/sales_orders/sales_pos_models/pos_quick_stock_intake_model.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../models/sales_orders/sales_pos_models/pos_hold_bill_model.dart';
import '../../../models/sales_orders/sales_pos_models/pos_stock_lookup_model.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../models/customer/customer_list/customer_list_ui_model.dart';
import '../../../models/customer/customer_enums/customer_list_enums.dart';

//  Fuzzy search support
import '../../../helpers/search/fuzzy_search_helper.dart';
import '../../../repositories/sales_orders/pos/pos_hold_repository.dart';
import '../../../repositories/sales_orders/pos/pos_checkout_repository.dart';
import '../../../repositories/sales_orders/pos/pos_quick_stock_repository.dart';
import '../../../repositories/sales_orders/pos/pos_stock_lookup_repository.dart';
import '../../../repositories/booking_advance/booking_advance_repository.dart';
import '../../../repositories/setting/metal_rate/metal_rate_quote_service.dart';
import '../../../repositories/setting/metal_rate/metal_rate_repository.dart';
import '../../../repositories/setting/shop_setup/shop_setup_repository.dart';
import '../../../repositories/setting/shop_setup/shop_session_manager.dart';
import '../../../models/setting/metal_rate/metal_rate_model.dart';
import '../../../models/setting/tax_gst/gst_slab_model.dart';
import '../../../models/setting/tax_gst/hsn_code_model.dart';
import '../../../features/sales_pos/domain/services/pos_gst_classification_resolver.dart';
import '../../../features/sales_pos/domain/services/pos_item_unit_profile.dart';
import '../../../features/customer/domain/services/customer_contact_value.dart';

//  Customer history support
import '../../../repositories/customer/customer_profile_repository.dart';
import '../../../models/customer/customer_profile/customer_profile_model.dart';
part 'billing/tax_profile.dart';
part 'billing/customer_selection.dart';
part 'billing/stock_lookup.dart';
part 'billing/master_rates.dart';
part 'billing/bill_import.dart';
part 'billing/totals_preview.dart';
part 'billing/payment_allocation.dart';
part 'billing/invoice_validation.dart';
part 'billing/cart_actions.dart';
part 'billing/held_bills.dart';
part 'billing/reset_cart.dart';
part 'billing/billing_inputs.dart';
part 'billing/stock_link_issue.dart';

class PosBillingController extends ChangeNotifier with _BillingInputs {
  bool _isDisposed = false;
  StreamSubscription<TaxGstConfigData?>? _taxConfigSubscription;

  @override
  void notifyListeners() {
    if (_isDisposed) {
      return;
    }
    _cachedTotals = null;
    super.notifyListeners();
  }

  bool _recipientDetailsRequested = false;
  bool get canRequestRecipientDetails =>
      isGstInvoice &&
      !isB2BTaxInvoice &&
      gstCtrl.text.trim().isEmpty &&
      !SalesInvoiceTaxPolicy.requiresRecipientDetails(
          billType, taxableAmount, gstCtrl.text);
  bool get recipientDetailsRequested =>
      _recipientDetailsRequested && canRequestRecipientDetails;

  void setRecipientDetailsRequested(bool requested) {
    if (_recipientDetailsRequested == requested) return;
    _recipientDetailsRequested = requested;
    notifyListeners();
  }

  String get customerAddressForInvoice {
    final enteredAddress = InvoiceAddressFormatter.withoutCountry(
      cityCtrl.text,
    );
    final selectedCustomer = this.selectedCustomer;
    final selectedAddress = selectedCustomer == null
        ? ''
        : InvoiceAddressFormatter.fromParts(
            street: selectedCustomer.addressLine1,
            addressLine2: selectedCustomer.addressLine2,
            city: selectedCustomer.city,
            state: selectedCustomer.state,
            pincode: selectedCustomer.pincode,
          );
    if (selectedAddress.isEmpty) return enteredAddress;
    if (enteredAddress.isEmpty) return selectedAddress;

    final normalizedEntered = _normalizeAddressForComparison(enteredAddress);
    final normalizedSelected = _normalizeAddressForComparison(selectedAddress);
    final normalizedCity =
        _normalizeAddressForComparison(selectedCustomer?.city ?? '');
    if (normalizedSelected.length > normalizedEntered.length &&
        (normalizedEntered == normalizedCity ||
            normalizedSelected.contains(normalizedEntered))) {
      return selectedAddress;
    }
    return enteredAddress;
  }

  String _normalizeAddressForComparison(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  String get shopStateCode => _shopStateCode;
  String get shopStateName => _shopStateName;
  bool get isB2BBilling => billingMode == BillingMode.wholesale;
  bool get isGstInvoice => SalesInvoiceTaxPolicy.appliesGst(billType);
  bool get isB2BTaxInvoice => isB2BBilling && isGstInvoice;
  String get placeOfSupplyStateCode => _effectivePlaceOfSupplyStateCode;

  String get placeOfSupplyName => _placeOfSupplyName;

  bool get isInterStateSupplyPreview => _isInterStateSupplyPreview;

  String get gstJurisdictionLabel => _gstJurisdictionLabel;

  // Current financial-year token used for invoice numbering.
  String get currentFinancialYear =>
      PosInvoiceSeriesFormatter.financialYearToken(DateTime.now());
  int nextSequence = 1;
  String? _committedInvoiceNumber;

  // --- DATABASE ---
  final AppDatabase _db;
  final PosHoldRepository _holdRepo = PosHoldRepository();
  final PosCheckoutRepository _checkoutRepo;
  final PosQuickStockRepository _quickStockRepo;
  final BookingAdvanceRepository _bookingAdvanceRepo;
  late final ShopSetupRepository _shopRepo = ShopSetupRepository();
  final PosStockLookupRepository _stockLookupRepo;
  final MetalRateQuoteService _rateQuoteService;
  final PosMetalPaymentAllocator _metalPaymentAllocator =
      const PosMetalPaymentAllocator();
  static const double _defaultJewelleryGstRate = 0.03;
  static const double _defaultMakingGstRate = 0.03;
  final Map<MetalType, double> _metalGstRates = {
    MetalType.gold: _defaultJewelleryGstRate,
    MetalType.silver: _defaultJewelleryGstRate,
    MetalType.platinum: _defaultJewelleryGstRate,
    MetalType.diamond: _defaultJewelleryGstRate,
  };
  PosTotals? _cachedTotals;

  List<PosGstClassificationLine> get gstClassificationLines =>
      _gstClassificationLines;

  String? invoiceHsnCodeForMetal(MetalType metal) =>
      _invoiceHsnCodeForMetal(metal);

  String get jewelleryGstRateLabel => _jewelleryGstRateLabel;

  String get halfJewelleryGstRateLabel => _halfJewelleryGstRateLabel;

  String get makingGstRateLabel => _formatRateLabel(_makingGstRate);

  String metalGstRateLabel(MetalType metal) =>
      _formatRateLabel(_metalGstRates[metal] ?? _defaultJewelleryGstRate);

  // ==========================================
  // CUSTOMER SEARCH FEATURE
  //  UPGRADED: Typo-tolerant fuzzy search
  // ==========================================
  List<CustomerListItemModel> customerSuggestions = [];
  bool isSearchingCustomer = false;
  bool customerNotFound = false;
  String _pendingQuickAddMobile = '';
  CustomerListItemModel? selectedCustomer;

  //  Customer POS history displayed after customer selection.
  CustomerProfileModel? customerHistory;
  bool isLoadingHistory = false;
  final CustomerProfileRepository _profileRepo;

  bool get canQuickAddCustomer => _canQuickAddCustomer;

  Future<void> searchCustomersByName(String query) =>
      _searchCustomersByName(query);

  void selectCustomer(CustomerListItemModel customer) =>
      _selectCustomer(customer);

  Future<void> selectCustomerByMobile(String mobile) =>
      _selectCustomerByMobile(mobile);

  Future<bool> quickCreateCustomer() => _quickCreateCustomer();

  Future<void> refreshSelectedCustomerHistory() =>
      _refreshSelectedCustomerHistory();

  void clearCustomerSuggestions() => _clearCustomerSuggestions();

  Future<void> searchDescriptions(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) =>
      _searchDescriptions(query, rowIndex, metal, purityLabel);

  Future<void> searchHuids(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) =>
      _searchHuids(query, rowIndex, metal, purityLabel);

  List<PosStockLookupModel> getDescSuggestionsForRow(int rowIndex) =>
      _getDescSuggestionsForRow(rowIndex);

  List<PosStockLookupModel> getHuidSuggestionsForRow(int rowIndex) =>
      _getHuidSuggestionsForRow(rowIndex);

  void clearDescriptionSuggestions() => _clearDescriptionSuggestions();

  void clearHuidSuggestions() => _clearHuidSuggestions();

  void clearAllStockSuggestions() => _clearAllStockSuggestions();

  Future<void> tryAutofillByHuid(int rowIndex) => _tryAutofillByHuid(rowIndex);

  Future<void> resolvePendingHuidStockSelections() =>
      _resolvePendingHuidStockSelections();

  void applyStockSuggestionToRow({
    required int rowIndex,
    required PosStockLookupModel suggestion,
  }) =>
      _applyStockSuggestionToRow(rowIndex: rowIndex, suggestion: suggestion);

  Future<void> applySaleItemMasterRate(
    SaleItemModel item, {
    bool force = false,
  }) =>
      _applySaleItemMasterRate(item, force: force);

  Future<void> applyTradeInMasterBuyRate(
    TradeInItemModel item, {
    bool force = false,
  }) =>
      _applyTradeInMasterBuyRate(item, force: force);

  PosBillingController({
    AppDatabase? database,
    PosCheckoutRepository? checkoutRepository,
    CustomerProfileRepository? profileRepository,
    BookingAdvanceRepository? bookingAdvanceRepository,
    bool initializeWorkspace = true,
  })  : _db = database ?? AppDatabase(),
        _checkoutRepo =
            checkoutRepository ?? PosCheckoutRepository(db: database),
        _profileRepo =
            profileRepository ?? CustomerProfileRepository(db: database),
        _stockLookupRepo = PosStockLookupRepository(db: database),
        _rateQuoteService = MetalRateQuoteService(
          repository: MetalRateRepository(db: database),
        ),
        _quickStockRepo = PosQuickStockRepository(db: database),
        _bookingAdvanceRepo =
            bookingAdvanceRepository ?? BookingAdvanceRepository(db: database) {
    if (initializeWorkspace) {
      unawaited(_initializeInvoiceNumberPreview());
      unawaited(_restoreHeldBills());
      _taxConfigSubscription = _db.taxGstDao.watchConfig().listen(
            (_) => unawaited(_loadTaxGstConfig()),
            onError: (Object _) {},
          );
    }
    _bindInputs();
    gstCtrl.addListener(_syncPlaceOfSupplyFromGstin);
    if (initializeWorkspace) {
      unawaited(_prefillWholesaleBhawFromMaster());
    }
  }

  Future<bool> initializeForEdit(int billId) => _initializeForEdit(billId);

  Future<bool> initializeFromAdvanceOrder(int orderId) =>
      _initializeFromAdvanceOrder(orderId);

  Future<bool> cancelAdvanceSaleDraft() => _cancelAdvanceSaleDraft();

  void finishAdvanceConversion() => _finishAdvanceConversion();

  String get shopInitials => PosInvoiceSeriesFormatter.businessCode(shopName);

  String get invoiceDocumentCode => billType == BillType.gst
      ? PosInvoiceSeriesFormatter.taxInvoiceCode
      : PosInvoiceSeriesFormatter.salesInvoiceCode;

  String get formattedInvoice => _formattedInvoice;
  bool get isCurrentSaleCommitted => _committedInvoiceNumber != null;

  Future<void> refreshInvoiceSequencePreview() =>
      _refreshInvoiceSequencePreview();

  void updateInvoiceSequencePreview(int sequence) =>
      _updateInvoiceSequencePreview(sequence);

  void markCurrentSaleCommitted(String invoiceNumber) =>
      _markCurrentSaleCommitted(invoiceNumber);

  void releaseUncommittedInvoicePreview() =>
      _releaseUncommittedInvoicePreview();

  double get totalGoldWt => _totals.totalGoldWt;
  double get totalSilverWt => _totals.totalSilverWt;
  double get totalPlatinumWt => _totals.totalPlatinumWt;
  double get totalDiamondWt => _totals.totalDiamondWt;
  double get totalGoldAmount => _totals.totalGoldAmount;
  double get totalSilverAmount => _totals.totalSilverAmount;
  double get totalPlatinumAmount => _totals.totalPlatinumAmount;
  double get totalDiamondAmount => _totals.totalDiamondAmount;
  double get totalTradeInAmount => _totals.totalTradeInAmount;
  double get tradeInCashDeduction => _totals.tradeInCashDeduction;
  double get pureGoldAmount => _totals.pureGoldAmount;
  double get pureSilverAmount => _totals.pureSilverAmount;
  double get purePlatinumAmount => _totals.purePlatinumAmount;
  double get pureDiamondAmount => _totals.pureDiamondAmount;
  double get goldSoldFine => _totals.goldSoldFine;
  double get silverSoldFine => _totals.silverSoldFine;
  double get platSoldFine => _totals.platinumSoldFine;
  double get diaSoldFine => _totals.diamondSoldFine;
  double get goldJamaFine => _totals.goldJamaFine;
  double get silverJamaFine => _totals.silverJamaFine;
  double get platJamaFine => _totals.platinumJamaFine;
  double get diaJamaFine => _totals.diamondJamaFine;
  double get goldNetFine => _totals.goldNetFine;
  double get silverNetFine => _totals.silverNetFine;
  double get platNetFine => _totals.platinumNetFine;
  double get diaNetFine => _totals.diamondNetFine;
  double get goldBhawAmt => _totals.goldBhawAmount;
  double get silverBhawAmt => _totals.silverBhawAmount;
  double get platBhawAmt => _totals.platinumBhawAmount;
  double get diaBhawAmt => _totals.diamondBhawAmount;
  double get goldMakingCharge => _totals.goldMakingCharge;
  double get silverMakingCharge => _totals.silverMakingCharge;
  double get platinumMakingCharge => _totals.platinumMakingCharge;
  double get diamondMakingCharge => _totals.diamondMakingCharge;
  double get totalMakingCharge => _totals.totalMakingCharge;
  double get grossAmount => _totals.grossAmount;
  double get discountAmount => _totals.discountAmount;
  double get taxableAmount => _totals.taxableAmount;
  double get goldGst => _totals.goldGst;
  double get silverGst => _totals.silverGst;
  double get platinumGst => _totals.platinumGst;
  double get diamondGst => _totals.diamondGst;
  PosMetalTaxBreakdown metalTaxBreakdown(MetalType metal) =>
      _totals.metalTaxBreakdowns[metal] ?? PosMetalTaxBreakdown.zero;
  double get totalGst => _totals.totalGst;
  double get cgst => _totals.cgst;
  double get sgst => _totals.sgst;
  double get outputCgst => isInterStateSupplyPreview ? 0.0 : _totals.cgst;
  double get outputSgst => isInterStateSupplyPreview ? 0.0 : _totals.sgst;
  double get outputIgst => isInterStateSupplyPreview ? _totals.totalGst : 0.0;
  double get grandTotal => _totals.grandTotal;
  double get roundOffAmount => _totals.roundOffAmount;
  double get finalPayableAmount => _totals.finalPayableAmount;
  double get discountInputAmount => _discountInput;
  Map<MetalType, double> get metalDiscounts => _effectiveMetalDiscounts;

  void setMetalDiscount(MetalType metal, double amount) =>
      _setMetalDiscount(metal, amount);

  double get cashPaidAmount => _totals.cashPaidAmount;
  double get upiPaidAmount => _totals.upiPaidAmount;
  double get cardPaidAmount => _totals.cardPaidAmount;
  double get advancePaidAmount => _totals.advancePaidAmount;
  double get totalPaid => _totals.totalPaid;
  double get balanceDue => _totals.balanceDue;
  double get changeReturnAmount => _totals.changeReturnAmount;

  bool get hasChangeReturn => changeReturnAmount > _invoiceAmountTolerance;
  bool get hasConfirmedChangeReturn => _hasConfirmedChangeReturn;
  double get invoiceTotalPaid => _totals.invoiceTotalPaid;
  double get invoiceBalanceDue => _totals.invoiceBalanceDue;

  List<MetalType> get presentPaymentAllocationMetals =>
      _presentPaymentAllocationMetals;

  Set<MetalType> get settleFirstMetals => _effectiveSettleFirstMetals;

  List<PosInvoiceMetalPaymentAllocation> get metalPaymentAllocations =>
      _metalPaymentAllocations;

  bool get shouldShowMetalPaymentAllocation {
    return presentPaymentAllocationMetals.length > 1;
  }

  bool get isManualMetalSettlement => _manualMetalSettlement;
  Map<MetalType, double> get manualPaidByMetal =>
      Map.unmodifiable(_manualPaidByMetal);

  void setManualMetalSettlement(bool manual) =>
      _setManualMetalSettlement(manual);

  void setManualMetalPaid(MetalType metal, double amount) =>
      _setManualMetalPaid(metal, amount);

  String? get metalSettlementError => _metalSettlementError;

  PaymentMode? get changeCreditSourcePaymentMode {
    return _totals.changeCreditSourcePaymentMode;
  }

  bool canReturnChangeWith(RefundMethod method) => _canReturnChangeWith(method);

  void setChangeReturnMethod(RefundMethod? method) =>
      _setChangeReturnMethod(method);

  void toggleSettleFirstMetal(MetalType metal) =>
      _toggleSettleFirstMetal(metal);

  void clearMetalSettlementPreferences() => _clearMetalSettlementPreferences();

  static const double _invoiceWeightTolerance = 0.0005;
  static const double _invoiceAmountTolerance = 0.005;

  bool get hasBillableInvoiceItems =>
      saleItems.any(_isBillableSaleItem) ||
      tradeInItems.any(_isBillableTradeInItem);

  Future<PosStockLinkIssue?> validateStockLinkReadiness() =>
      _validateStockLinkReadiness();

  PosQuickStockIntakeModel quickStockDraftForRow({
    required int rowIndex,
    required double wastagePercent,
    required double purchaseRate,
    required String huid,
    required int? supplierId,
    required String supplierName,
    String? purityLabel,
  }) =>
      _quickStockDraftForRow(
          rowIndex: rowIndex,
          wastagePercent: wastagePercent,
          purchaseRate: purchaseRate,
          huid: huid,
          supplierId: supplierId,
          supplierName: supplierName,
          purityLabel: purityLabel);

  Future<void> quickAddStockForSaleRow(PosQuickStockIntakeModel intake) =>
      _quickAddStockForSaleRow(intake);

  String? validateInvoiceReadiness() => _validateInvoiceReadiness();

  void focusFirstInvoiceIssue() => _focusFirstInvoiceIssue();

  void focusSaleItemDescription(int rowIndex) =>
      _focusSaleItemDescription(rowIndex);

  void addNewSaleItem() => _addNewSaleItem();

  void removeSaleItem(int index) => _removeSaleItem(index);

  void removeActiveItem() => _removeActiveItem();

  void addTradeInItem() => _addTradeInItem();

  void removeTradeInItem(int index) => _removeTradeInItem(index);

  void toggleTradeInMode(TradeInAdjustMode mode) => _toggleTradeInMode(mode);

  void setCustomerMetalSettlementType(CustomerMetalSettlementType type) =>
      _setCustomerMetalSettlementType(type);

  void toggleBillingMode(BillingMode mode) => _toggleBillingMode(mode);

  void toggleBillType(BillType type) => _toggleBillType(type);

  void toggleGstPricingMode(GstPricingMode mode) => _toggleGstPricingMode(mode);

  void toggleDiscountType(DiscountType type) => _toggleDiscountType(type);

  // --- HOLD INVOICE SYSTEM LOGIC ---
  final List<PosHoldBillModel> heldBills = [];

  bool get canHoldCurrentBill => _canHoldCurrentBill;

  bool get hasDraftSaleInput => _hasDraftSaleInput;

  //  Promise date is carried from the billing panel to the invoice.
  DateTime? promiseDate;

  void setPromiseDate(DateTime? date) => _setPromiseDate(date);

  Future<void> selectCustomerById(int customerId) =>
      _restoreSelectedCustomer(customerId);

  bool holdCurrentBill() => _holdCurrentBill();

  void resumeBill(String holdId) => _resumeBill(holdId);

  void deleteHeldBill(String holdId) => _deleteHeldBill(holdId);

  void clearEntirePOS({
    bool isHolding = false,
    bool refreshInvoicePreview = true,
  }) =>
      _clearEntirePOS(
          isHolding: isHolding, refreshInvoicePreview: refreshInvoicePreview);

  @override
  void dispose() {
    _isDisposed = true;
    _taxConfigSubscription?.cancel();
    _descSearchTimer?.cancel(); //  Cancel any pending debounce timer.
    _huidSearchTimer?.cancel();
    clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
    //  The shared database instance must remain open for the app lifecycle.
    // AppDatabase is a Dart singleton. Calling close() here was shutting
    // down the ENTIRE app's database whenever the POS screen was exited.
    // Singleton databases must never be manually closed mid-session.
    _disposeInputs();
    super.dispose();
  }
}
