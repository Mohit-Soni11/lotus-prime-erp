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

class PosStockLinkIssue {
  final int rowIndex;
  final String message;
  final PosStockLinkIssueType type;

  const PosStockLinkIssue({
    required this.rowIndex,
    required this.message,
    this.type = PosStockLinkIssueType.availableButUnlinked,
  });
}

enum PosStockLinkIssueType {
  availableButUnlinked,
  missingStock,
}

class PosBillingController extends ChangeNotifier {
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

  // --- GLOBAL CONFIG ---
  //  Shop name is loaded from the active shop setup.
  String shopName = "";
  String _shopStateCode = '';
  String _shopStateName = '';
  String _placeOfSupplyStateCode = '';

  String get shopStateCode => _shopStateCode;
  String get shopStateName => _shopStateName;
  bool get isB2BBilling => billingMode == BillingMode.wholesale;
  bool get isGstInvoice => SalesInvoiceTaxPolicy.appliesGst(billType);
  bool get isB2BTaxInvoice => isB2BBilling && isGstInvoice;
  String get placeOfSupplyStateCode {
    final resolved = GstJurisdictionResolver.firstStateCode([
      _placeOfSupplyStateCode,
      selectedCustomer?.gstNumber,
      selectedCustomer?.state,
      cityCtrl.text,
      _shopStateCode,
    ]);
    return resolved;
  }

  String get placeOfSupplyName => GstJurisdictionResolver.firstText([
        GstJurisdictionResolver.canonicalStateName(placeOfSupplyStateCode),
        selectedCustomer?.state,
        _shopStateName,
      ]);

  GstJurisdiction get _gstJurisdictionPreview =>
      GstJurisdictionResolver.resolve(
        shopGstin: '',
        shopStateCode: _shopStateCode,
        shopStateName: _shopStateName,
        customerGstin: gstCtrl.text,
        customerStateCode: placeOfSupplyStateCode,
        customerStateName: placeOfSupplyName,
        placeOfSupply: placeOfSupplyName,
      );

  bool get isInterStateSupplyPreview {
    final jurisdiction = _gstJurisdictionPreview;
    return jurisdiction.isResolved && jurisdiction.isInterState;
  }

  String get gstJurisdictionLabel {
    final jurisdiction = _gstJurisdictionPreview;
    if (!jurisdiction.isResolved) return 'Shop GST state pending';
    return jurisdiction.isInterState
        ? 'Inter-state supply: IGST'
        : 'Intra-state supply: CGST + SGST';
  }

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
  final ShopSetupRepository _shopRepo = ShopSetupRepository();
  final PosStockLookupRepository _stockLookupRepo = PosStockLookupRepository();
  final MetalRateQuoteService _rateQuoteService = MetalRateQuoteService();
  final PosMetalPaymentAllocator _metalPaymentAllocator =
      const PosMetalPaymentAllocator();
  final Set<MetalType> _settleFirstMetals = <MetalType>{};
  final Map<MetalType, double> _metalDiscounts = <MetalType, double>{};
  final Map<MetalType, double> _manualPaidByMetal = <MetalType, double>{};
  bool _manualMetalSettlement = false;

  static const double _defaultJewelleryGstRate = 0.03;
  static const double _defaultMakingGstRate = 0.03;
  final Map<MetalType, double> _metalGstRates = {
    MetalType.gold: _defaultJewelleryGstRate,
    MetalType.silver: _defaultJewelleryGstRate,
    MetalType.platinum: _defaultJewelleryGstRate,
    MetalType.diamond: _defaultJewelleryGstRate,
  };
  double _makingGstRate = _defaultMakingGstRate;
  bool _roundOffGstAmount = true;
  List<HsnCodeModel> _hsnClassifications = defaultHsnCodeModels();
  PosTotals? _cachedTotals;

  Future<void> _initShopName() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final shopData = await _shopRepo.fetchExistingSetup(tenantId);
      if (_isDisposed) return;
      var shouldNotify = false;
      if (shopData != null) {
        final basicInfo = shopData['basic_info'] as Map<String, dynamic>?;
        if (basicInfo != null) {
          final brand = basicInfo['brand_display_name']?.toString() ?? '';
          final display = basicInfo['display_name']?.toString() ?? '';
          final name = brand.isNotEmpty ? brand : display;
          if (name.isNotEmpty) {
            shopName = name.trim();
            shouldNotify = true;
          }
        }
        final addressData = shopData['address'] as Map<String, dynamic>?;
        final taxData = shopData['tax_compliance'] as Map<String, dynamic>?;
        final rawState = addressData?['state']?.toString() ?? '';
        final rawGstin = taxData?['gstin']?.toString() ?? '';
        final stateCode = GstJurisdictionResolver.firstStateCode([
          taxData?['state_code']?.toString(),
          rawGstin,
          rawState,
        ]);
        final stateName = GstJurisdictionResolver.firstText([
          GstJurisdictionResolver.canonicalStateName(stateCode),
          rawState,
        ]);
        if (_shopStateCode != stateCode || _shopStateName != stateName) {
          _shopStateCode = stateCode;
          _shopStateName = stateName;
          shouldNotify = true;
        }
        _ensureDefaultPlaceOfSupply(notify: false);
      }
      if (shouldNotify) {
        notifyListeners();
      }
    } catch (_) {
      // Keep the default name when shop setup cannot be loaded.
    }
  }

  Future<void> _loadTaxGstConfig() async {
    try {
      final config = await _db.taxGstDao.fetchConfig();
      if (_isDisposed) return;
      final slabs = gstSlabListFromJson(config?.gstSlabsJson);
      _hsnClassifications = hsnListFromJson(config?.hsnCodesJson).map((code) {
        for (final slab in slabs) {
          if (slab.category.toLowerCase() == code.category.toLowerCase()) {
            return code.copyWith(gstRate: slab.rate);
          }
        }
        return code;
      }).toList(growable: false);
      if (_shopStateCode.isEmpty &&
          config?.stateCode?.trim().isNotEmpty == true) {
        _shopStateCode = config!.stateCode!.trim();
        _shopStateName =
            GstJurisdictionResolver.canonicalStateName(_shopStateCode);
        _ensureDefaultPlaceOfSupply(notify: false);
      }
      _metalGstRates[MetalType.gold] =
          _rateForCategory(slabs, const ['gold'], _defaultJewelleryGstRate);
      _metalGstRates[MetalType.silver] =
          _rateForCategory(slabs, const ['silver'], _defaultJewelleryGstRate);
      _metalGstRates[MetalType.platinum] =
          _rateForCategory(slabs, const ['platinum'], _defaultJewelleryGstRate);
      _metalGstRates[MetalType.diamond] = _rateForCategory(
        slabs,
        const ['diamond', 'gemstone'],
        _defaultJewelleryGstRate,
      );
      _makingGstRate =
          _rateForCategory(slabs, const ['making'], _defaultMakingGstRate);
      _roundOffGstAmount = config?.roundOffGstAmount ?? true;
      notifyListeners();
    } catch (_) {
      // Keep default GST rates when the settings table is unavailable.
    }
  }

  double _rateForCategory(
    List<GstSlabModel> slabs,
    List<String> keywords,
    double fallback,
  ) {
    for (final slab in slabs) {
      final category = slab.category.toLowerCase();
      if (keywords.any((keyword) => category.contains(keyword))) {
        return _parseGstRate(slab.rate, fallback);
      }
    }
    return fallback;
  }

  double _parseGstRate(String label, double fallback) {
    final normalized = label.replaceAll('%', '').trim();
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed < 0) {
      return fallback;
    }
    return parsed / 100;
  }

  List<PosGstClassificationLine> get gstClassificationLines {
    return const PosGstClassificationResolver().resolve(
      saleItems: saleItems,
      hsnCodes: _hsnClassifications,
    );
  }

  String? invoiceHsnCodeForMetal(MetalType metal) {
    return const PosGstClassificationResolver().invoiceHsnForMetal(
      metal: metal,
      hsnCodes: _hsnClassifications,
    );
  }

  String get jewelleryGstRateLabel {
    final activeRates = <double>{};
    if (totalGoldWt > 0 || goldNetFine != 0) {
      activeRates
          .add(_metalGstRates[MetalType.gold] ?? _defaultJewelleryGstRate);
    }
    if (totalSilverWt > 0 || silverNetFine != 0) {
      activeRates
          .add(_metalGstRates[MetalType.silver] ?? _defaultJewelleryGstRate);
    }
    if (totalPlatinumWt > 0 || platNetFine != 0) {
      activeRates
          .add(_metalGstRates[MetalType.platinum] ?? _defaultJewelleryGstRate);
    }
    if (totalDiamondWt > 0 || diaNetFine != 0) {
      activeRates
          .add(_metalGstRates[MetalType.diamond] ?? _defaultJewelleryGstRate);
    }
    if (activeRates.length == 1) {
      return _formatRateLabel(activeRates.first);
    }
    if (activeRates.length > 1) return 'Mixed rates';
    return _formatRateLabel(_defaultJewelleryGstRate);
  }

  String get halfJewelleryGstRateLabel {
    final rate = _parsePercentLabel(jewelleryGstRateLabel);
    if (rate == null) {
      return 'Mixed rates';
    }
    return _formatRateLabel(rate / 2);
  }

  String get makingGstRateLabel => _formatRateLabel(_makingGstRate);

  String metalGstRateLabel(MetalType metal) =>
      _formatRateLabel(_metalGstRates[metal] ?? _defaultJewelleryGstRate);

  String _formatRateLabel(double decimalRate) {
    final percent = decimalRate * 100;
    final fixed = percent.toStringAsFixed(percent % 1 == 0 ? 0 : 2);
    return '$fixed%';
  }

  double? _parsePercentLabel(String label) {
    final parsed = double.tryParse(label.replaceAll('%', '').trim());
    if (parsed == null) {
      return null;
    }
    return parsed / 100;
  }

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

  bool get canQuickAddCustomer {
    if (selectedCustomer != null) return false;
    final cleanMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final hasName = nameCtrl.text.trim().isNotEmpty;
    final hasValidPendingMobile =
        cleanMobile.length == 10 && _pendingQuickAddMobile == cleanMobile;
    return hasValidPendingMobile || (customerNotFound && hasName);
  }

  Future<void> searchCustomersByName(String query) async {
    final term = query.toLowerCase().trim();

    //  Search begins as soon as the field contains a value.
    if (term.isEmpty) {
      customerSuggestions = [];
      customerNotFound = false;
      notifyListeners();
      return;
    }

    // Skip lookup when a customer is already selected.
    if (selectedCustomer != null) return;

    try {
      // Load customers from the local database.
      final rows = await _db.select(_db.customers).get();
      if (_isDisposed) return;

      // Mobile input uses substring matching.
      // Name input uses fuzzy matching.
      final bool isNumeric = RegExp(r'^\d+$').hasMatch(term);

      List<Customer> matched;

      if (isNumeric) {
        //  Match customer mobile numbers by substring.
        matched = rows
            .where((row) => CustomerContactValue.displayMobile(row.mobile)
                .toLowerCase()
                .contains(term))
            .toList();
        final exactMobileExists = rows.any(
          (row) => CustomerContactValue.displayMobile(row.mobile) == term,
        );
        _pendingQuickAddMobile =
            term.length == 10 && !exactMobileExists ? term : '';
      } else {
        //  Match customer names using fuzzy search.
        matched = FuzzySearchHelper.searchObjects(
          items: rows,
          query: term,
          getSearchText: (row) =>
              '${row.name} ${CustomerContactValue.displayMobile(row.mobile)}',
          maxResults: 8,
          threshold: 0.30,
        );
      }

      customerSuggestions =
          matched.map(_customerListItemFromRow).toList(growable: false);

      //  Show the not-found state when no customers match.
      customerNotFound =
          customerSuggestions.isEmpty || _pendingQuickAddMobile.isNotEmpty;
    } catch (e) {
      customerSuggestions = [];
      customerNotFound = false;
    }
    notifyListeners();
  }

  void selectCustomer(CustomerListItemModel customer) {
    selectedCustomer = customer;
    nameCtrl.text = customer.name;
    mobileCtrl.text = customer.mobile;
    cityCtrl.text = customer.city;
    panCtrl.text = customer.panCardNumber;
    gstCtrl.text = customer.gstNumber.trim().toUpperCase();
    _setPlaceOfSupplyFromCustomer(
      stateText: customer.state,
      gstin: customer.gstNumber,
      notify: false,
    );
    customerSuggestions = [];
    customerNotFound = false;
    _pendingQuickAddMobile = '';
    customerHistory = null;
    notifyListeners();

    //  Fetch customer history in the background.
    _fetchCustomerHistory(customer.id);
  }

  Future<void> selectCustomerByMobile(String mobile) async {
    final digitsOnly = mobile.replaceAll(RegExp(r'[^0-9]'), '');
    final cleanMobile = digitsOnly.length > 10
        ? digitsOnly.substring(digitsOnly.length - 10)
        : digitsOnly;
    if (cleanMobile.isEmpty) {
      return;
    }

    try {
      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.mobile.equals(cleanMobile)))
          .getSingleOrNull();
      if (_isDisposed) return;
      if (row == null) {
        await searchCustomersByName(cleanMobile);
        return;
      }
      selectCustomer(_customerListItemFromRow(row));
    } catch (_) {
      await searchCustomersByName(cleanMobile);
    }
  }

  Future<bool> quickCreateCustomer() async {
    final enteredName = nameCtrl.text.trim();
    final enteredMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final enteredAddress = cityCtrl.text.trim();

    if (enteredName.isEmpty && enteredMobile.isEmpty) {
      return false;
    }
    if (enteredMobile.isNotEmpty && enteredMobile.length != 10) {
      return false;
    }

    try {
      if (enteredMobile.isNotEmpty) {
        final existing = await (_db.select(_db.customers)
              ..where((tbl) => tbl.mobile.equals(enteredMobile)))
            .getSingleOrNull();
        if (existing != null) {
          selectCustomer(_customerListItemFromRow(existing));
          return true;
        }
      }

      final displayName = enteredName.isNotEmpty
          ? enteredName
          : 'Customer ${enteredMobile.substring(enteredMobile.length - 4)}';
      final mobileValue = CustomerContactValue.storageMobile(enteredMobile);

      final id = await _db.into(_db.customers).insert(
            CustomersCompanion(
              name: Value(displayName),
              firstName: Value(displayName),
              mobile: Value(mobileValue),
              city: Value(enteredAddress.isEmpty ? null : enteredAddress),
              addressLine1:
                  Value(enteredAddress.isEmpty ? null : enteredAddress),
              state:
                  Value(placeOfSupplyName.isEmpty ? null : placeOfSupplyName),
              panNumber: Value(_nullableUpper(panCtrl.text)),
              gstNumber: Value(_nullableUpper(gstCtrl.text)),
              type: const Value('Standard'),
              customerTier: const Value('Standard'),
              notes: enteredMobile.isEmpty
                  ? const Value(
                      'Created from New Sales quick add without mobile number.')
                  : const Value.absent(),
            ),
          );

      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(id)))
          .getSingleOrNull();
      if (row == null) return false;

      selectedCustomer = CustomerListItemModel(
        id: row.id,
        name: row.name,
        mobile: CustomerContactValue.displayMobile(row.mobile),
        city: _customerAddressSummary(row),
        state: row.state ?? '',
        gstNumber: row.gstNumber ?? '',
        panNumber: row.panNumber ?? '',
        idProofType: row.idProofType ?? '',
        idProofNumber: row.idProofNumber ?? '',
        type: CustomerType.fromString(row.type),
        billCount: 0,
        createdAt: row.createdAt,
        initials: CustomerListItemModel.buildInitials(row.name),
      );
      nameCtrl.text = selectedCustomer!.name;
      mobileCtrl.text = selectedCustomer!.mobile;
      cityCtrl.text = selectedCustomer!.city;
      customerSuggestions = [];
      customerNotFound = false;
      _pendingQuickAddMobile = '';
      customerHistory = null;
      notifyListeners();
      unawaited(_fetchCustomerHistory(row.id));
      return true;
    } catch (_) {
      return false;
    }
  }

  CustomerListItemModel _customerListItemFromRow(Customer row) {
    final name = row.name;
    return CustomerListItemModel(
      id: row.id,
      name: name,
      mobile: CustomerContactValue.displayMobile(row.mobile),
      city: _customerAddressSummary(row),
      state: row.state ?? '',
      gstNumber: row.gstNumber ?? '',
      panNumber: row.panNumber ?? '',
      idProofType: row.idProofType ?? '',
      idProofNumber: row.idProofNumber ?? '',
      type: CustomerType.fromString(row.type),
      billCount: 0,
      createdAt: row.createdAt,
      initials: CustomerListItemModel.buildInitials(name),
    );
  }

  String _customerAddressSummary(Customer row) {
    final parts = <String>[
      row.addressLine1 ?? '',
      row.addressLine2 ?? '',
      row.city ?? '',
      row.state ?? '',
      row.pincode ?? '',
      row.country.trim().toLowerCase() == 'india' ? '' : row.country,
    ];
    final uniqueParts = <String>[];
    for (final part in parts) {
      final clean = part.trim();
      if (clean.isNotEmpty && !uniqueParts.contains(clean)) {
        uniqueParts.add(clean);
      }
    }
    return uniqueParts.join(', ');
  }

  String? _nullableUpper(String value) {
    final clean = value.trim().toUpperCase();
    return clean.isEmpty ? null : clean;
  }

  void _ensureDefaultPlaceOfSupply({required bool notify}) {
    if (_placeOfSupplyStateCode.isNotEmpty) return;
    _applyPlaceOfSupplyStateCode(_shopStateCode, notify: notify);
  }

  void _setPlaceOfSupplyFromCustomer({
    required String stateText,
    required String gstin,
    required bool notify,
  }) {
    final code = GstJurisdictionResolver.firstStateCode([
      gstin,
      stateText,
      _shopStateCode,
    ]);
    _applyPlaceOfSupplyStateCode(code, notify: notify);
  }

  void _setPlaceOfSupplyFromSnapshot({
    required String? stateCode,
    required String? placeOfSupply,
    required bool notify,
  }) {
    final code = GstJurisdictionResolver.firstStateCode([
      stateCode,
      placeOfSupply,
      _shopStateCode,
    ]);
    _applyPlaceOfSupplyStateCode(code, notify: notify);
  }

  void _syncPlaceOfSupplyFromGstin() {
    final code = GstJurisdictionResolver.stateCodeFromGstin(gstCtrl.text);
    if (code.isEmpty || code == _placeOfSupplyStateCode) return;
    _applyPlaceOfSupplyStateCode(code, notify: true);
  }

  void _applyPlaceOfSupplyStateCode(String code, {required bool notify}) {
    final cleanCode = GstJurisdictionResolver.stateCodeFromText(code);
    if (cleanCode.isEmpty) return;
    if (_placeOfSupplyStateCode == cleanCode) {
      return;
    }
    _placeOfSupplyStateCode = cleanCode;
    if (notify) {
      notifyListeners();
    }
  }

  //  Fetch bill history, outstanding balance, and last visit details.
  Future<void> _fetchCustomerHistory(int customerId) async {
    isLoadingHistory = true;
    notifyListeners();
    try {
      final profile = await _profileRepo.fetchProfile(customerId);
      if (_isDisposed) return;
      customerHistory = profile;
    } catch (_) {
      customerHistory = null;
    }
    isLoadingHistory = false;
    notifyListeners();
  }

  Future<void> refreshSelectedCustomerHistory() async {
    final customerId = selectedCustomer?.id ?? customerHistory?.id;
    if (customerId == null) return;
    await _fetchCustomerHistory(customerId);
  }

  void clearCustomerSuggestions() {
    customerSuggestions = [];
    customerNotFound = false;
    _pendingQuickAddMobile = '';
    notifyListeners();
  }

  // ==========================================
  // ITEM DESCRIPTION SUGGESTIONS FEATURE
  // Stock-linked lookup for description and HUID.
  // Suggestions are filtered by the selected metal and only show available
  // stock. Selecting one snapshot autofills the row safely.
  // ==========================================
  List<PosStockLookupModel> _descriptionSuggestions = [];
  List<PosStockLookupModel> _huidSuggestions = [];
  int _descSuggestionRowIndex = -1;
  int _huidSuggestionRowIndex = -1;
  bool _isApplyingStockSuggestion = false;
  Timer? _descSearchTimer;
  Timer? _huidSearchTimer;

  Future<void> searchDescriptions(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) async {
    _descSearchTimer?.cancel();
    if (_isApplyingStockSuggestion) {
      return;
    }
    final term = query.toLowerCase().trim();
    if (term.isEmpty) {
      _descriptionSuggestions = [];
      _descSuggestionRowIndex = -1;
      notifyListeners();
      return;
    }
    _descSearchTimer = Timer(const Duration(milliseconds: 220), () async {
      try {
        _descriptionSuggestions = await _stockLookupRepo.searchByDescription(
          query: term,
          metal: metal,
          purityLabel: purityLabel,
        );
        if (_isDisposed) return;
        _descSuggestionRowIndex = rowIndex;
      } catch (_) {
        _descriptionSuggestions = [];
        _descSuggestionRowIndex = -1;
      }
      notifyListeners();
    });
  }

  Future<void> searchHuids(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) async {
    _huidSearchTimer?.cancel();
    if (_isApplyingStockSuggestion) {
      return;
    }
    final term = query.toLowerCase().trim();
    if (term.isEmpty) {
      _huidSuggestions = [];
      _huidSuggestionRowIndex = -1;
      notifyListeners();
      return;
    }
    _huidSearchTimer = Timer(const Duration(milliseconds: 120), () async {
      try {
        _huidSuggestions = await _stockLookupRepo.searchByHuid(
          query: term,
          metal: metal,
          purityLabel: purityLabel,
        );
        if (_isDisposed) return;
        _huidSuggestionRowIndex = rowIndex;
      } catch (_) {
        _huidSuggestions = [];
        _huidSuggestionRowIndex = -1;
      }
      notifyListeners();
    });
  }

  List<PosStockLookupModel> getDescSuggestionsForRow(int rowIndex) {
    if (_descSuggestionRowIndex == rowIndex) return _descriptionSuggestions;
    return const [];
  }

  List<PosStockLookupModel> getHuidSuggestionsForRow(int rowIndex) {
    if (_huidSuggestionRowIndex == rowIndex) return _huidSuggestions;
    return const [];
  }

  void clearDescriptionSuggestions() {
    _descSearchTimer?.cancel();
    _descriptionSuggestions = [];
    _descSuggestionRowIndex = -1;
    notifyListeners();
  }

  void clearHuidSuggestions() {
    _huidSearchTimer?.cancel();
    _huidSuggestions = [];
    _huidSuggestionRowIndex = -1;
    notifyListeners();
  }

  void clearAllStockSuggestions() {
    _descSearchTimer?.cancel();
    _huidSearchTimer?.cancel();
    _descriptionSuggestions = [];
    _huidSuggestions = [];
    _descSuggestionRowIndex = -1;
    _huidSuggestionRowIndex = -1;
    notifyListeners();
  }

  Future<void> tryAutofillByHuid(int rowIndex) async {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }

    final item = saleItems[rowIndex];
    final query = item.primaryHuidText;
    if (query.isEmpty) {
      return;
    }

    final match = await _stockLookupRepo.findExactByHuid(
      query: query,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
    );
    if (_isDisposed || match == null) {
      return;
    }

    applyStockSuggestionToRow(
      rowIndex: rowIndex,
      suggestion: match,
    );
  }

  Future<void> resolvePendingHuidStockSelections() async {
    for (var rowIndex = 0; rowIndex < saleItems.length; rowIndex++) {
      final item = saleItems[rowIndex];
      if (item.hasLinkedStock) {
        continue;
      }

      final query = item.primaryHuidText;
      if (query.isEmpty) {
        continue;
      }

      final match = await _stockLookupRepo.findExactByHuid(
        query: query,
        metal: item.metal,
        purityLabel: item.purityCtrl.text,
      );
      if (_isDisposed || match == null) {
        continue;
      }

      applyStockSuggestionToRow(
        rowIndex: rowIndex,
        suggestion: match,
      );
    }
  }

  void applyStockSuggestionToRow({
    required int rowIndex,
    required PosStockLookupModel suggestion,
  }) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }

    final item = saleItems[rowIndex];
    clearAllStockSuggestions();
    _isApplyingStockSuggestion = true;
    try {
      item.updateMetal(suggestion.metal);
      item.setStoredUnitProfile(_unitProfileForStockSuggestion(suggestion));
      item.setInvoiceUnitLabel(null);
      item.descCtrl.text = suggestion.itemName.trim().isEmpty
          ? suggestion.sku
          : suggestion.itemName;
      item.pcsCtrl.text = item.unitProfile.defaultPieceCount.toString();
      item.purityCtrl.text = _displayPurityForSuggestion(suggestion);
      item.clearMasterRateIfOwned();
      item.makingCtrl.clear();
      final shouldAutofillWeight =
          _shouldAutofillWeightForStockSuggestion(suggestion);
      item.applyStockReferenceSnapshot(
        huids: suggestion.huids.isNotEmpty
            ? suggestion.huids
            : [suggestion.huid?.trim() ?? ''],
        grossWeight: shouldAutofillWeight ? suggestion.grossWeight : 0,
        lessWeight: shouldAutofillWeight ? suggestion.lessWeight : 0,
        stockItemId: suggestion.stockItemId,
        stockUnitId: suggestion.stockUnitId,
        stockUnitCost: suggestion.unitCost,
        sku: suggestion.sku,
      );
      activeRowIndex = rowIndex;
    } finally {
      _isApplyingStockSuggestion = false;
    }
    clearAllStockSuggestions();
    unawaited(applySaleItemMasterRate(item, force: true));
  }

  bool _shouldAutofillWeightForStockSuggestion(
    PosStockLookupModel suggestion,
  ) {
    final unitLabel = suggestion.quantityUnitLabel.trim().toLowerCase();
    return unitLabel != 'packet' &&
        unitLabel != 'pack' &&
        unitLabel != 'lot' &&
        unitLabel != 'bulk';
  }

  PosItemUnitProfile _unitProfileForStockSuggestion(
    PosStockLookupModel suggestion,
  ) {
    return switch (suggestion.quantityUnitLabel.trim().toLowerCase()) {
      'pair' => PosItemUnitProfile.pair,
      'set' => PosItemUnitProfile.set,
      'packet' || 'pack' => PosItemUnitProfile.packet,
      'lot' || 'bulk' => PosItemUnitProfile.lot,
      _ => PosItemUnitProfile.pieces,
    };
  }

  String _displayPurityForSuggestion(PosStockLookupModel suggestion) {
    final raw = suggestion.purity.trim().toUpperCase();
    return switch (raw.replaceAll(' ', '')) {
      '75' ||
      '75.0' ||
      '75.00' =>
        suggestion.metal == MetalType.silver ? '750' : '18KT',
      '70' ||
      '70.0' ||
      '70.00' =>
        suggestion.metal == MetalType.silver ? '700' : raw,
      '91.67' || '91.6' || '91.60' => '22KT',
      '99.9' ||
      '99.90' ||
      '999' =>
        suggestion.metal == MetalType.silver ? '999' : '24KT',
      '92.5' || '92.50' => '925',
      '80' || '80.0' || '80.00' => '800',
      _ => raw,
    };
  }

  Future<void> applySaleItemMasterRate(
    SaleItemModel item, {
    bool force = false,
  }) async {
    final metalSnapshot = item.metal;
    final puritySnapshot = item.purityCtrl.text.trim();
    final quote = await _rateQuoteService.sellingQuote(
      metal: _rateMetalFromSales(metalSnapshot),
      purityLabel: puritySnapshot,
    );

    if (_isDisposed ||
        !saleItems.contains(item) ||
        item.metal != metalSnapshot ||
        item.purityCtrl.text.trim() != puritySnapshot) {
      return;
    }

    if (quote == null || !quote.hasRate) {
      if (force) {
        item.clearMasterRateIfOwned();
        item.clearMasterMakingIfOwned();
      }
      return;
    }

    final changed = item.applyMasterRate(
      rate: quote.billingRate,
      sourceLabel: quote.rateSourceLabel,
      force: force,
    );

    if (billingMode == BillingMode.retail) {
      item.applyMasterMaking(
        makingPercent: quote.makingChargePercent,
        makingPerGram: quote.makingChargePerGram,
        sourceLabel: quote.rateSourceLabel,
      );
    }

    if (changed) {
      notifyListeners();
    }
  }

  Future<void> applyTradeInMasterBuyRate(
    TradeInItemModel item, {
    bool force = false,
  }) async {
    final metalSnapshot = item.metal;
    final purityText = item.purityCtrl.text.trim();
    final purityPercent = item.purityPercent;
    final quote = await _rateQuoteService.buyingQuote(
      metal: _rateMetalFromSales(metalSnapshot),
      purityLabel: purityText.isEmpty ? null : purityText,
      purityPercent: purityText.isEmpty ? null : purityPercent,
    );

    if (_isDisposed ||
        !tradeInItems.contains(item) ||
        item.metal != metalSnapshot ||
        item.purityCtrl.text.trim() != purityText) {
      return;
    }

    if (quote == null || !quote.hasRate) {
      if (force) {
        item.clearMasterRateIfOwned();
      }
      return;
    }

    final changed = item.applyMasterRate(
      rate: quote.billingRate,
      sourceLabel: quote.rateSourceLabel,
      force: force,
    );
    if (changed) {
      notifyListeners();
    }
  }

  Future<void> _prefillWholesaleBhawFromMaster({bool force = false}) async {
    final quotes = await _rateQuoteService.defaultSellingQuotes();
    if (_isDisposed) return;
    _setBhawIfEmpty(
      goldBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.gold]),
      force: force,
    );
    _setBhawIfEmpty(
      silverBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.silver]),
      force: force,
    );
    _setBhawIfEmpty(
      platBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.platinum]),
      force: force,
    );
    _setBhawIfEmpty(
      diaBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.diamond]),
      force: force,
    );
  }

  void _setBhawIfEmpty(
    TextEditingController controller,
    double value, {
    bool force = false,
  }) {
    if (value <= 0) {
      return;
    }
    if (!force && controller.text.trim().isNotEmpty) {
      return;
    }
    final formatted = _formatRateInput(value);
    controller.text = formatted;
    controller.selection = TextSelection.collapsed(offset: formatted.length);
  }

  double _wholesaleBhawInput(MetalRateQuote? quote) {
    if (quote == null || !quote.hasRate) {
      return 0.0;
    }
    switch (quote.metal) {
      case MetalRateMetal.gold:
      case MetalRateMetal.platinum:
        return quote.ratePer10g;
      case MetalRateMetal.silver:
        return quote.marketRate;
      case MetalRateMetal.diamond:
        return quote.billingRate;
    }
  }

  MetalRateMetal _rateMetalFromSales(MetalType metal) {
    switch (metal) {
      case MetalType.gold:
        return MetalRateMetal.gold;
      case MetalType.silver:
        return MetalRateMetal.silver;
      case MetalType.platinum:
        return MetalRateMetal.platinum;
      case MetalType.diamond:
        return MetalRateMetal.diamond;
    }
  }

  String _formatRateInput(double value) {
    return PosNumberFormatter.compact(value);
  }

  // --- CORE STATES ---
  BillingMode billingMode = BillingMode.retail;
  BillType billType = SalesInvoiceTaxPolicy.defaultBillType;
  GstPricingMode gstPricingMode = SalesInvoiceTaxPolicy.defaultGstPricingMode;
  TradeInAdjustMode tradeInMode = TradeInAdjustMode.cashAdjust;
  CustomerMetalSettlementType customerMetalSettlementType =
      CustomerMetalSettlementType.exchangeAdjustment;
  DiscountType discountType = DiscountType.percentage;

  // --- SHARED DATA LISTS ---
  final List<SaleItemModel> saleItems = [];
  final List<TradeInItemModel> tradeInItems = [];

  // --- UI CONTROLLERS ---
  final ScrollController tableScrollCtrl = ScrollController();
  int activeRowIndex = -1;

  // --- CUSTOMER CONTROLLERS ---
  final TextEditingController mobileCtrl = TextEditingController();
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController cityCtrl = TextEditingController();
  final TextEditingController panCtrl = TextEditingController();
  final TextEditingController gstCtrl = TextEditingController();

  // --- PAYMENT CONTROLLERS ---
  final TextEditingController discountCtrl = TextEditingController();
  final TextEditingController cashCtrl = TextEditingController();
  final TextEditingController upiCtrl = TextEditingController();
  final TextEditingController cardCtrl = TextEditingController();
  int? upiBankAccountId;
  int? cardBankAccountId;
  int? refundBankAccountId;

  void setUpiBankAccount(int? accountId) {
    upiBankAccountId = accountId;
    notifyListeners();
  }

  void setCardBankAccount(int? accountId) {
    cardBankAccountId = accountId;
    notifyListeners();
  }

  void setRefundBankAccount(int? accountId) {
    refundBankAccountId = accountId;
    notifyListeners();
  }

  final TextEditingController advCtrl = TextEditingController();

  // --- WHOLESALE BHAW (RATE) CONTROLLERS ---
  final TextEditingController goldBhawCtrl = TextEditingController();
  final TextEditingController silverBhawCtrl = TextEditingController();
  final TextEditingController platBhawCtrl = TextEditingController();
  final TextEditingController diaBhawCtrl = TextEditingController();

  // --- CACHED INPUTS (For Zero-Lag UI) ---
  double _discountInput = 0.0;
  double _cashInput = 0.0;
  double _upiInput = 0.0;
  double _cardInput = 0.0;
  double _advInput = 0.0;
  RefundMethod? changeReturnMethod;

  double _goldBhawInput = 0.0;
  double _silverBhawInput = 0.0;
  double _platBhawInput = 0.0;
  double _diaBhawInput = 0.0;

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
    discountCtrl.addListener(() {
      _discountInput = _parseSafeNumber(discountCtrl.text);
      _clearChangeReturnMethod();
      notifyListeners();
    });
    cashCtrl.addListener(() {
      _cashInput = _parseSafeNumber(cashCtrl.text);
      _clearChangeReturnMethod();
      notifyListeners();
    });
    upiCtrl.addListener(() {
      _upiInput = _parseSafeNumber(upiCtrl.text);
      _clearChangeReturnMethod();
      notifyListeners();
    });
    cardCtrl.addListener(() {
      _cardInput = _parseSafeNumber(cardCtrl.text);
      _clearChangeReturnMethod();
      notifyListeners();
    });
    advCtrl.addListener(() {
      _advInput = _parseSafeNumber(advCtrl.text);
      _clearChangeReturnMethod();
      notifyListeners();
    });

    goldBhawCtrl.addListener(() {
      _goldBhawInput = _parseSafeNumber(goldBhawCtrl.text);
      notifyListeners();
    });
    silverBhawCtrl.addListener(() {
      _silverBhawInput = _parseSafeNumber(silverBhawCtrl.text);
      notifyListeners();
    });
    platBhawCtrl.addListener(() {
      _platBhawInput = _parseSafeNumber(platBhawCtrl.text);
      notifyListeners();
    });
    diaBhawCtrl.addListener(() {
      _diaBhawInput = _parseSafeNumber(diaBhawCtrl.text);
      notifyListeners();
    });
    gstCtrl.addListener(_syncPlaceOfSupplyFromGstin);
    if (initializeWorkspace) {
      unawaited(_prefillWholesaleBhawFromMaster());
    }
  }

  int? editingBillId;
  DateTime? editingBillDate;
  bool isLoadingEditBill = false;
  String? editLoadError;
  bool get isEditingExistingBill => editingBillId != null;

  int? convertedAdvanceOrderId;
  String? convertedAdvanceOrderNo;
  SaleItemModel? _convertedAdvanceSaleItem;
  bool isLoadingAdvanceConversion = false;
  String? advanceConversionError;
  bool get isConvertingAdvance => convertedAdvanceOrderId != null;

  Future<bool> initializeForEdit(int billId) async {
    isLoadingEditBill = true;
    editLoadError = null;
    notifyListeners();

    try {
      final details = await _checkoutRepo.fetchEditableBill(billId);
      if (_isDisposed) return false;
      if (details == null) {
        editLoadError = 'Sales bill could not be loaded for editing.';
        return false;
      }

      clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
      editingBillId = billId;

      final bill = details.bill;
      editingBillDate = bill.billDate;
      _committedInvoiceNumber = bill.billNo;
      billingMode = _billingModeFromDb(bill.billingMode);
      billType = _billTypeFromDb(bill.billType);
      gstPricingMode = _gstPricingModeFromDb(bill.gstPricingMode);
      tradeInMode = _tradeInModeFromDb(bill.tradeInMode);
      customerMetalSettlementType = details.tradeInItems.isEmpty
          ? CustomerMetalSettlementType.exchangeAdjustment
          : _customerMetalSettlementTypeFromDb(
              details.tradeInItems.first.settlementType,
            );
      discountType = DiscountType.flatAmount;
      promiseDate = bill.promiseDate;

      nameCtrl.text = bill.customerName ?? '';
      mobileCtrl.text = bill.mobile ?? '';
      cityCtrl.clear();
      _setPlaceOfSupplyFromSnapshot(
        stateCode: bill.customerStateCodeSnapshot,
        placeOfSupply: bill.placeOfSupplySnapshot,
        notify: false,
      );
      discountCtrl.text = _formatEditNumber(bill.discount);
      cashCtrl.text = _formatEditNumber(bill.cashPaid);
      upiCtrl.text = _formatEditNumber(bill.upiPaid);
      cardCtrl.text = _formatEditNumber(bill.cardPaid);
      final existingBankRows = await (_db.select(_db.bankTransactions)
            ..where((row) => row.referenceId.isIn([
                  '${bill.billNo}#UPI',
                  '${bill.billNo}#CARD',
                  '${bill.billNo}#CHANGE_RETURN#RETURN_UPI',
                ]))
            ..where((row) => row.isVoided.equals(false)))
          .get();
      for (final row in existingBankRows) {
        if (row.paymentMode == 'UPI' &&
            row.referenceId == '${bill.billNo}#UPI') {
          upiBankAccountId = row.accountId;
        }
        if (row.paymentMode == 'CARD' &&
            row.referenceId == '${bill.billNo}#CARD') {
          cardBankAccountId = row.accountId;
        }
        if (row.referenceType == 'CUSTOMER_CHANGE' &&
            row.referenceId?.endsWith('#RETURN_UPI') == true) {
          refundBankAccountId = row.accountId;
        }
      }
      advCtrl.text = _formatEditNumber(bill.advancePaid);

      if (bill.customerId != null) {
        await _restoreSelectedCustomer(bill.customerId);
      }
      _setPlaceOfSupplyFromSnapshot(
        stateCode: bill.customerStateCodeSnapshot,
        placeOfSupply: bill.placeOfSupplySnapshot,
        notify: false,
      );

      for (final row in details.items) {
        final item = SaleItemModel(
          metal: _metalFromDb(row.metalType),
          makingChargeType: _makingChargeTypeFromDb(row.makingChargeType),
          isLessPerPiece: row.lessWeightPerPiece,
        );
        item.addListener(_onChildItemChanged);
        final unitProfile = PosItemUnitProfile.fromStorageValue(
          row.quantityUnitCode,
        );
        if (unitProfile != null) {
          item.setStoredUnitProfile(unitProfile);
        }
        item.setInvoiceUnitLabel(row.quantityUnitDisplayName);
        item.descCtrl.text = row.itemName;
        item.pcsCtrl.text = row.quantity.toString();
        item.setHuidText(row.huid ?? '');
        item.purityCtrl.text = row.purity;
        item.grossCtrl.text = _formatEditNumber(row.grossWeight);
        item.lessCtrl.text = _formatEditNumber(row.lessWeight);
        item.rateCtrl.text = _formatEditNumber(row.rate);
        item.makingCtrl.text = _formatEditNumber(row.makingChargeInput);
        if (row.linkedStockItemId != null && row.linkedStockSku != null) {
          item.attachStockReference(
            stockItemId: row.linkedStockItemId!,
            stockUnitId: row.linkedStockUnitId,
            stockUnitCost: row.stockUnitCost,
            stockSnapshotNetWeight: row.netWeight,
            sku: row.linkedStockSku!,
          );
        }
        saleItems.add(item);
      }

      for (final row in details.tradeInItems) {
        final item = TradeInItemModel(metal: _metalFromDb(row.metalType));
        item.addListener(_onChildItemChanged);
        item.descCtrl.text = row.itemDescription;
        item.grossCtrl.text = _formatEditNumber(row.grossWeight);
        item.lessCtrl.text = _formatEditNumber(row.lessWeight);
        item.purityCtrl.text = _formatEditNumber(row.purity);
        item.rateCtrl.text = _formatEditNumber(row.rate);
        tradeInItems.add(item);
      }

      if (details.metalAllocations.isNotEmpty) {
        _metalDiscounts.addEntries(details.metalAllocations.map(
          (allocation) => MapEntry(allocation.metal, allocation.discountAmount),
        ));
        _settleFirstMetals.addAll(details.metalAllocations
            .where((allocation) => allocation.settleFirst)
            .map((allocation) => allocation.metal));
        _manualMetalSettlement = _settleFirstMetals.isEmpty;
        if (_manualMetalSettlement) {
          _manualPaidByMetal.addEntries(details.metalAllocations.map(
            (allocation) => MapEntry(allocation.metal, allocation.totalPaid),
          ));
        }
      }

      activeRowIndex = saleItems.isEmpty ? -1 : 0;
      notifyListeners();
      return true;
    } catch (error) {
      editLoadError = 'Sales bill could not be loaded for editing.';
      return false;
    } finally {
      isLoadingEditBill = false;
      notifyListeners();
    }
  }

  Future<bool> initializeFromAdvanceOrder(int orderId) async {
    isLoadingAdvanceConversion = true;
    advanceConversionError = null;
    notifyListeners();

    try {
      final details = await _bookingAdvanceRepo.fetchEditableBooking(orderId);
      if (_isDisposed) return false;
      if (details == null) {
        advanceConversionError =
            'Advance order could not be loaded for conversion.';
        return false;
      }

      clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
      convertedAdvanceOrderId = orderId;

      final order = details.order;
      convertedAdvanceOrderNo = order.orderNo;
      await _restoreSelectedCustomer(order.customerId);
      billingMode = BillingMode.retail;
      billType = SalesInvoiceTaxPolicy.defaultBillType;
      gstPricingMode = SalesInvoiceTaxPolicy.gstPricingModeFor(billType);

      final item = SaleItemModel(metal: _metalFromDb(order.metalType));
      item.addListener(_onChildItemChanged);
      item.descCtrl.text = order.itemName;
      item.pcsCtrl.text = '1';
      item.purityCtrl.text = order.purity;
      item.grossCtrl.text = _formatEditNumber(order.approxWeight);
      item.lessCtrl.clear();
      item.rateCtrl.text = _formatEditNumber(order.lockedRate);
      saleItems.add(item);
      _convertedAdvanceSaleItem = item;
      activeRowIndex = 0;

      final totalAdvance =
          details.advances.fold<double>(0, (sum, row) => sum + row.amountPaid);
      advCtrl.text = _formatEditNumber(totalAdvance);

      notifyListeners();
      return true;
    } catch (_) {
      advanceConversionError =
          'Advance order could not be loaded for conversion.';
      return false;
    } finally {
      isLoadingAdvanceConversion = false;
      notifyListeners();
    }
  }

  Future<bool> cancelAdvanceSaleDraft() async {
    if (convertedAdvanceOrderId == null || isCurrentSaleCommitted) {
      return false;
    }

    final customerId = selectedCustomer?.id ?? customerHistory?.id;
    clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
    await _restoreSelectedCustomer(customerId);
    return true;
  }

  Future<void> markConvertedAdvanceDeliveredIfNeeded(
    String invoiceNumber,
  ) async {
    final orderId = convertedAdvanceOrderId;
    if (orderId == null) return;

    try {
      final success = await _bookingAdvanceRepo.markConvertedToSale(
        orderId: orderId,
        invoiceNumber: invoiceNumber,
      );
      if (_isDisposed) return;
      if (success) {
        convertedAdvanceOrderId = null;
        convertedAdvanceOrderNo = null;
        _convertedAdvanceSaleItem = null;
        advanceConversionError = null;
      } else {
        advanceConversionError =
            'Invoice saved, but advance order status was not updated.';
      }
    } catch (_) {
      advanceConversionError =
          'Invoice saved, but advance order status was not updated.';
    }
    notifyListeners();
  }

  String _formatEditNumber(double value) {
    return PosNumberFormatter.compact(value, maxFractionDigits: 3);
  }

  MetalType _metalFromDb(String value) {
    final normalized = value.trim().toUpperCase();
    for (final metal in MetalType.values) {
      if (metal.displayName == normalized ||
          metal.name.toUpperCase() == normalized) {
        return metal;
      }
    }
    return MetalType.gold;
  }

  MakingChargeType _makingChargeTypeFromDb(String value) {
    switch (value.trim().toUpperCase()) {
      case 'PERCENTAGE':
        return MakingChargeType.percentage;
      case 'PER_KG':
        return MakingChargeType.perKg;
      case 'PER_PIECE':
        return MakingChargeType.perPiece;
      case 'PER_GRAM':
      default:
        return MakingChargeType.perGram;
    }
  }

  BillingMode _billingModeFromDb(String value) {
    return value.trim().toUpperCase() == 'WHOLESALE'
        ? BillingMode.wholesale
        : BillingMode.retail;
  }

  BillType _billTypeFromDb(String value) {
    return SalesInvoiceTaxPolicy.billTypeFromStorage(value);
  }

  GstPricingMode _gstPricingModeFromDb(String value) {
    return value.trim().toUpperCase() == GstPricingMode.inclusive.storageValue
        ? GstPricingMode.inclusive
        : GstPricingMode.exclusive;
  }

  TradeInAdjustMode _tradeInModeFromDb(String value) {
    return value.trim().toUpperCase() == 'METAL_ADJUST'
        ? TradeInAdjustMode.metalAdjust
        : TradeInAdjustMode.cashAdjust;
  }

  CustomerMetalSettlementType _customerMetalSettlementTypeFromDb(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized == 'PURCHASE_FROM_CUSTOMER') {
      return CustomerMetalSettlementType.purchaseFromCustomer;
    }
    return CustomerMetalSettlementType.exchangeAdjustment;
  }

  Future<void> _initializeInvoiceNumberPreview() async {
    await _initShopName();
    await refreshInvoiceSequencePreview();
  }

  double _parseSafeNumber(String text) {
    return PosNumberParser.parseNonNegative(text);
  }

  String get shopInitials => PosInvoiceSeriesFormatter.businessCode(shopName);

  String get invoiceDocumentCode => billType == BillType.gst
      ? PosInvoiceSeriesFormatter.taxInvoiceCode
      : PosInvoiceSeriesFormatter.salesInvoiceCode;

  String get formattedInvoice =>
      _committedInvoiceNumber ??
      PosInvoiceSeriesFormatter.build(
        businessCode: shopInitials,
        documentCode: invoiceDocumentCode,
        financialYearToken: currentFinancialYear,
        sequence: nextSequence,
      );
  bool get isCurrentSaleCommitted => _committedInvoiceNumber != null;

  Future<void> refreshInvoiceSequencePreview() async {
    if (isCurrentSaleCommitted) return;

    try {
      final sequence = await _checkoutRepo.fetchNextInvoiceSequence(
        shopInitials: shopInitials,
        financialYear: currentFinancialYear,
        billType: billType,
      );
      updateInvoiceSequencePreview(sequence);
    } catch (_) {
      // Keep the current preview when invoice sequence lookup is unavailable.
    }
  }

  void updateInvoiceSequencePreview(int sequence) {
    final sanitizedSequence = sequence < 1 ? 1 : sequence;
    if (nextSequence == sanitizedSequence) {
      return;
    }
    nextSequence = sanitizedSequence;
    if (!isCurrentSaleCommitted) {
      notifyListeners();
    }
  }

  void markCurrentSaleCommitted(String invoiceNumber) {
    _committedInvoiceNumber ??= invoiceNumber;
    notifyListeners();
  }

  void releaseUncommittedInvoicePreview() {
    if (_committedInvoiceNumber == null || editingBillId != null) {
      return;
    }
    _committedInvoiceNumber = null;
    unawaited(refreshInvoiceSequencePreview());
    notifyListeners();
  }

  PosTotals get _totals {
    return _cachedTotals ??= const CalculatePosTotals()(
      PosTotalsInput(
        saleItems: saleItems,
        tradeInItems: tradeInItems,
        billingMode: billingMode,
        billType: billType,
        gstPricingMode: gstPricingMode,
        tradeInMode: tradeInMode,
        discountType: discountType,
        discountInput: _discountInput,
        metalDiscounts: _metalDiscounts,
        cashInput: _cashInput,
        upiInput: _upiInput,
        cardInput: _cardInput,
        advanceInput: _advInput,
        goldBhawInput: _goldBhawInput,
        silverBhawInput: _silverBhawInput,
        platinumBhawInput: _platBhawInput,
        diamondBhawInput: _diaBhawInput,
        metalGstRates: _metalGstRates,
        defaultJewelleryGstRate: _defaultJewelleryGstRate,
        makingGstRate: _makingGstRate,
        roundOffGstAmount: _roundOffGstAmount,
        amountTolerance: _invoiceAmountTolerance,
      ),
    );
  }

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
  Map<MetalType, double> get metalDiscounts {
    if (_metalDiscounts.isNotEmpty) return Map.unmodifiable(_metalDiscounts);
    final gross = grossAmount;
    if (gross <= _invoiceAmountTolerance || discountAmount <= 0) {
      return const {};
    }
    return {
      for (final metal in presentPaymentAllocationMetals)
        metal: discountAmount * _grossForMetal(metal) / gross,
    };
  }

  double _grossForMetal(MetalType metal) {
    if (billingMode == BillingMode.retail) {
      return saleItems
          .where((item) => item.metal == metal)
          .fold(0.0, (sum, item) => sum + item.totalValue);
    }
    switch (metal) {
      case MetalType.gold:
        return goldBhawAmt + goldMakingCharge;
      case MetalType.silver:
        return silverBhawAmt + silverMakingCharge;
      case MetalType.platinum:
        return platBhawAmt + platinumMakingCharge;
      case MetalType.diamond:
        return diaBhawAmt + diamondMakingCharge;
    }
  }

  void setMetalDiscount(MetalType metal, double amount) {
    if (!presentPaymentAllocationMetals.contains(metal)) return;
    if (_metalDiscounts.isEmpty) _metalDiscounts.addAll(metalDiscounts);
    _metalDiscounts[metal] = amount.clamp(0.0, double.infinity).toDouble();
    notifyListeners();
  }

  double get cashPaidAmount => _totals.cashPaidAmount;
  double get upiPaidAmount => _totals.upiPaidAmount;
  double get cardPaidAmount => _totals.cardPaidAmount;
  double get advancePaidAmount => _totals.advancePaidAmount;
  double get totalPaid => _totals.totalPaid;
  double get balanceDue => _totals.balanceDue;
  double get changeReturnAmount => _totals.changeReturnAmount;

  bool get hasChangeReturn => changeReturnAmount > _invoiceAmountTolerance;
  bool get hasConfirmedChangeReturn =>
      hasChangeReturn &&
      changeReturnMethod != null &&
      canReturnChangeWith(changeReturnMethod!);
  double get invoiceTotalPaid => _totals.invoiceTotalPaid;
  double get invoiceBalanceDue => _totals.invoiceBalanceDue;

  List<MetalType> get presentPaymentAllocationMetals {
    return _metalPaymentAllocator.collectMetals(
      saleItems: saleItems,
      tradeInItems: tradeInItems,
    );
  }

  Set<MetalType> get settleFirstMetals {
    if (_manualMetalSettlement) return const {};
    final present = presentPaymentAllocationMetals.toSet();
    final selected = _settleFirstMetals.where(present.contains).toSet();
    if (selected.isNotEmpty || present.isEmpty) return selected;
    return {presentPaymentAllocationMetals.first};
  }

  List<PosInvoiceMetalPaymentAllocation> get metalPaymentAllocations {
    return _metalPaymentAllocator.allocate(
      saleItems: saleItems,
      tradeInItems: tradeInItems,
      billingMode: billingMode,
      tradeInMode: tradeInMode,
      grossAmount: grossAmount,
      discountAmount: discountAmount,
      metalDiscounts: _metalDiscounts,
      metalGstAmounts: {
        MetalType.gold: goldGst,
        MetalType.silver: silverGst,
        MetalType.platinum: platinumGst,
        MetalType.diamond: diamondGst,
      },
      metalGrossAmounts: {
        for (final metal in presentPaymentAllocationMetals)
          metal: _grossForMetal(metal),
      },
      gstPricingMode: gstPricingMode,
      taxableAmount: taxableAmount,
      totalGst: totalGst,
      roundOffAmount: roundOffAmount,
      netPayable: finalPayableAmount,
      cashPaid: cashPaidAmount,
      upiPaid: upiPaidAmount,
      cardPaid: cardPaidAmount,
      advancePaid: advancePaidAmount,
      settleFirstMetals: settleFirstMetals,
      manualPaidByMetal: _manualMetalSettlement ? _manualPaidByMetal : const {},
    );
  }

  bool get shouldShowMetalPaymentAllocation {
    return presentPaymentAllocationMetals.length > 1;
  }

  bool get isManualMetalSettlement => _manualMetalSettlement;
  Map<MetalType, double> get manualPaidByMetal =>
      Map.unmodifiable(_manualPaidByMetal);

  void setManualMetalSettlement(bool manual) {
    if (_manualMetalSettlement == manual) return;
    if (manual) {
      _manualPaidByMetal
        ..clear()
        ..addEntries(metalPaymentAllocations.map(
          (allocation) => MapEntry(allocation.metal, allocation.totalPaid),
        ));
    } else {
      _manualPaidByMetal.clear();
    }
    _manualMetalSettlement = manual;
    notifyListeners();
  }

  void setManualMetalPaid(MetalType metal, double amount) {
    if (!_manualMetalSettlement ||
        !presentPaymentAllocationMetals.contains(metal)) {
      return;
    }
    _manualPaidByMetal[metal] = amount.clamp(0.0, double.infinity).toDouble();
    notifyListeners();
  }

  String? get metalSettlementError {
    for (final metal in presentPaymentAllocationMetals) {
      if ((_metalDiscounts[metal] ?? 0) >
          _grossForMetal(metal) + _invoiceAmountTolerance) {
        return '${metal.displayName} discount exceeds its gross amount.';
      }
    }
    if (!_manualMetalSettlement || !shouldShowMetalPaymentAllocation) {
      return null;
    }
    final allocations = metalPaymentAllocations;
    for (final allocation in allocations) {
      final payable = allocation.netPayable < 0 ? 0.0 : allocation.netPayable;
      if ((_manualPaidByMetal[allocation.metal] ?? 0) >
          payable + _invoiceAmountTolerance) {
        return '${allocation.metal.displayName} payment exceeds its payable amount.';
      }
    }
    final entered =
        _manualPaidByMetal.values.fold(0.0, (sum, value) => sum + value);
    if ((entered - invoiceTotalPaid).abs() > _invoiceAmountTolerance) {
      return 'Metal payments must total Rs ${invoiceTotalPaid.toStringAsFixed(2)}.';
    }
    return null;
  }

  PaymentMode? get changeCreditSourcePaymentMode {
    return _totals.changeCreditSourcePaymentMode;
  }

  bool canReturnChangeWith(RefundMethod method) {
    if (!hasChangeReturn) return false;
    if (method == RefundMethod.refundPayable) {
      return selectedCustomer != null;
    }
    return true;
  }

  void setChangeReturnMethod(RefundMethod? method) {
    if (changeReturnMethod == method) {
      return;
    }
    changeReturnMethod = method;
    notifyListeners();
  }

  void _clearChangeReturnMethod() {
    if (changeReturnMethod != null) {
      changeReturnMethod = null;
    }
  }

  void toggleSettleFirstMetal(MetalType metal) {
    final present = presentPaymentAllocationMetals.toSet();
    if (!present.contains(metal)) return;
    _manualMetalSettlement = false;
    _manualPaidByMetal.clear();
    _settleFirstMetals
      ..clear()
      ..add(metal);
    notifyListeners();
  }

  void clearMetalSettlementPreferences() {
    if (_settleFirstMetals.isEmpty) return;
    _settleFirstMetals.clear();
    notifyListeners();
  }

  void _pruneMetalSettlementPreferences() {
    final present = presentPaymentAllocationMetals.toSet();
    _settleFirstMetals.removeWhere((metal) => !present.contains(metal));
    _manualPaidByMetal.removeWhere((metal, _) => !present.contains(metal));
    _metalDiscounts.removeWhere((metal, _) => !present.contains(metal));
    if (present.length <= 1) {
      if (_metalDiscounts.isNotEmpty) {
        final remaining =
            _metalDiscounts.values.fold(0.0, (sum, value) => sum + value);
        discountType = DiscountType.flatAmount;
        discountCtrl.text = remaining.toStringAsFixed(2);
        _metalDiscounts.clear();
      }
      _manualPaidByMetal.clear();
      _manualMetalSettlement = false;
    }
  }

  static const double _invoiceWeightTolerance = 0.0005;
  static const double _invoiceAmountTolerance = 0.005;

  bool _isBillableSaleItem(SaleItemModel item) {
    if (item.netWt <= _invoiceWeightTolerance) {
      return false;
    }
    if (billingMode == BillingMode.wholesale) {
      return true;
    }
    return item.rate > 0 && item.totalValue > _invoiceAmountTolerance;
  }

  bool _isBillableTradeInItem(TradeInItemModel item) {
    return item.netWt > _invoiceWeightTolerance &&
        item.rate > 0 &&
        item.totalValue > _invoiceAmountTolerance;
  }

  bool get hasBillableInvoiceItems =>
      saleItems.any(_isBillableSaleItem) ||
      tradeInItems.any(_isBillableTradeInItem);

  Future<PosStockLinkIssue?> validateStockLinkReadiness() async {
    for (var index = 0; index < saleItems.length; index++) {
      final item = saleItems[index];
      if (!_isBillableSaleItem(item) || item.hasLinkedStock) {
        continue;
      }

      final autoLinked = await _autoLinkUniqueExactStockForUnlinkedItem(
        rowIndex: index,
        item: item,
      );
      if (_isDisposed) {
        return null;
      }
      if (autoLinked) {
        continue;
      }

      final match = await _findMatchingStockForUnlinkedItem(item);
      if (_isDisposed) {
        return null;
      }
      if (match == null) {
        if (convertedAdvanceOrderId != null) {
          return PosStockLinkIssue(
            rowIndex: index,
            type: PosStockLinkIssueType.missingStock,
            message:
                'Add stock for item row ${index + 1} before generating the sales invoice. Advance booking conversion must be linked to inventory.',
          );
        }
        continue;
      }

      final label = item.descCtrl.text.trim().isEmpty
          ? match.displayTitle
          : item.descCtrl.text.trim();
      return PosStockLinkIssue(
        rowIndex: index,
        message:
            'Select stock for item row ${index + 1} ($label). Matching inventory is available, but this row is not linked, so stock will not deduct.',
      );
    }
    return null;
  }

  PosQuickStockIntakeModel quickStockDraftForRow({
    required int rowIndex,
    required double wastagePercent,
    required double purchaseRate,
    required String huid,
    required int? supplierId,
    required String supplierName,
    String? purityLabel,
  }) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      throw RangeError.index(rowIndex, saleItems, 'rowIndex');
    }
    final item = saleItems[rowIndex];
    return PosQuickStockIntakeModel(
      rowIndex: rowIndex,
      itemName: item.descCtrl.text,
      metal: item.metal,
      purityLabel: (purityLabel ?? item.purityCtrl.text).trim(),
      grossWeight: _parseSafeNumber(item.grossCtrl.text),
      lessWeight: item.totalLessWt,
      netWeight: item.netWt,
      wastagePercent: wastagePercent,
      purchaseRate: purchaseRate,
      huid: huid,
      supplierId: supplierId,
      supplierName: supplierName,
    );
  }

  Future<void> quickAddStockForSaleRow(PosQuickStockIntakeModel intake) async {
    if (intake.rowIndex < 0 || intake.rowIndex >= saleItems.length) {
      throw RangeError.index(intake.rowIndex, saleItems, 'rowIndex');
    }
    final stock = await _quickStockRepo.createSaleReadyStock(intake);
    if (_isDisposed) return;
    final item = saleItems[intake.rowIndex];
    _attachStockReferenceToExistingRow(
      rowIndex: intake.rowIndex,
      item: item,
      suggestion: stock,
    );
    notifyListeners();
  }

  Future<bool> _autoLinkUniqueExactStockForUnlinkedItem({
    required int rowIndex,
    required SaleItemModel item,
  }) async {
    final description = item.descCtrl.text.trim();
    if (description.isEmpty) {
      return false;
    }

    final match = await _stockLookupRepo.findUniqueExactDescription(
      query: description,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
    );
    if (match == null ||
        item.pcs > match.quantity ||
        item.netWt > match.netWeight + _invoiceWeightTolerance) {
      return false;
    }

    _attachStockReferenceToExistingRow(
      rowIndex: rowIndex,
      item: item,
      suggestion: match,
    );
    return true;
  }

  void _attachStockReferenceToExistingRow({
    required int rowIndex,
    required SaleItemModel item,
    required PosStockLookupModel suggestion,
  }) {
    _isApplyingStockSuggestion = true;
    try {
      if (item.purityCtrl.text.trim().isEmpty) {
        item.purityCtrl.text = _displayPurityForSuggestion(suggestion);
      }
      if (item.primaryHuidText.trim().isEmpty && suggestion.huids.isNotEmpty) {
        item.setHuidValues(suggestion.huids);
      }
      item.attachStockReference(
        stockItemId: suggestion.stockItemId,
        stockUnitId: suggestion.stockUnitId,
        stockUnitCost: suggestion.unitCost,
        stockSnapshotNetWeight: suggestion.netWeight,
        sku: suggestion.sku,
      );
      activeRowIndex = rowIndex;
    } finally {
      _isApplyingStockSuggestion = false;
    }
    clearAllStockSuggestions();
  }

  Future<PosStockLookupModel?> _findMatchingStockForUnlinkedItem(
    SaleItemModel item,
  ) async {
    final huid = item.primaryHuidText.trim();
    if (huid.isNotEmpty) {
      final match = await _stockLookupRepo.findExactByHuid(
        query: huid,
        metal: item.metal,
        purityLabel: item.purityCtrl.text,
      );
      if (match != null) {
        return match;
      }
    }

    final description = item.descCtrl.text.trim();
    if (description.isEmpty) {
      return null;
    }

    final matches = await _stockLookupRepo.searchByDescription(
      query: description,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
      limit: 1,
    );
    return matches.isEmpty ? null : matches.first;
  }

  String? validateInvoiceReadiness() {
    if (upiPaidAmount > 0 && upiBankAccountId == null) {
      return 'Select the bank account that received the UPI payment.';
    }
    if (cardPaidAmount > 0 && cardBankAccountId == null) {
      return 'Select the bank account that received the card payment.';
    }
    if (hasChangeReturn &&
        changeReturnMethod == RefundMethod.upi &&
        refundBankAccountId == null) {
      return 'Select the bank account used to return UPI change.';
    }
    final baseError = const PosInvoiceReadinessValidator().validate(
      PosInvoiceReadinessInput(
        saleItems: saleItems,
        tradeInItems: tradeInItems,
        billingMode: billingMode,
        finalPayableAmount: finalPayableAmount,
        hasChangeReturn: hasChangeReturn,
        hasConfirmedChangeReturn: hasConfirmedChangeReturn,
        changeReturnMethod: changeReturnMethod,
        balanceDue: balanceDue,
        hasSelectedCustomer: selectedCustomer != null,
        hasPromiseDate: promiseDate != null,
        cashInput: _cashInput,
        upiInput: _upiInput,
        cardInput: _cardInput,
        advanceInput: _advInput,
        amountTolerance: _invoiceAmountTolerance,
        weightTolerance: _invoiceWeightTolerance,
      ),
    );
    if (baseError != null) return baseError;
    final allocationError = metalSettlementError;
    if (allocationError != null) return allocationError;

    if (isB2BTaxInvoice) {
      if (selectedCustomer == null) {
        return 'Select or create a B2B customer before generating the tax invoice.';
      }
      final gstin = gstCtrl.text.trim();
      final result = GstJurisdictionResolver.validateGstin(gstin);
      if (result.isEmpty) {
        return 'Add customer GSTIN before generating a B2B tax invoice.';
      }
      if (!result.isValidFormat) {
        return 'Enter a valid customer GSTIN before generating a B2B tax invoice.';
      }
    }

    return null;
  }

  void focusFirstInvoiceIssue() {
    for (int index = 0; index < saleItems.length; index++) {
      final item = saleItems[index];
      FocusNode focusNode = item.grossFocus;
      if (item.netWt <= _invoiceWeightTolerance) {
        focusNode = item.grossFocus;
      } else if (billingMode == BillingMode.retail && item.rate <= 0) {
        focusNode = item.rateFocus;
      } else if (billingMode == BillingMode.retail &&
          item.totalValue <= _invoiceAmountTolerance) {
        focusNode = item.grossFocus;
      } else {
        continue;
      }

      activeRowIndex = index;
      notifyListeners();
      Future.delayed(const Duration(milliseconds: 80), () {
        if (saleItems.contains(item)) {
          focusNode.requestFocus();
        }
      });
      return;
    }

    for (final item in tradeInItems) {
      if (_isBillableTradeInItem(item)) {
        continue;
      }
      Future.delayed(const Duration(milliseconds: 80), () {
        if (tradeInItems.contains(item)) {
          item.firstFieldFocus.requestFocus();
        }
      });
      return;
    }
  }

  void focusSaleItemDescription(int rowIndex) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }
    final item = saleItems[rowIndex];
    activeRowIndex = rowIndex;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (saleItems.contains(item)) {
        item.firstFieldFocus.requestFocus();
      }
    });
  }

  // ==========================================
  // UI ACTIONS & MEMORY SAFE LISTENERS
  // ==========================================
  void _onChildItemChanged() {
    _clearChangeReturnMethod();
    _pruneMetalSettlementPreferences();
    notifyListeners();
  }

  void addNewSaleItem() {
    var newItem = SaleItemModel();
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

  void removeSaleItem(int index) {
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

  void removeActiveItem() {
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

  void addTradeInItem() {
    var newItem = TradeInItemModel();
    newItem.addListener(_onChildItemChanged);
    tradeInItems.add(newItem);
    notifyListeners();
    unawaited(applyTradeInMasterBuyRate(newItem, force: true));
  }

  void removeTradeInItem(int index) {
    if (index < 0 || index >= tradeInItems.length) return;
    tradeInItems[index].removeListener(_onChildItemChanged);
    tradeInItems[index].dispose();
    tradeInItems.removeAt(index);
    _pruneMetalSettlementPreferences();
    notifyListeners();
  }

  void toggleTradeInMode(TradeInAdjustMode mode) {
    tradeInMode = mode;
    _clearChangeReturnMethod();
    notifyListeners();
  }

  void setCustomerMetalSettlementType(CustomerMetalSettlementType type) {
    customerMetalSettlementType = type;
    if (billingMode == BillingMode.retail) {
      tradeInMode = TradeInAdjustMode.cashAdjust;
    }
    _clearChangeReturnMethod();
    notifyListeners();
  }

  void toggleBillingMode(BillingMode mode) {
    billingMode = mode;
    _clearChangeReturnMethod();
    notifyListeners();
    if (mode == BillingMode.wholesale) {
      unawaited(_prefillWholesaleBhawFromMaster());
    }
  }

  void toggleBillType(BillType type) {
    if (billType == type) return;
    billType = type;
    gstPricingMode = SalesInvoiceTaxPolicy.gstPricingModeFor(type);
    _clearChangeReturnMethod();
    notifyListeners();
    unawaited(refreshInvoiceSequencePreview());
  }

  void toggleGstPricingMode(GstPricingMode mode) {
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

  void toggleDiscountType(DiscountType type) {
    discountType = type;
    _clearChangeReturnMethod();
    notifyListeners();
  }

  // --- HOLD INVOICE SYSTEM LOGIC ---
  final List<PosHoldBillModel> heldBills = [];

  bool get canHoldCurrentBill =>
      !isCurrentSaleCommitted &&
      (saleItems.isNotEmpty || tradeInItems.isNotEmpty);

  bool get hasDraftSaleInput {
    if (isCurrentSaleCommitted) return false;
    if (saleItems.isNotEmpty || tradeInItems.isNotEmpty) return true;
    return promiseDate != null ||
        discountCtrl.text.trim().isNotEmpty ||
        cashCtrl.text.trim().isNotEmpty ||
        upiCtrl.text.trim().isNotEmpty ||
        cardCtrl.text.trim().isNotEmpty ||
        advCtrl.text.trim().isNotEmpty;
  }

  //  Promise date is carried from the billing panel to the invoice.
  DateTime? promiseDate;

  void setPromiseDate(DateTime? date) {
    promiseDate = date;
    notifyListeners();
  }

  Future<void> _restoreHeldBills() async {
    final restored = (await _holdRepo.loadHeldBills()).toList();
    if (_isDisposed) return;
    restored.sort((a, b) => b.holdTime.compareTo(a.holdTime));
    heldBills
      ..clear()
      ..addAll(restored);
    notifyListeners();
  }

  Future<void> _persistHeldBills() async {
    if (heldBills.isEmpty) {
      await _holdRepo.clear();
      return;
    }
    await _holdRepo.saveHeldBills(heldBills);
  }

  Future<void> selectCustomerById(int customerId) =>
      _restoreSelectedCustomer(customerId);

  Future<void> _restoreSelectedCustomer(
    int? customerId, {
    bool syncPlaceOfSupply = true,
  }) async {
    if (customerId == null) {
      return;
    }

    try {
      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(customerId)))
          .getSingleOrNull();
      if (_isDisposed) return;
      if (row == null) {
        return;
      }

      selectedCustomer = _customerListItemFromRow(row);
      nameCtrl.text = selectedCustomer!.name;
      mobileCtrl.text = selectedCustomer!.mobile;
      cityCtrl.text = selectedCustomer!.city;
      panCtrl.text = selectedCustomer!.panCardNumber;
      gstCtrl.text = selectedCustomer!.gstNumber.trim().toUpperCase();
      if (syncPlaceOfSupply) {
        _setPlaceOfSupplyFromCustomer(
          stateText: selectedCustomer!.state,
          gstin: selectedCustomer!.gstNumber,
          notify: false,
        );
      }
      notifyListeners();
      unawaited(_fetchCustomerHistory(row.id));
    } catch (_) {
      selectedCustomer = null;
    }
  }

  PosHoldBillModel _buildHoldSnapshot() {
    return PosHoldBillModel(
      holdId: DateTime.now().millisecondsSinceEpoch.toString(),
      holdTime: DateTime.now(),
      selectedCustomerId: selectedCustomer?.id,
      customerName: nameCtrl.text,
      customerMobile: mobileCtrl.text,
      customerCity: cityCtrl.text,
      customerPan: panCtrl.text,
      customerGst: gstCtrl.text,
      placeOfSupplyStateCode: placeOfSupplyStateCode,
      placeOfSupply: placeOfSupplyName,
      billingMode: billingMode,
      billType: billType,
      gstPricingMode: gstPricingMode,
      tradeInMode: tradeInMode,
      customerMetalSettlementType: customerMetalSettlementType,
      discountType: discountType,
      promiseDate: promiseDate,
      discountInput: discountCtrl.text,
      metalDiscounts: Map.of(_metalDiscounts),
      settleFirstMetal:
          _manualMetalSettlement ? null : settleFirstMetals.firstOrNull,
      manualPaidByMetal:
          _manualMetalSettlement ? Map.of(_manualPaidByMetal) : const {},
      cashInput: cashCtrl.text,
      upiInput: upiCtrl.text,
      cardInput: cardCtrl.text,
      advanceInput: advCtrl.text,
      goldBhawInput: goldBhawCtrl.text,
      silverBhawInput: silverBhawCtrl.text,
      platinumBhawInput: platBhawCtrl.text,
      diamondBhawInput: diaBhawCtrl.text,
      grandTotal: finalPayableAmount,
      savedSaleItems: saleItems
          .map(PosHoldSaleItemSnapshot.capture)
          .toList(growable: false),
      savedTradeInItems: tradeInItems
          .map(PosHoldTradeInSnapshot.capture)
          .toList(growable: false),
    );
  }

  void _restoreHoldSnapshot(PosHoldBillModel holdBill) {
    billingMode = holdBill.billingMode;
    billType = holdBill.billType;
    gstPricingMode = holdBill.gstPricingMode;
    tradeInMode = holdBill.tradeInMode;
    customerMetalSettlementType = holdBill.customerMetalSettlementType;
    discountType = holdBill.discountType;
    promiseDate = holdBill.promiseDate;

    nameCtrl.text = holdBill.customerName;
    mobileCtrl.text = holdBill.customerMobile;
    cityCtrl.text = holdBill.customerCity;
    panCtrl.text = holdBill.customerPan;
    gstCtrl.text = holdBill.customerGst;
    _setPlaceOfSupplyFromSnapshot(
      stateCode: holdBill.placeOfSupplyStateCode,
      placeOfSupply: holdBill.placeOfSupply,
      notify: false,
    );

    discountCtrl.text = holdBill.discountInput;
    cashCtrl.text = holdBill.cashInput;
    upiCtrl.text = holdBill.upiInput;
    cardCtrl.text = holdBill.cardInput;
    advCtrl.text = holdBill.advanceInput;

    goldBhawCtrl.text = holdBill.goldBhawInput;
    silverBhawCtrl.text = holdBill.silverBhawInput;
    platBhawCtrl.text = holdBill.platinumBhawInput;
    diaBhawCtrl.text = holdBill.diamondBhawInput;

    for (final snapshot in holdBill.savedSaleItems) {
      final item = snapshot.restore();
      item.addListener(_onChildItemChanged);
      saleItems.add(item);
    }

    for (final snapshot in holdBill.savedTradeInItems) {
      final item = snapshot.restore();
      item.addListener(_onChildItemChanged);
      tradeInItems.add(item);
    }

    _metalDiscounts.addAll(holdBill.metalDiscounts);
    if (holdBill.settleFirstMetal != null) {
      _settleFirstMetals.add(holdBill.settleFirstMetal!);
    }
    _manualPaidByMetal.addAll(holdBill.manualPaidByMetal);
    _manualMetalSettlement = _manualPaidByMetal.isNotEmpty;

    activeRowIndex = saleItems.isEmpty ? -1 : 0;
    unawaited(
      _restoreSelectedCustomer(
        holdBill.selectedCustomerId,
        syncPlaceOfSupply: false,
      ),
    );
  }

  bool holdCurrentBill() {
    if (!canHoldCurrentBill) return false;

    final newHold = _buildHoldSnapshot();
    heldBills.insert(0, newHold);
    clearEntirePOS(isHolding: false);
    notifyListeners();
    unawaited(_persistHeldBills());
    return true;
  }

  void resumeBill(String holdId) {
    final targetBillIndex = heldBills.indexWhere((b) => b.holdId == holdId);
    if (targetBillIndex == -1) return;

    final targetBill = heldBills[targetBillIndex];

    // Reattach listeners because held items lose listeners during parking.
    heldBills.removeAt(targetBillIndex);
    clearEntirePOS(isHolding: false);
    _restoreHoldSnapshot(targetBill);
    notifyListeners();
    unawaited(_persistHeldBills());
  }

  void deleteHeldBill(String holdId) {
    heldBills.removeWhere((b) => b.holdId == holdId);
    notifyListeners();
    unawaited(_persistHeldBills());
  }

  void clearEntirePOS({
    bool isHolding = false,
    bool refreshInvoicePreview = true,
  }) {
    editingBillId = null;
    editingBillDate = null;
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
    tableScrollCtrl.dispose();
    mobileCtrl.dispose();
    nameCtrl.dispose();
    cityCtrl.dispose();
    panCtrl.dispose();
    gstCtrl.dispose();
    discountCtrl.dispose();
    cashCtrl.dispose();
    upiCtrl.dispose();
    cardCtrl.dispose();
    advCtrl.dispose();
    goldBhawCtrl.dispose();
    silverBhawCtrl.dispose();
    platBhawCtrl.dispose();
    diaBhawCtrl.dispose();
    super.dispose();
  }
}
