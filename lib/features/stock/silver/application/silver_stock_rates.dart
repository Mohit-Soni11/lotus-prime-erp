part of 'silver_stock_controller.dart';

extension _SilverStockRates on SilverStockController {
  Future<void> _loadSilverRateSnapshot() async {
    _isLoadingSilverRate = true;
    _publishChange();

    try {
      final masterProfile =
          await MetalRateRepository().loadProfile(MetalRateMetal.silver);
      final selectedKey = _normaliseSilverRateKey(_defaultSilverPurityLabel());
      var masterRate = 0.0;
      for (final plan in masterProfile.purityPlans) {
        final planKey = _normaliseSilverRateKey(plan.label);
        if (planKey == selectedKey) {
          masterRate = plan.manualDisplayRatePer10g > 0
              ? plan.manualDisplayRatePer10g
              : masterProfile.marketParityRateFor(plan);
          break;
        }
      }
      if (masterRate <= 0 && masterProfile.purityPlans.isNotEmpty) {
        final first = masterProfile.purityPlans.first;
        masterRate = first.manualDisplayRatePer10g > 0
            ? first.manualDisplayRatePer10g
            : masterProfile.marketParityRateFor(first);
      }

      if (masterRate > 0) {
        _silverRatePerKg = masterRate;
        _silverRateDate = masterProfile.updatedAt;
      } else {
        _silverRatePerKg = 0.0;
        _silverRateDate = null;
      }

      valuation.setRatePerBase(silverRatePerGram * 1000);

      for (final row in _silverRows) {
        row.applyPurchaseRate(silverRatePerGram, onlyIfEmpty: false);
      }
    } catch (_) {
      _silverRatePerKg = 0.0;
      _silverRateDate = null;
    }

    _isLoadingSilverRate = false;
    _publishChange();
  }

  String _defaultSilverPurityLabel() {
    final trimmed = purityDisplay.trim().toUpperCase();
    final codeMatch = RegExp(r'\b(999|925|800|700)\b').firstMatch(trimmed);
    if (codeMatch != null) {
      return codeMatch.group(1)!;
    }
    return trimmed;
  }

  String _normaliseSilverRateKey(String value) {
    final normalized = value.trim().toUpperCase();
    final codeMatch = RegExp(r'\b(999|925|800|700)\b').firstMatch(normalized);
    if (codeMatch != null) {
      return codeMatch.group(1)!;
    }
    final percentMatch =
        RegExp(r'(\d{1,3}(?:\.\d+)?)\s*%').firstMatch(normalized);
    if (percentMatch != null) {
      final percent = double.tryParse(percentMatch.group(1) ?? '');
      if (percent != null) {
        if (percent >= 99.5) return '999';
        if ((percent - 92.5).abs() <= 0.2) return '925';
        if ((percent - 80.0).abs() <= 0.2) return '800';
        if ((percent - 70.0).abs() <= 0.2) return '700';
        return percent.toStringAsFixed(2);
      }
    }
    return normalized.replaceAll(' ', '');
  }

  StockSubCategory _mapSilverSubCategory(String categoryLabel) {
    final normalized = categoryLabel.trim().toLowerCase();
    if (normalized.contains('anklet') || normalized.contains('payal')) {
      return StockSubCategory.anklet;
    }
    if (normalized.contains('chain')) {
      return StockSubCategory.chain;
    }
    if (normalized.contains('bracelet')) {
      return StockSubCategory.bracelet;
    }
    if (normalized.contains('bichhiya') || normalized.contains('toe ring')) {
      return StockSubCategory.ring;
    }
    if (normalized.contains('ring')) {
      return StockSubCategory.ring;
    }
    if (normalized.contains('bangle') || normalized.contains('kada')) {
      return StockSubCategory.bangle;
    }
    if (normalized.contains('pendant') || normalized.contains('locket')) {
      return StockSubCategory.pendant;
    }
    if (normalized.contains('necklace') || normalized.contains('set')) {
      return StockSubCategory.necklace;
    }
    if (normalized.contains('earring') || normalized.contains('jhumka')) {
      return StockSubCategory.earring;
    }
    return StockSubCategory.other;
  }

  void _syncPurchaseValuationRateToRows() {
    final gstChanged = _syncGstRateToRows();
    final ratePerGram = valuation.ratePerGram;
    if (ratePerGram <= 0) {
      if (gstChanged) _publishChange();
      return;
    }

    var changed = false;
    for (final row in _silverRows) {
      if ((row.purchaseRate - ratePerGram).abs() < 0.0001) {
        continue;
      }
      row.applyPurchaseRate(ratePerGram, onlyIfEmpty: false);
      changed = true;
    }

    if (changed || gstChanged) {
      _publishChange();
    }
  }

  bool _syncGstRateToRows() {
    final nextRate = valuation.configuredGstPercent;
    if (gstRate == nextRate) return false;
    gstRate = nextRate;
    return true;
  }
}
