part of '../pos_invoice_controller.dart';

extension _MetalCustomization on PosInvoiceController {
  BillSettings _getActiveConfig(BillingMode mode, BillType type) {
    if (mode == BillingMode.retail) {
      return type == BillType.normal
          ? printConfig.retailNormal
          : printConfig.retailGst;
    } else {
      return type == BillType.normal
          ? printConfig.wholesaleNormal
          : printConfig.wholesaleGst;
    }
  }

  List<MetalType> get _presentMetals {
    final saleItems = invoice?.saleItems ?? billing.saleItems;
    final tradeInItems = invoice?.tradeInItems ?? billing.tradeInItems;
    final present = <MetalType>{
      ...saleItems.map((item) => item.metal),
      ...tradeInItems.map((item) => item.metal),
    };

    const ordered = [
      MetalType.gold,
      MetalType.silver,
      MetalType.platinum,
      MetalType.diamond,
    ];
    return ordered.where(present.contains).toList();
  }

  MetalType? get _effectiveActiveMetal {
    final metals = presentMetals;
    if (metals.isEmpty) return null;
    if (activePrintMetal != null && metals.contains(activePrintMetal)) {
      return activePrintMetal;
    }
    return metals.first;
  }

  Future<void> _setActivePrintMetal(MetalType metal) async {
    if (activePrintMetal == metal) return;
    activePrintMetal = metal;
    notifyListeners();
    await _refreshActivePreviewPdf(reusePreviewCache: true);
    notifyListeners();
  }

  BillSettings _getMetalConfig(MetalType metal) {
    return metalPrintSettings.putIfAbsent(
      metal,
      () => _defaultSettingsForMetal(metal),
    );
  }

  bool _getMetalCustomizationValue(MetalType metal, String key) {
    final config = getMetalConfig(metal);
    switch (key) {
      case 'huid':
        return config.showHuid;
      case 'pcs':
        return config.showPcs;
      case 'gw':
        return config.showGrossWt;
      case 'lw':
        return config.showLessWt;
      case 'net':
        return config.showNetWt;
      case 'purity':
        return config.showPurity;
      case 'rate':
        return config.showRate;
      case 'making':
        return config.showMaking;
      case 'makingType':
        return config.showMakingType;
      case 'stoneDetails':
        return config.showStoneDetails;
      case 'stoneValue':
        return config.showStoneValue;
      case 'amount':
        return config.showAmount;
      case 'exchange':
        return config.showExchangeBreakdown;
      case 'wastage':
        return config.showWastage;
      case 'diamondClarity':
        return config.showDiamondClarity;
      case 'certificationNo':
        return config.showCertificationNo;
      case 'diamondCarats':
        return config.showDiamondCarats;
      case 'diamondPieces':
        return config.showDiamondPieces;
      case 'metalWeight':
        return config.showMetalWeight;
      case 'fineWeight':
        return config.showFineWeight;
      case 'gstBreakup':
        return config.showGstBreakup;
      case 'hsnCode':
        return config.showHsnCode;
      case 'printTerms':
        return config.printTermsAndConditions;
      case 'printReturnPolicy':
        return config.printReturnPolicy;
      case 'printBuybackPolicy':
        return config.printBuybackPolicy;
      case 'printFooter':
        return config.printFooterMessage;
      default:
        return false;
    }
  }

  Future<void> _setMetalCustomization(
    MetalType metal,
    String key,
    bool value,
  ) async {
    final config = getMetalConfig(metal);
    metalPrintSettings[metal] = config;

    switch (key) {
      case 'huid':
        config.showHuid = value;
        break;
      case 'pcs':
        config.showPcs = value;
        break;
      case 'gw':
        config.showGrossWt = value;
        break;
      case 'lw':
        config.showLessWt = value;
        break;
      case 'net':
        config.showNetWt = value;
        break;
      case 'purity':
        config.showPurity = value;
        break;
      case 'rate':
        config.showRate = value;
        break;
      case 'making':
        config.showMaking = value;
        break;
      case 'makingType':
        config.showMakingType = value;
        break;
      case 'stoneDetails':
        config.showStoneDetails = value;
        break;
      case 'stoneValue':
        config.showStoneValue = value;
        break;
      case 'amount':
        config.showAmount = value;
        break;
      case 'exchange':
        config.showExchangeBreakdown = value;
        break;
      case 'wastage':
        config.showWastage = value;
        break;
      case 'diamondClarity':
        config.showDiamondClarity = value;
        break;
      case 'certificationNo':
        config.showCertificationNo = value;
        break;
      case 'diamondCarats':
        config.showDiamondCarats = value;
        break;
      case 'diamondPieces':
        config.showDiamondPieces = value;
        break;
      case 'metalWeight':
        config.showMetalWeight = value;
        break;
      case 'fineWeight':
        config.showFineWeight = value;
        break;
      case 'gstBreakup':
        config.showGstBreakup = value;
        break;
      case 'hsnCode':
        config.showHsnCode = value;
        break;
      case 'printTerms':
        config.printTermsAndConditions = value;
        break;
      case 'printReturnPolicy':
        config.printReturnPolicy = value;
        break;
      case 'printBuybackPolicy':
        config.printBuybackPolicy = value;
        break;
      case 'printFooter':
        config.printFooterMessage = value;
        break;
    }

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> _toggleMetalCustomization(MetalType metal, String key) async {
    final value = !getMetalCustomizationValue(metal, key);
    await setMetalCustomization(metal, key, value);
  }

  Future<void> _restoreMetalSavedSetup(MetalType metal) async {
    late BillSettings restored;
    try {
      final setup = await _salesBillingRepo.fetchForMetal(metal.name);
      restored = _settingsFromBillingSetup(setup);
    } catch (_) {
      restored = _defaultSettingsForMetal(metal);
    }

    metalPrintSettings[metal] = restored;
    _applyTemplateForActiveMetal(preferredMetal: metal);

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> _applySalesBillingSetupModel(SalesBillingModel model) async {
    final metal = _metalTypeFor(model.metal);
    if (metal == null) return;

    metalPrintSettings[metal] = _settingsFromBillingSetup(model);
    _applyTemplateForActiveMetal(preferredMetal: metal);

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> _setMetalCopySuiteEnabled(MetalType metal, bool enabled) async {
    final config = getMetalConfig(metal);
    config.printTermsAndConditions = enabled;
    config.printReturnPolicy = enabled;
    config.printBuybackPolicy = enabled;
    config.printFooterMessage = enabled;

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }
}
