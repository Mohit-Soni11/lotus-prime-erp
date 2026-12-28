part of '../pos_billing_controller.dart';

mixin _BillingInputs on ChangeNotifier {
  // --- GLOBAL CONFIG ---
  //  Shop name is loaded from the active shop setup.
  String shopName = "";
  String _shopStateCode = '';
  String _shopStateName = '';
  String _placeOfSupplyStateCode = '';

  final Set<MetalType> _settleFirstMetals = <MetalType>{};
  final Map<MetalType, double> _metalDiscounts = <MetalType, double>{};
  final Map<MetalType, double> _manualPaidByMetal = <MetalType, double>{};
  bool _manualMetalSettlement = false;

  double _makingGstRate = PosBillingController._defaultMakingGstRate;
  bool _roundOffGstAmount = true;
  List<HsnCodeModel> _hsnClassifications = defaultHsnCodeModels();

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

  int? editingBillId;
  DateTime? editingBillDate;
  double _laterReceipts = 0;
  double get laterReceipts => _laterReceipts;
  bool isLoadingEditBill = false;
  String? editLoadError;
  bool get isEditingExistingBill => editingBillId != null;

  int? convertedAdvanceOrderId;
  String? convertedAdvanceOrderNo;
  SaleItemModel? _convertedAdvanceSaleItem;
  bool isLoadingAdvanceConversion = false;
  String? advanceConversionError;
  bool get isConvertingAdvance => convertedAdvanceOrderId != null;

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
}

extension _InputListeners on PosBillingController {
  void _disposeInputs() {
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
  }

  void _bindInputs() {
    nameCtrl.addListener(notifyListeners);
    cityCtrl.addListener(notifyListeners);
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
  }
}
