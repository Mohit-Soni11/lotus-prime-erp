part of 'gold_stock_controller.dart';

extension _GoldStockRates on GoldStockController {
  Future<void> _loadGoldRateSnapshot() async {
    _isLoadingGoldRate = true;
    _publishChange();

    try {
      final masterProfile =
          await MetalRateRepository().loadProfile(MetalRateMetal.gold);
      final masterRate = _gold24kMarketRatePer10g(masterProfile);

      if (masterRate > 0) {
        _goldRatePer10g = masterRate;
        _goldRateDate = masterProfile.updatedAt;
      } else {
        _goldRatePer10g = 0.0;
        _goldRateDate = null;
      }

      valuation.setRatePerBase(_goldRatePer10g);

      for (final row in _goldRows) {
        row.applyPurchaseRate(_activeInvoiceRatePerGram, onlyIfEmpty: false);
      }
    } catch (_) {
      _goldRatePer10g = 0.0;
      _goldRateDate = null;
    }

    _isLoadingGoldRate = false;
    _publishChange();
  }

  String _normaliseGoldRateKey(String value) {
    final normalized = value.trim().toUpperCase().replaceAll('KT', 'K');
    if (normalized.isEmpty) {
      return '22K';
    }
    final karatMatch = RegExp(r'\b(\d{1,2})\s*K\b').firstMatch(normalized);
    if (karatMatch != null) {
      return '${karatMatch.group(1)!}K';
    }
    final hallmarkMatch =
        RegExp(r'\b(999|916|833|750|585|375)\b').firstMatch(normalized);
    if (hallmarkMatch != null) {
      return switch (hallmarkMatch.group(1)!) {
        '999' => '24K',
        '916' => '22K',
        '833' => '20K',
        '750' => '18K',
        '585' => '14K',
        '375' => '9K',
        _ => normalized,
      };
    }
    final percentMatch =
        RegExp(r'(\d{1,3}(?:\.\d+)?)\s*%').firstMatch(normalized);
    if (percentMatch != null) {
      final percent = double.tryParse(percentMatch.group(1) ?? '');
      if (percent != null) {
        if (percent >= 99.5) return '24K';
        if ((percent - 91.6).abs() <= 0.4) return '22K';
        if ((percent - 83.3).abs() <= 0.4) return '20K';
        if ((percent - 75.0).abs() <= 0.4) return '18K';
        if ((percent - 58.5).abs() <= 0.4) return '14K';
        if ((percent - 37.5).abs() <= 0.4) return '9K';
        return percent.toStringAsFixed(2);
      }
    }
    return normalized.replaceAll(' ', '');
  }

  double _gold24kMarketRatePer10g(MetalRateProfile profile) {
    if (profile.physicalMarketRatePer10g > 0) {
      return profile.physicalMarketRatePer10g;
    }

    for (final plan in profile.purityPlans) {
      if (_normaliseGoldRateKey(plan.label) == '24K' &&
          plan.manualDisplayRatePer10g > 0) {
        return plan.manualDisplayRatePer10g;
      }
    }

    if (profile.marketRatePer10g > 0) {
      return profile.marketRatePer10g;
    }
    if (profile.mcxRatePer10g > 0) {
      return profile.mcxRatePer10g;
    }
    return profile.marketBaseRatePer10g;
  }

  StockSubCategory _mapGoldSubCategory(String categoryLabel) {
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

  double _roundGoldWeight(double value) {
    if (value <= 0) {
      return 0.0;
    }
    return (value * 1000).roundToDouble() / 1000.0;
  }
}
