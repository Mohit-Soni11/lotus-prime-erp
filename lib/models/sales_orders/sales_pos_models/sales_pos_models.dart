import 'package:flutter/material.dart';

import '../../../features/sales_pos/domain/services/pos_item_unit_profile.dart';
import '../../../features/sales_pos/domain/services/pos_number_formatter.dart';
import '../../../features/sales_pos/domain/services/pos_number_parser.dart';
import '../../../features/sales_pos/domain/services/pos_weight_math.dart';
import '../sales_pos_enums/sales_pos_enums.dart';
part 'sales_pos_pricing_and_stock.dart';
part 'sales_pos_trade_in.dart';

double _parseSafeNumber(String text) {
  return PosNumberParser.parseNonNegative(text);
}

//  Converts purity labels to their effective fine percentages.
// "22KT"  91.67%, "925"  92.5%, "75.5"  75.5% (custom input)
double _purityLabelToPercent(String label) {
  const map = <String, double>{
    '24KT': 99.9,
    '22KT': 91.67,
    '18KT': 75.0,
    '14KT': 58.3,
    '9KT': 37.5,
    '999': 99.9,
    '925': 92.5,
    '800': 80.0,
    '750': 75.0,
    '700': 70.0,
    '950PT': 95.0,
    '900PT': 90.0,
    '850PT': 85.0,
    'VVS1': 100.0,
    'VVS2': 100.0,
    'VS1': 100.0,
    'VS2': 100.0,
    'SI1': 100.0,
    'SI2': 100.0,
  };
  final cleaned = label.trim().toUpperCase();
  if (map.containsKey(cleaned)) return map[cleaned]!;
  // User typed raw percentage (e.g. "91.67" or "75")
  final explicitPercent = cleaned.endsWith('%');
  final raw = _parseSafeNumber(explicitPercent
      ? cleaned.substring(0, cleaned.length - 1).trim()
      : cleaned);
  if (raw <= 100) return raw;
  if (!explicitPercent &&
      raw >= 100 &&
      raw <= 999 &&
      raw == raw.roundToDouble()) {
    return raw / 10;
  }
  return 0;
}

String _formatMasterInput(double value) {
  return PosNumberFormatter.compact(value);
}

double _roundWeight3(double value) {
  return PosWeightMath.roundToThreeDecimals(value);
}

class SaleItemModel extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  static const int _maxPieceWiseHuidSlots = 12;

  MetalType _metal;
  MakingChargeType _makingChargeType;
  bool _isLessPerPiece;
  PosItemUnitProfile _unitProfile = PosItemUnitProfile.pieces;
  String? _invoiceUnitLabelOverride;
  int? _linkedStockItemId;
  int? _linkedStockUnitId;
  String? _linkedStockSku;
  String _linkedStockCategory = '';
  double _linkedStockUnitCost = 0.0;
  double _linkedStockSnapshotNetWeight = 0.0;
  bool _isApplyingSmartQuantity = false;
  bool _isApplyingStockReferenceSnapshot = false;
  bool _quantityManuallyChanged = false;
  bool _unitProfileManuallySet = false;

  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController pcsCtrl = TextEditingController(text: '1');
  final TextEditingController huidCtrl = TextEditingController();
  final List<TextEditingController> _extraHuidCtrls = [];
  final TextEditingController purityCtrl = TextEditingController();
  final TextEditingController grossCtrl = TextEditingController();
  final TextEditingController lessCtrl = TextEditingController();
  final TextEditingController rateCtrl = TextEditingController();
  final TextEditingController makingCtrl = TextEditingController();

  final FocusNode firstFieldFocus = FocusNode(); // description
  //  Focus nodes support predictable Tab and Enter navigation.
  final FocusNode pcsFocus = FocusNode();
  final FocusNode huidFocus = FocusNode();
  final List<FocusNode> _extraHuidFocusNodes = [];
  final FocusNode purityFocus = FocusNode();
  final FocusNode grossFocus = FocusNode();
  final FocusNode lessFocus = FocusNode();
  final FocusNode rateFocus = FocusNode();
  final FocusNode makingFocus = FocusNode();

  // --- CACHED NUMERIC STATES (For Zero-Lag Equality Checks) ---
  int _pcs = 1;
  double _grossWt = 0.0;
  double _lessWt = 0.0;
  double _rate = 0.0;
  double _makingInput = 0.0;
  bool _isApplyingMasterRate = false;
  bool _isApplyingMasterMaking = false;
  bool _rateFromMetalRateMaster = false;
  bool _makingFromMetalRateMaster = false;
  String? _rateSourceLabel;
  String? _makingSourceLabel;
  String? _invoiceHsnCode;
  //  Store purity as the display label, such as "22KT" or "925".
  String _tunchLabel = '';

  SaleItemModel({
    MetalType metal = MetalType.gold,
    MakingChargeType makingChargeType = MakingChargeType.perGram,
    bool isLessPerPiece = false,
  })  : _metal = metal,
        _makingChargeType = makingChargeType,
        _isLessPerPiece = isLessPerPiece {
    descCtrl.addListener(() {
      _clearStockReferenceOnManualEdit();
      _applySmartUnitFromDescription();
    });

    //  Value equality listeners
    pcsCtrl.addListener(() {
      //  Quantity is constrained to positive whole numbers.
      final val = (int.tryParse(pcsCtrl.text) ?? 1).clamp(1, 9999);
      if (!_isApplyingSmartQuantity) {
        _quantityManuallyChanged = true;
      }
      if (_pcs != val) {
        _pcs = val;
        _syncHuidInputsWithPieceCount();
        notifyListeners();
      }
    });

    grossCtrl.addListener(() {
      final val = _parseSafeNumber(grossCtrl.text);
      if (_grossWt != val) {
        _grossWt = val;
        notifyListeners();
      }
    });

    lessCtrl.addListener(() {
      final val = _parseSafeNumber(lessCtrl.text);
      if (_lessWt != val) {
        _lessWt = val;
        notifyListeners();
      }
    });

    rateCtrl.addListener(() {
      final val = _parseSafeNumber(rateCtrl.text);
      if (_rate != val) {
        _rate = val;
        if (!_isApplyingMasterRate) {
          _rateFromMetalRateMaster = false;
          _rateSourceLabel = null;
        }
        notifyListeners();
      }
    });

    makingCtrl.addListener(() {
      final val = _parseSafeNumber(makingCtrl.text);
      if (_makingInput != val) {
        _makingInput = val;
        if (!_isApplyingMasterMaking) {
          _makingFromMetalRateMaster = false;
          _makingSourceLabel = null;
        }
        notifyListeners();
      }
    });

    // Track label string ("22KT","925") not stripped number
    purityCtrl.addListener(() {
      final label = purityCtrl.text;
      if (_tunchLabel != label) {
        _clearStockReferenceOnManualEdit();
        _tunchLabel = label;
        notifyListeners();
      }
    });
  }

  // --- GETTERS ---
  MetalType get metal => _metal;
  MakingChargeType get makingChargeType => _makingChargeType;
  bool get isLessPerPiece => _isLessPerPiece;
  PosItemUnitProfile get unitProfile => _unitProfile;
  String get unitDisplayName => _unitProfile.displayName;
  String get unitShortName => _unitProfile.shortName;
  String get invoiceUnitLabel =>
      _invoiceUnitLabelOverride ?? _unitProfile.shortName;
  String? get invoiceUnitLabelOverride => _invoiceUnitLabelOverride;
  List<PosItemUnitProfile> get availableUnitProfiles =>
      PosItemUnitProfile.invoiceOptionsForMetal(_metal);
  int? get linkedStockItemId => _linkedStockItemId;
  int? get linkedStockUnitId => _linkedStockUnitId;
  String? get linkedStockSku => _linkedStockSku;
  String get linkedStockCategory => _linkedStockCategory;
  double get linkedStockUnitCost => _linkedStockUnitCost;
  double get linkedStockSnapshotNetWeight => _linkedStockSnapshotNetWeight;
  bool get hasLinkedStock => _linkedStockItemId != null;
  bool get hasStockCost => _linkedStockUnitCost > 0;
  double get linkedStockCostBasis {
    if (!hasStockCost) {
      return 0.0;
    }
    if (_linkedStockSnapshotNetWeight <= 0 || netWt <= 0) {
      return _linkedStockUnitCost;
    }
    final factor = (netWt / _linkedStockSnapshotNetWeight).clamp(0.0, 1.0);
    return _linkedStockUnitCost * factor;
  }

  double get stockProfitAmount =>
      hasStockCost ? totalValue - linkedStockCostBasis : 0.0;
  bool get isBelowStockCost =>
      hasStockCost && totalValue < linkedStockCostBasis;
  bool get isAtStockCost =>
      hasStockCost && (totalValue - linkedStockCostBasis).abs() <= 0.5;
  bool get shouldWarnStockCost => isBelowStockCost || isAtStockCost;
  bool get rateFromMetalRateMaster => _rateFromMetalRateMaster;
  bool get makingFromMetalRateMaster => _makingFromMetalRateMaster;
  String? get rateSourceLabel => _rateSourceLabel;
  String? get makingSourceLabel => _makingSourceLabel;
  String? get invoiceHsnCode => _invoiceHsnCode;

  // --- CORE WEIGHT LOGIC ---
  int get pcs => _pcs;
  int get huidSlotCount {
    if (!_unitProfile.usesPieceWiseHuid) return 1;
    final stockPieceCount = _pcs * _unitProfile.stockPiecesPerUnit;
    final expectedPieces = stockPieceCount > _unitProfile.stockPiecesPerUnit
        ? stockPieceCount
        : _unitProfile.stockPiecesPerUnit;
    if (expectedPieces <= 1 || expectedPieces > _maxPieceWiseHuidSlots) {
      return 1;
    }
    return expectedPieces;
  }

  List<TextEditingController> get huidControllers =>
      List.unmodifiable([huidCtrl, ..._extraHuidCtrls]);

  List<FocusNode> get huidFocusNodes =>
      List.unmodifiable([huidFocus, ..._extraHuidFocusNodes]);

  List<String> get huidValues {
    final values = <String>[];
    for (final controller in huidControllers) {
      values.addAll(_splitHuidText(controller.text));
    }
    return values;
  }

  String get huidText => huidValues.join(', ');
  String get primaryHuidText => huidValues.isEmpty ? '' : huidValues.first;

  double get totalLessWt => _isLessPerPiece ? (_lessWt * _pcs) : _lessWt;
  //  Net weight is clamped at zero when deductions exceed gross weight.
  double get netWt => (_grossWt - totalLessWt).clamp(0.0, double.infinity);
  double get rate => _rate;
  //  Fine weight uses the percentage mapped from the purity label.
  double get tunch => _purityLabelToPercent(_tunchLabel);
  double get fineWt => _roundWeight3(netWt * (tunch / 100));

  // --- RETAIL LOGIC ---
  double get makingAmt {
    switch (_makingChargeType) {
      case MakingChargeType.percentage:
        return (netWt * _rate) * (_makingInput / 100);
      case MakingChargeType.perKg:
        return _makingInput * (netWt / 1000);
      case MakingChargeType.perGram:
        return _makingInput * netWt;
      case MakingChargeType.perPiece:
        return _makingInput * _pcs;
    }
  }

  double get totalValue => (netWt * _rate) + makingAmt;

  // --- WHOLESALE LOGIC ---
  double get wholesaleLabourAmt {
    switch (_makingChargeType) {
      case MakingChargeType.perPiece:
        return _makingInput * _pcs;
      case MakingChargeType.perKg:
        return _makingInput * (netWt / 1000);
      case MakingChargeType.perGram:
        return _makingInput * netWt;
      case MakingChargeType.percentage:
        return (netWt * _rate) * (_makingInput / 100);
    }
  }

  // --- ACTIONS ---
  void updateMetal(MetalType newMetal) {
    if (_metal != newMetal) {
      _clearStockReferenceOnManualEdit();
      _metal = newMetal;
      if (!availableUnitProfiles
          .any((unit) => unit.code == _unitProfile.code)) {
        _unitProfile = PosItemUnitProfile.pieces;
        _unitProfileManuallySet = false;
      }
      _applySmartUnitFromDescription(notify: false);
      notifyListeners();
    }
  }

  void setUnitProfile(PosItemUnitProfile profile) {
    if (!availableUnitProfiles.any((unit) => unit.code == profile.code)) {
      return;
    }
    _unitProfileManuallySet = true;
    _applyUnitProfile(profile);
  }

  void setStoredUnitProfile(PosItemUnitProfile profile) {
    _unitProfileManuallySet = true;
    _applyUnitProfile(profile);
  }

  void setInvoiceUnitLabel(String? label) {
    final normalized = label?.trim().replaceAll(RegExp(r'\s+'), ' ');
    final next = normalized == null ||
            normalized.isEmpty ||
            normalized.toUpperCase() == _unitProfile.shortName
        ? null
        : normalized;
    if (_invoiceUnitLabelOverride == next) return;
    _invoiceUnitLabelOverride = next;
    notifyListeners();
  }

  void setInvoiceHsnCode(String? value) {
    final normalized = value?.trim();
    _invoiceHsnCode =
        normalized == null || normalized.isEmpty ? null : normalized;
  }

  void setHuidText(String value) {
    setHuidValues(_splitHuidText(value));
  }

  void setHuidValues(List<String> values) => _runSetHuidValues(values);

  bool applyMasterRate({
    required double rate,
    required String sourceLabel,
    bool force = false,
  }) =>
      _runApplyMasterRate(rate: rate, sourceLabel: sourceLabel, force: force);

  void clearMasterRateIfOwned() => _runClearMasterRateIfOwned();

  bool applyMasterMaking({
    required double makingPercent,
    required double makingPerGram,
    required String sourceLabel,
    bool force = false,
  }) =>
      _runApplyMasterMaking(
          makingPercent: makingPercent,
          makingPerGram: makingPerGram,
          sourceLabel: sourceLabel,
          force: force);

  void clearMasterMakingIfOwned() => _runClearMasterMakingIfOwned();

  void toggleLessWeightType() => _runToggleLessWeightType();

  void resetMakingForSale({required bool isWholesale}) {
    makingCtrl.clear();
    _makingFromMetalRateMaster = false;
    _makingSourceLabel = null;
    _makingChargeType = !isWholesale && metal == MetalType.gold
        ? MakingChargeType.percentage
        : MakingChargeType.perGram;
    _publishChange();
  }

  void toggleMakingChargeType({required bool isWholesale}) =>
      _runToggleMakingChargeType(isWholesale: isWholesale);

  void attachStockReference({
    required int stockItemId,
    required String sku,
    String category = '',
    int? stockUnitId,
    double stockUnitCost = 0.0,
    double stockSnapshotNetWeight = 0.0,
  }) =>
      _runAttachStockReference(
          stockItemId: stockItemId,
          sku: sku,
          category: category,
          stockUnitId: stockUnitId,
          stockUnitCost: stockUnitCost,
          stockSnapshotNetWeight: stockSnapshotNetWeight);

  void applyStockReferenceSnapshot({
    required List<String> huids,
    required double grossWeight,
    required double lessWeight,
    required int stockItemId,
    required String sku,
    String category = '',
    int? stockUnitId,
    double stockUnitCost = 0.0,
  }) =>
      _runApplyStockReferenceSnapshot(
          huids: huids,
          grossWeight: grossWeight,
          lessWeight: lessWeight,
          stockItemId: stockItemId,
          sku: sku,
          category: category,
          stockUnitId: stockUnitId,
          stockUnitCost: stockUnitCost);

  void clearStockReference() => _runClearStockReference();

  @override
  void dispose() {
    descCtrl.dispose();
    pcsCtrl.dispose();
    huidCtrl.dispose();
    for (final controller in _extraHuidCtrls) {
      controller.dispose();
    }
    purityCtrl.dispose();
    grossCtrl.dispose();
    lessCtrl.dispose();
    rateCtrl.dispose();
    makingCtrl.dispose();
    firstFieldFocus.dispose();
    //  Dispose field focus nodes.
    pcsFocus.dispose();
    huidFocus.dispose();
    for (final focusNode in _extraHuidFocusNodes) {
      focusNode.dispose();
    }
    purityFocus.dispose();
    grossFocus.dispose();
    lessFocus.dispose();
    rateFocus.dispose();
    makingFocus.dispose();
    super.dispose();
  }
}
