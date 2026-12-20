part of '../pos_invoice_controller.dart';

extension _ShopPrintSettings on PosInvoiceController {
  bool _getShopPrintFieldValue(String fieldId) {
    final state = _shopPrintState;
    if (state == null) return false;
    for (final field in state.fields) {
      if (field.id == fieldId) return state.isEnabled(field);
    }
    return false;
  }

  Future<void> _setShopPrintFieldEnabled(
    ShopPrintField field,
    bool enabled,
  ) async {
    final state = _shopPrintState;
    if (state == null || !field.isConfigured) return;

    final enabledIds = {...state.enabledFieldIds};
    if (enabled) {
      enabledIds.add(field.id);
    } else {
      enabledIds.remove(field.id);
    }

    _shopPrintState = state.copyWith(enabledFieldIds: enabledIds);
    notifyListeners();
    _scheduleShopPrintProfileRefresh();
  }

  Future<void> _restoreShopPrintInformationSetup() async {
    _shopPrintState = await _shopPrintRepo.load();
    await _refreshShopPrintProfile();
    notifyListeners();
  }

  Future<void> _saveShopPrintInformationSetup() async {
    final state = _shopPrintState;
    if (state == null) return;
    await _shopPrintRepo.save(state);
  }

  Future<void> _ensureShopPrintStateLoaded() async {
    _shopPrintState ??= await _shopPrintRepo.load();
  }

  Future<void> _refreshShopPrintProfile() async {
    await _ensureShopPrintStateLoaded();
    final state = _shopPrintState;
    if (state == null) return;

    final printProfile = await _shopPrintRepo.buildDocumentProfile(state);
    _applyShopPrintProfile(printProfile);

    if (invoice != null) {
      invoice = _buildInvoiceSnapshot();
      await _refreshActivePreviewPdf();
    }
  }

  void _scheduleShopPrintProfileRefresh({
    Duration delay = const Duration(milliseconds: 180),
  }) {
    _shopPrintProfileDebounce?.cancel();
    final profileSerial = ++_shopPrintProfileSerial;
    _shopPrintProfileDebounce = Timer(delay, () async {
      await _ensureShopPrintStateLoaded();
      final state = _shopPrintState;
      if (state == null) return;

      final printProfile = await _shopPrintRepo.buildDocumentProfile(state);
      if (_isDisposed || profileSerial != _shopPrintProfileSerial) return;

      _applyShopPrintProfile(printProfile);
      if (invoice != null) {
        invoice = _buildInvoiceSnapshot();
        _scheduleActivePreviewPdfRefresh(delay: Duration.zero);
      }
      notifyListeners();
    });
  }

  Future<void> _loadMetalBillingSettings(PosInvoiceModel inv) async {
    final settings = <MetalType, BillSettings>{};
    final metals = _collectMetals(inv);

    for (final metal in metals) {
      try {
        final setup = await _salesBillingRepo.fetchForMetal(metal.name);
        settings[metal] = _settingsFromBillingSetup(setup);
      } catch (_) {
        settings[metal] = _defaultSettingsForMetal(metal);
      }
    }

    metalPrintSettings
      ..clear()
      ..addAll(settings);
    if (metals.isEmpty) {
      activePrintMetal = null;
    } else if (activePrintMetal == null || !metals.contains(activePrintMetal)) {
      activePrintMetal = metals.first;
    }
    if (metals.isNotEmpty && !_hasWorkspaceTemplateSelection) {
      _applyTemplateForActiveMetal();
    }
  }

  void _applyTemplateForActiveMetal({MetalType? preferredMetal}) {
    if (_hasWorkspaceTemplateSelection) return;
    final metal = preferredMetal ?? effectiveActiveMetal;
    if (metal == null) return;
    if (preferredMetal != null && effectiveActiveMetal != preferredMetal) {
      return;
    }

    final configuredTemplate =
        metalPrintSettings[metal]?.selectedTemplate.trim() ?? '';
    if (configuredTemplate.isEmpty) return;
    selectedTemplateId = PrintTemplateRegistry.byId(configuredTemplate).id;
  }

  List<MetalType> _collectMetals(PosInvoiceModel inv) {
    return _scopeService.collectMetals(inv);
  }

  BillSettings _settingsFromBillingSetup(SalesBillingModel model) {
    return BillSettings.fromSalesBilling(model);
  }

  BillSettings _defaultSettingsForMetal(MetalType metal) {
    return BillSettings.fromSalesBilling(
      SalesBillingModel.defaultFor(metal.name),
    );
  }

  MetalType? _metalTypeFor(String metal) {
    for (final type in MetalType.values) {
      if (type.name == metal) return type;
    }
    return null;
  }

  Future<void> _updatePrintOptions({
    required int copies,
    required bool duplicate,
    bool? useDriverSettings,
    LotusPrintColorMode? colorMode,
  }) async {
    final normalizedCopies = copies.clamp(1, 5).toInt();
    printCopies = normalizedCopies;
    includeDuplicateStamp = normalizedCopies > 1 && duplicate;
    usePrinterDriverSettings = useDriverSettings ?? usePrinterDriverSettings;
    printColorMode = colorMode ?? printColorMode;
    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> _selectPrintTemplate(String templateId) async {
    final resolvedTemplate = PrintTemplateRegistry.byId(templateId);
    _hasWorkspaceTemplateSelection = true;
    if (selectedTemplateId == resolvedTemplate.id) return;

    selectedTemplateId = resolvedTemplate.id;
    notifyListeners();
    if (invoice != null) {
      await _refreshActivePreviewPdf();
      notifyListeners();
    }
  }

  Future<void> _toggleCustomization(
      String key, BillingMode mode, BillType type) async {
    BillSettings config = getActiveConfig(mode, type);

    switch (key) {
      case 'huid':
        config.showHuid = !config.showHuid;
        break;
      case 'pcs':
        config.showPcs = !config.showPcs;
        break;
      case 'gw':
        config.showGrossWt = !config.showGrossWt;
        break;
      case 'lw':
        config.showLessWt = !config.showLessWt;
        break;
      case 'making':
        config.showMaking = !config.showMaking;
        break;
      case 'makingType':
        config.showMakingType = !config.showMakingType;
        break;
      case 'exchange':
        config.showExchangeBreakdown = !config.showExchangeBreakdown;
        break;
      case 'printTerms':
        config.printTermsAndConditions = !config.printTermsAndConditions;
        break;
      case 'printReturnPolicy':
        config.printReturnPolicy = !config.printReturnPolicy;
        break;
      case 'printBuybackPolicy':
        config.printBuybackPolicy = !config.printBuybackPolicy;
        break;
      case 'printFooter':
        config.printFooterMessage = !config.printFooterMessage;
        break;
    }

    notifyListeners();
    if (invoice != null &&
        invoice!.billingMode == mode &&
        invoice!.billType == type) {
      _scheduleActivePreviewPdfRefresh();
    }
  }
}
