part of 'sales_pos_models.dart';

extension _SalesPosPricingAndStock on SaleItemModel {
  void _runSetHuidValues(List<String> values) {
    _clearStockReferenceOnManualEdit();
    final normalizedValues = values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    _syncHuidInputsWithPieceCount();
    final controllers = huidControllers;
    for (var index = 0; index < controllers.length; index++) {
      final text =
          index < normalizedValues.length ? normalizedValues[index] : '';
      if (controllers[index].text != text) {
        controllers[index].text = text;
      }
    }
    if (controllers.length == 1 && normalizedValues.length > 1) {
      huidCtrl.text = normalizedValues.join(', ');
    }
    _publishChange();
  }

  bool _runApplyMasterRate({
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
    _publishChange();
    return true;
  }

  void _runClearMasterRateIfOwned() {
    if (!_rateFromMetalRateMaster) {
      return;
    }
    _isApplyingMasterRate = true;
    rateCtrl.clear();
    _isApplyingMasterRate = false;
    _rate = 0.0;
    _rateFromMetalRateMaster = false;
    _rateSourceLabel = null;
    _publishChange();
  }

  bool _runApplyMasterMaking({
    required double makingPercent,
    required double makingPerGram,
    required String sourceLabel,
    bool force = false,
  }) {
    if (makingPercent <= 0 && makingPerGram <= 0) {
      return false;
    }
    final hasManualMaking =
        makingCtrl.text.trim().isNotEmpty && !_makingFromMetalRateMaster;
    if (hasManualMaking && !force) {
      return false;
    }

    final usePerGram = makingPerGram > 0;
    _makingChargeType =
        usePerGram ? MakingChargeType.perGram : MakingChargeType.percentage;
    final value = usePerGram ? makingPerGram : makingPercent;
    final formatted = _formatMasterInput(value);

    _isApplyingMasterMaking = true;
    makingCtrl.text = formatted;
    makingCtrl.selection = TextSelection.collapsed(offset: formatted.length);
    _isApplyingMasterMaking = false;

    _makingInput = value;
    _makingFromMetalRateMaster = true;
    _makingSourceLabel = sourceLabel;
    _publishChange();
    return true;
  }

  void _runClearMasterMakingIfOwned() {
    if (!_makingFromMetalRateMaster) {
      return;
    }
    _isApplyingMasterMaking = true;
    makingCtrl.clear();
    _isApplyingMasterMaking = false;
    _makingInput = 0.0;
    _makingFromMetalRateMaster = false;
    _makingSourceLabel = null;
    _publishChange();
  }

  void _runToggleLessWeightType() {
    _isLessPerPiece = !_isLessPerPiece;
    _publishChange();
  }

  void _runToggleMakingChargeType({required bool isWholesale}) {
    _makingFromMetalRateMaster = false;
    _makingSourceLabel = null;
    if (isWholesale) {
      // Wholesale: Only perGram -> perKg -> perPiece
      if (_makingChargeType == MakingChargeType.perGram) {
        _makingChargeType = MakingChargeType.perKg;
      } else if (_makingChargeType == MakingChargeType.perKg) {
        _makingChargeType = MakingChargeType.perPiece;
      } else {
        _makingChargeType = MakingChargeType.perGram;
      }
    } else {
      // Retail: Only perGram -> perPiece -> percentage
      if (_makingChargeType == MakingChargeType.perGram) {
        _makingChargeType = MakingChargeType.perPiece;
      } else if (_makingChargeType == MakingChargeType.perPiece) {
        _makingChargeType = MakingChargeType.percentage;
      } else {
        _makingChargeType = MakingChargeType.perGram;
      }
    }
    _publishChange();
  }

  void _runAttachStockReference({
    required int stockItemId,
    required String sku,
    required String category,
    int? stockUnitId,
    double stockUnitCost = 0.0,
    double stockSnapshotNetWeight = 0.0,
  }) {
    final normalizedSku = sku.trim();
    final didChange = _linkedStockItemId != stockItemId ||
        _linkedStockUnitId != stockUnitId ||
        _linkedStockSku != normalizedSku ||
        _linkedStockCategory != category ||
        _linkedStockUnitCost != stockUnitCost ||
        _linkedStockSnapshotNetWeight != stockSnapshotNetWeight;
    _linkedStockItemId = stockItemId;
    _linkedStockUnitId = stockUnitId;
    _linkedStockSku = normalizedSku;
    _linkedStockCategory = category;
    _linkedStockUnitCost = stockUnitCost;
    _linkedStockSnapshotNetWeight = stockSnapshotNetWeight;
    if (didChange) {
      _publishChange();
    }
  }

  void _runApplyStockReferenceSnapshot({
    required List<String> huids,
    required double grossWeight,
    required double lessWeight,
    required int stockItemId,
    required String sku,
    required String category,
    int? stockUnitId,
    double stockUnitCost = 0.0,
  }) {
    _isApplyingStockReferenceSnapshot = true;
    try {
      setHuidValues(huids);
      grossCtrl.text = PosNumberFormatter.weight(grossWeight);
      lessCtrl.text = PosNumberFormatter.weight(lessWeight);
      attachStockReference(
        stockItemId: stockItemId,
        stockUnitId: stockUnitId,
        stockUnitCost: stockUnitCost,
        stockSnapshotNetWeight:
            (grossWeight - lessWeight).clamp(0.0, double.infinity).toDouble(),
        sku: sku,
        category: category,
      );
    } finally {
      _isApplyingStockReferenceSnapshot = false;
    }
  }

  void _runClearStockReference() {
    if (_linkedStockItemId == null &&
        _linkedStockUnitId == null &&
        _linkedStockSku == null &&
        _linkedStockUnitCost <= 0) {
      return;
    }
    _linkedStockItemId = null;
    _linkedStockUnitId = null;
    _linkedStockSku = null;
    _linkedStockCategory = '';
    _linkedStockUnitCost = 0.0;
    _linkedStockSnapshotNetWeight = 0.0;
    _publishChange();
  }

  void _clearStockReferenceOnManualEdit() {
    if (_isApplyingStockReferenceSnapshot) {
      return;
    }
    clearStockReference();
  }

  void _applySmartUnitFromDescription({bool notify = true}) {
    if (_unitProfileManuallySet) {
      return;
    }
    final next = PosItemUnitProfile.infer(
      metal: _metal,
      itemName: descCtrl.text,
    );
    if (next.code == _unitProfile.code) {
      return;
    }

    _applyUnitProfile(next, notify: notify);
  }

  void _applyUnitProfile(
    PosItemUnitProfile next, {
    bool notify = true,
  }) {
    if (next.code == _unitProfile.code) {
      _syncHuidInputsWithPieceCount();
      if (notify) {
        _publishChange();
      }
      return;
    }

    final previousDefaultPieces = _unitProfile.defaultPieceCount;
    _unitProfile = next;
    final canApplyDefaultQuantity = !_quantityManuallyChanged ||
        pcsCtrl.text.trim().isEmpty ||
        _pcs == previousDefaultPieces;

    if (canApplyDefaultQuantity) {
      _isApplyingSmartQuantity = true;
      pcsCtrl.text = next.defaultPieceCount.toString();
      pcsCtrl.selection = TextSelection.collapsed(offset: pcsCtrl.text.length);
      _isApplyingSmartQuantity = false;
      _quantityManuallyChanged = false;
      _pcs = next.defaultPieceCount;
    }
    _syncHuidInputsWithPieceCount();
    if (notify) {
      _publishChange();
    }
  }

  void _syncHuidInputsWithPieceCount() {
    final targetCount = huidSlotCount;
    final existingValues = huidValues;
    while (_extraHuidCtrls.length < targetCount - 1) {
      final controller = TextEditingController();
      _extraHuidCtrls.add(controller);
      _extraHuidFocusNodes.add(FocusNode());
    }
    while (_extraHuidCtrls.length > targetCount - 1) {
      final controller = _extraHuidCtrls.removeLast();
      controller.dispose();
      _extraHuidFocusNodes.removeLast().dispose();
    }
    _applyHuidValuesToVisibleInputs(existingValues);
  }

  void _applyHuidValuesToVisibleInputs(List<String> values) {
    if (values.isEmpty) return;
    final controllers = huidControllers;
    if (controllers.length == 1 && values.length > 1) {
      if (huidCtrl.text != values.join(', ')) {
        huidCtrl.text = values.join(', ');
      }
      return;
    }
    for (var index = 0; index < controllers.length; index++) {
      final nextText = index < values.length ? values[index] : '';
      if (controllers[index].text != nextText) {
        controllers[index].text = nextText;
      }
    }
  }

  List<String> _splitHuidText(String value) {
    return value
        .split(RegExp(r'[,;/\s]+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
  }
}
