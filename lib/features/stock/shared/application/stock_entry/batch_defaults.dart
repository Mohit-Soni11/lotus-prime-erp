part of '../add_stock_controller.dart';

extension _BatchDefaults on AddStockController {
  Future<void> _loadPurityStockSummary() async {
    _isLoadingStockSummary = true;
    _notifyStockChanged();

    try {
      _purityStockSummary = await DirectStockIntakeRepository(_db)
          .availableWeightByPurity(_selectedMetal);
    } catch (_) {
      _purityStockSummary = {};
    }

    _isLoadingStockSummary = false;
    _notifyStockChanged();
  }

  Future<void> _loadGoldRateSnapshot() async {
    _isLoadingGoldRates = true;
    _notifyStockChanged();

    try {
      final masterProfile =
          await MetalRateRepository().loadProfile(MetalRateMetal.gold);
      final masterRates = <String, double>{};
      for (final plan in masterProfile.purityPlans) {
        final key = AddStockPurityUtils.normaliseRateKey(plan.label);
        final rate = plan.manualDisplayRatePer10g > 0
            ? plan.manualDisplayRatePer10g
            : masterProfile.marketParityRateFor(plan);
        if (key.isNotEmpty && rate > 0) {
          masterRates[key] = rate;
        }
      }

      _goldRateByPurityPer10g = masterRates;
      _gold24kRatePer10g = masterRates['24K'] ?? 0.0;
      _gold22kRatePer10g = masterRates['22K'] ?? 0.0;
      _gold18kRatePer10g = masterRates['18K'] ?? 0.0;
      _gold14kRatePer10g = masterRates['14K'] ?? 0.0;
      _gold9kRatePer10g = masterRates['9K'] ?? 0.0;
      _goldRateDate = masterProfile.updatedAt;
    } catch (_) {
      _gold24kRatePer10g = 0.0;
      _gold22kRatePer10g = 0.0;
      _gold18kRatePer10g = 0.0;
      _gold14kRatePer10g = 0.0;
      _gold9kRatePer10g = 0.0;
      _goldRateByPurityPer10g = {};
      _goldRateDate = null;
    }

    if (_manualGold24kRatePer10g == null || _manualGold24kRatePer10g! <= 0) {
      gold24kManualCtrl.text =
          AddStockPurityUtils.formatRateText(_gold24kRatePer10g);
    }

    _isLoadingGoldRates = false;
    _notifyStockChanged();
  }

  Future<void> _reloadSuppliers() async {
    _suppliers = await _supplierRepo.getAllSuppliers();
    _notifyStockChanged();
  }

  void _emitChange({bool clearMessages = true}) {
    if (clearMessages) {
      _errorMessage = null;
      _successMessage = null;
    }
    _notifyStockChanged();
  }

  StockRowEntry _buildEmptyRow() {
    final row = StockRowEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      hsnCode: defaultHsnCode,
    );

    if (_sameForAll) {
      row.supplierId = _sessionSupplierId;
      row.supplierName = _sessionSupplierName;
    }

    if (_selectedMetal == StockCategory.gold) {
      row.touchPercent = selectedPurityBasePercent;
      row.gstRate = _gstEnabled ? gstRate : 0.0;
      row.makingChargesType = MakingChargesType.perGram;
    }

    return row;
  }
}
