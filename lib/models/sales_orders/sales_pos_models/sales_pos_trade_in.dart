part of 'sales_pos_models.dart';

class TradeInItemModel extends ChangeNotifier {
  MetalType _metal;

  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController grossCtrl = TextEditingController();
  final TextEditingController lessCtrl = TextEditingController();
  final TextEditingController purityCtrl = TextEditingController();
  final TextEditingController rateCtrl = TextEditingController();

  final FocusNode firstFieldFocus = FocusNode();

  // --- CACHED NUMERIC STATES ---
  double _grossWt = 0.0;
  double _lessWt = 0.0;
  double _purity = 100.0;
  double _rate = 0.0;
  bool _isApplyingMasterRate = false;
  bool _rateFromMetalRateMaster = false;
  String? _rateSourceLabel;

  TradeInItemModel({
    MetalType metal = MetalType.gold,
  }) : _metal = metal {
    purityCtrl.text = "100";

    //  Value equality listeners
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

    purityCtrl.addListener(() {
      final val = _parseSafeNumber(purityCtrl.text);
      if (_purity != val) {
        _purity = val;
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
  }

  MetalType get metal => _metal;
  double get netWt => (_grossWt - _lessWt).clamp(0.0, double.infinity);
  double get rate => _rate;
  double get purityPercent => _purity;
  bool get rateFromMetalRateMaster => _rateFromMetalRateMaster;
  String? get rateSourceLabel => _rateSourceLabel;

  double get fineWt {
    return _roundWeight3(netWt * (_purity / 100));
  }

  double get totalValue {
    return fineWt * _rate;
  }

  void updateMetal(MetalType newMetal) {
    if (_metal != newMetal) {
      _metal = newMetal;

      // Smart Auto-fill for UX
      if (newMetal == MetalType.silver) {
        purityCtrl.clear();
      } else if (purityCtrl.text.isEmpty) {
        purityCtrl.text = "100";
      }
      notifyListeners();
    }
  }

  bool applyMasterRate({
    required double rate,
    required String sourceLabel,
    bool force = false,
  }) {
    if (rate <= 0) {
      return false;
    }
    final hasManualRate =
        rateCtrl.text.trim().isNotEmpty && !_rateFromMetalRateMaster;
    if (hasManualRate && !force) {
      return false;
    }

    final formatted = _formatMasterInput(rate);
    _isApplyingMasterRate = true;
    rateCtrl.text = formatted;
    rateCtrl.selection = TextSelection.collapsed(offset: formatted.length);
    _isApplyingMasterRate = false;

    _rate = rate;
    _rateFromMetalRateMaster = true;
    _rateSourceLabel = sourceLabel;
    notifyListeners();
    return true;
  }

  void clearMasterRateIfOwned() {
    if (!_rateFromMetalRateMaster) {
      return;
    }
    _isApplyingMasterRate = true;
    rateCtrl.clear();
    _isApplyingMasterRate = false;
    _rate = 0.0;
    _rateFromMetalRateMaster = false;
    _rateSourceLabel = null;
    notifyListeners();
  }

  @override
  void dispose() {
    descCtrl.dispose();
    grossCtrl.dispose();
    lessCtrl.dispose();
    purityCtrl.dispose();
    rateCtrl.dispose();
    firstFieldFocus.dispose();
    super.dispose();
  }
}
