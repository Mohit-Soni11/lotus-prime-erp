import 'dart:async';

import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;

import 'package:lotus_erp/database/db/app_database.dart';
import '../../features/customer/domain/services/customer_contact_value.dart';
import '../../helpers/search/fuzzy_search_helper.dart';
import '../../models/customer/customer_enums/customer_list_enums.dart';
import '../../models/customer/customer_list/customer_list_ui_model.dart';
import '../../models/purchase/purchase_enums/purchase_enums.dart';
import '../../models/purchase/purchase_entry/purchase_item_model.dart';
import '../../models/setting/metal_rate/metal_rate_model.dart';
import '../../repositories/purchase/purchase_entry_repository.dart';
import '../../repositories/setting/metal_rate/metal_rate_quote_service.dart';
import '../../repositories/setting/shop_setup/shop_session_manager.dart';
import '../../repositories/setting/shop_setup/shop_setup_repository.dart';
import '../../features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
part 'purchase_entry_seller.dart';
part 'purchase_entry_posting.dart';

class PurchaseEntryController extends ChangeNotifier {
  PurchaseEntryController() {
    _init();
    _addPaymentListeners();
  }

  final AppDatabase _db = AppDatabase();
  late final PurchaseEntryRepository _purchaseRepository =
      PurchaseEntryRepository(db: _db);
  final ShopSetupRepository _shopRepository = ShopSetupRepository();
  final MetalRateQuoteService _rateQuoteService = MetalRateQuoteService();

  static const String sellerPayoutPendingMode = 'SELLER_PAYOUT_PENDING';
  static const String sellerPayoutExcessMode = 'SELLER_PAYOUT_EXCESS';

  final TextEditingController mobileCtrl = TextEditingController();
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController cityCtrl = TextEditingController();
  final TextEditingController panCtrl = TextEditingController();

  final List<PurchaseItemModel> items = [];

  final TextEditingController cashCtrl = TextEditingController();
  final TextEditingController upiCtrl = TextEditingController();
  final TextEditingController cardCtrl = TextEditingController();
  int? upiBankAccountId;
  int? cardBankAccountId;

  void setUpiBankAccount(int? accountId) {
    upiBankAccountId = accountId;
    notifyListeners();
  }

  void setCardBankAccount(int? accountId) {
    cardBankAccountId = accountId;
    notifyListeners();
  }

  final TextEditingController payoutCommitmentDateCtrl =
      TextEditingController();

  final ScrollController tableScrollCtrl = ScrollController();

  List<CustomerListItemModel> customerSuggestions = [];
  CustomerListItemModel? selectedCustomer;
  bool counterpartNotFound = false;
  DateTime? payoutCommitmentDate;
  String? sellerPhotoPath;

  bool _isSaving = false;
  bool _disposed = false;
  String? _saveErrorMessage;
  int _purchaseNo = 1;
  String _voucherPrefix = 'SH';

  bool get isSaving => _isSaving;
  String? get saveErrorMessage => _saveErrorMessage;
  String get _voucherYearToken =>
      PosInvoiceSeriesFormatter.financialYearToken(DateTime.now());
  String get formattedPurchaseNo =>
      '$_voucherPrefix-PUR-$_voucherYearToken-${_purchaseNo.toString().padLeft(4, '0')}';

  PurchaseSource get purchaseSource => PurchaseSource.fromCustomer;

  bool get hasSelectedCounterparty => selectedCustomer != null;
  bool get hasSellerPhoto => sellerPhotoPath?.trim().isNotEmpty ?? false;

  bool get canQuickCreateSeller {
    if (selectedCustomer != null) return false;
    final cleanMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final hasName = nameCtrl.text.trim().isNotEmpty;
    final hasValidMobile = cleanMobile.length == 10;
    return hasName || hasValidMobile;
  }

  String? get selectedCounterpartyCaption {
    if (selectedCustomer != null) {
      return 'Linked seller profile';
    }
    return null;
  }

  Future<void> _init() async {
    await _syncVoucherPrefix();
    await _syncNextPurchaseSequence();
  }

  Future<void> _syncVoucherPrefix() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final shopData = await _shopRepository.fetchExistingSetup(tenantId);
      if (_disposed || shopData == null) {
        return;
      }

      final basicInfo = shopData['basic_info'] as Map<String, dynamic>?;
      final sourceName = [
        basicInfo?['brand_display_name'],
        basicInfo?['display_name'],
        basicInfo?['legal_name'],
      ]
          .map((value) => value?.toString().trim() ?? '')
          .firstWhere((value) => value.isNotEmpty, orElse: () => '');
      final resolvedPrefix = _voucherPrefixFromShopName(sourceName);
      if (resolvedPrefix.isNotEmpty && resolvedPrefix != _voucherPrefix) {
        _voucherPrefix = resolvedPrefix;
        notifyListeners();
      }
    } catch (error) {
      AppLogger.debug('Purchase voucher prefix sync failed: $error');
    }
  }

  String _voucherPrefixFromShopName(String value) {
    return PosInvoiceSeriesFormatter.businessCode(value);
  }

  Future<void> _syncNextPurchaseSequence() async {
    _purchaseNo = await _purchaseRepository.getNextSequence(
      voucherPrefix: _voucherPrefix,
      documentCode: 'PUR',
      yearToken: _voucherYearToken,
    );
    notifyListeners();
  }

  void _addPaymentListeners() {
    cashCtrl.addListener(_notify);
    upiCtrl.addListener(_notify);
    cardCtrl.addListener(_notify);
  }

  void _notify() => notifyListeners();

  void addItem() {
    final item = PurchaseItemModel();
    item.addListener(_notify);
    items.add(item);
    notifyListeners();
    unawaited(applyPurchaseMasterBuyRate(item, force: true));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || item.isDisposed || !items.contains(item)) {
        return;
      }
      item.firstFieldFocus.requestFocus();
      if (tableScrollCtrl.hasClients) {
        tableScrollCtrl.animateTo(
          tableScrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void removeItem(int index) {
    if (index < 0 || index >= items.length) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final item = items.removeAt(index);
    item.removeListener(_notify);
    notifyListeners();
    _disposeItemAfterUnmount(item);
  }

  Future<void> applyPurchaseMasterBuyRate(
    PurchaseItemModel item, {
    bool force = false,
  }) async {
    final metalSnapshot = item.metal;
    final purityText = item.purityCtrl.text.trim();
    final purityPercent = item.purity;
    final quote = await _rateQuoteService.buyingQuote(
      metal: _rateMetalFromPurchase(metalSnapshot),
      purityLabel: purityText.isEmpty ? null : purityText,
      purityPercent: purityText.isEmpty ? null : purityPercent,
    );

    if (_disposed || item.isDisposed || !items.contains(item)) {
      return;
    }

    if (item.metal != metalSnapshot ||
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

  MetalRateMetal _rateMetalFromPurchase(PurchaseMetalType metal) {
    switch (metal) {
      case PurchaseMetalType.gold:
        return MetalRateMetal.gold;
      case PurchaseMetalType.silver:
        return MetalRateMetal.silver;
      case PurchaseMetalType.platinum:
        return MetalRateMetal.platinum;
      case PurchaseMetalType.diamond:
        return MetalRateMetal.diamond;
    }
  }

  Future<void> searchCustomers(String query) => _runSearchCustomers(query);

  Future<void> selectCustomer(CustomerListItemModel customer) =>
      _runSelectCustomer(customer);

  Future<bool> quickCreateSeller() => _runQuickCreateSeller();

  void clearCounterpartySuggestions() => _runClearCounterpartySuggestions();

  void clearCounterpartySelection({bool clearFields = false}) =>
      _runClearCounterpartySelection(clearFields: clearFields);

  double get totalGoldValue => _sumByMetal(PurchaseMetalType.gold);
  double get totalSilverValue => _sumByMetal(PurchaseMetalType.silver);
  double get totalPlatinumValue => _sumByMetal(PurchaseMetalType.platinum);
  double get totalDiamondValue => _sumByMetal(PurchaseMetalType.diamond);

  double get totalGoldFine => _fineByMetal(PurchaseMetalType.gold);
  double get totalSilverFine => _fineByMetal(PurchaseMetalType.silver);
  double get totalPlatinumFine => _fineByMetal(PurchaseMetalType.platinum);
  double get totalDiamondFine => _fineByMetal(PurchaseMetalType.diamond);

  double get grossPurchaseAmount =>
      items.fold(0.0, (sum, item) => sum + item.totalValue);

  double get discountValueInput => 0.0;
  double get discountAmount => 0.0;
  double get netPurchaseAmount => grossPurchaseAmount;

  double get grandTotal => netPurchaseAmount;

  double get cashPaid => _parseAmount(cashCtrl.text);
  double get upiPaid => _parseAmount(upiCtrl.text);
  double get cardPaid => _parseAmount(cardCtrl.text);
  double get totalPaid => cashPaid + upiPaid + cardPaid;
  double get balanceDue => grandTotal - totalPaid;
  bool get hasPendingSellerPayout => balanceDue > 0.005;
  bool get hasSellerPayoutExcess => balanceDue < -0.005;

  String? get invoiceReadinessError {
    final enteredItems = items.where((item) => item.hasContent).toList();
    if (enteredItems.isEmpty) {
      return 'Add at least one purchase item before generating invoice.';
    }
    if (enteredItems.any((item) => !item.isValidEntry)) {
      return 'Complete every purchase line with a net weight and rate before generating invoice.';
    }
    if (nameCtrl.text.trim().isEmpty) {
      return 'Enter or select the customer seller before generating invoice.';
    }
    if (totalPaid <= 0.005) {
      return 'Enter at least one seller payout amount before generating invoice.';
    }
    if (hasPendingSellerPayout && payoutCommitmentDate == null) {
      return 'Select payout commitment date for remaining seller payout.';
    }
    return null;
  }

  void setPayoutCommitmentDate(DateTime? date) {
    payoutCommitmentDate =
        date == null ? null : DateTime(date.year, date.month, date.day);
    payoutCommitmentDateCtrl.text = payoutCommitmentDate == null
        ? ''
        : formatDisplayDate(payoutCommitmentDate!);
    notifyListeners();
  }

  void clearPayoutCommitmentDate() => setPayoutCommitmentDate(null);

  void setSellerPhoto(String path) {
    final normalized = path.trim();
    sellerPhotoPath = normalized.isEmpty ? null : normalized;
    notifyListeners();
  }

  void clearSellerPhoto() {
    sellerPhotoPath = null;
    notifyListeners();
  }

  static String formatDisplayDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  Future<bool> savePurchase() => _runSavePurchase();

  @override
  void notifyListeners() {
    if (_disposed) {
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    FocusManager.instance.primaryFocus?.unfocus();
    for (final item in items) {
      item.removeListener(_notify);
      if (!item.isDisposed) {
        item.dispose();
      }
    }
    items.clear();
    mobileCtrl.dispose();
    nameCtrl.dispose();
    cityCtrl.dispose();
    panCtrl.dispose();
    cashCtrl.dispose();
    upiCtrl.dispose();
    cardCtrl.dispose();
    payoutCommitmentDateCtrl.dispose();
    tableScrollCtrl.dispose();
    super.dispose();
  }
}

class _SellerIdentityValues {
  final String? panNumber;
  final String? idProofType;
  final String? idProofNumber;

  const _SellerIdentityValues({
    this.panNumber,
    this.idProofType,
    this.idProofNumber,
  });
}
