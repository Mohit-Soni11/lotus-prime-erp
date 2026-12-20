part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _ProfileSettings on _CustomerMetalPurchaseInvoicePreviewScreenState {
  Future<void> _loadPurchaseBillingSettings() async {
    if (!mounted) return;
    _updateView(() => _isLoadingDisplaySettings = true);

    try {
      final settings = <String, PurchaseBillingModel>{};
      for (final metal in BillingMetal.all) {
        settings[metal] = await _billingRepo.fetchForMetal(metal);
      }
      if (!mounted) return;
      _purchaseBillingSettings
        ..clear()
        ..addAll(settings);
      _activeDisplayMetal = _activeMetalKey();
      if (!_hasWorkspaceTemplateSelection) {
        _selectedTemplateId = _configuredTemplateForActiveMetal();
      }
    } catch (_) {
      if (!_hasWorkspaceTemplateSelection) {
        _selectedTemplateId = PrintTemplateRegistry.defaultTemplateId;
      }
    } finally {
      if (mounted) {
        _updateView(() => _isLoadingDisplaySettings = false);
      }
    }
  }

  Future<void> _buildPdf({bool showLoading = true}) async {
    if (!mounted) return;
    final buildSerial = ++_pdfBuildSerial;
    _updateView(() {
      if (showLoading) {
        _isBuilding = true;
      }
      _errorMessage = null;
    });

    try {
      final bytes = await CustomerMetalPurchaseInvoiceService.buildInvoiceBytes(
        widget.controller,
        templateId: _selectedTemplateId,
        format: _selectedFormat,
        displaySettings: _purchaseBillingSettings,
        shopProfileOverride: _shopPrintProfile,
        copies: _printCopies,
        includeDuplicateStamp: _includeDuplicateStamp,
        metalScope:
            _selectedFormat == PrintFormat.a4 ? _activeMetalKey() : null,
      );
      if (!mounted || buildSerial != _pdfBuildSerial) return;
      _updateView(() {
        _pdfBytes = bytes;
        _isBuilding = false;
        _pdfRevision++;
      });
    } catch (error) {
      if (!mounted || buildSerial != _pdfBuildSerial) return;
      _updateView(() {
        _pdfBytes = null;
        _isBuilding = false;
        _errorMessage = error.toString();
      });
    }
  }

  void _schedulePdfRebuild({
    Duration delay = const Duration(milliseconds: 180),
  }) {
    _pdfRebuildDebounce?.cancel();
    _pdfRebuildDebounce = Timer(delay, () {
      if (mounted) {
        _buildPdf(showLoading: false);
      }
    });
  }

  Future<void> _selectTemplate(String templateId) async {
    final resolvedTemplateId = PrintTemplateRegistry.byId(templateId).id;
    _hasWorkspaceTemplateSelection = true;
    if (_selectedTemplateId == resolvedTemplateId) return;
    _updateView(() => _selectedTemplateId = resolvedTemplateId);
    await _buildPdf();
  }

  Future<void> _loadShopPrintInformationSetup({
    bool rebuildPdf = true,
  }) async {
    if (!mounted) return;
    _updateView(() => _isLoadingShopPrintProfile = true);

    try {
      final state = await _shopPrintRepo.load();
      final profile = await _shopPrintRepo.buildDocumentProfile(state);
      if (!mounted) return;
      _updateView(() {
        _shopPrintState = state;
        _shopPrintProfile = profile;
        _isLoadingShopPrintProfile = false;
      });
      if (rebuildPdf) await _buildPdf();
    } catch (_) {
      if (!mounted) return;
      _updateView(() {
        _shopPrintState = null;
        _shopPrintProfile = ShopPrintDocumentProfile.empty;
        _isLoadingShopPrintProfile = false;
      });
      if (rebuildPdf) await _buildPdf();
    }
  }

  Future<void> _setShopPrintFieldEnabled(
    ShopPrintField field,
    bool enabled,
  ) async {
    final state = _shopPrintState;
    if (state == null) return;
    if (!field.isConfigured) {
      _showMissingShopPrintFieldGuidance(field);
      return;
    }

    final enabledIds = {...state.enabledFieldIds};
    if (enabled) {
      enabledIds.add(field.id);
    } else {
      enabledIds.remove(field.id);
    }

    final updatedState = state.copyWith(enabledFieldIds: enabledIds);
    if (!mounted) return;
    _updateView(() => _shopPrintState = updatedState);
    _scheduleShopPrintProfileSync();
  }

  void _scheduleShopPrintProfileSync({
    Duration delay = const Duration(milliseconds: 180),
  }) {
    _shopPrintSyncDebounce?.cancel();
    final syncSerial = ++_shopPrintSyncSerial;
    _shopPrintSyncDebounce = Timer(delay, () async {
      final state = _shopPrintState;
      if (state == null) return;
      final profile = await _shopPrintRepo.buildDocumentProfile(state);
      if (!mounted || syncSerial != _shopPrintSyncSerial) return;
      await _shopPrintRepo.save(state);
      if (!mounted || syncSerial != _shopPrintSyncSerial) return;
      _updateView(() => _shopPrintProfile = profile);
      _schedulePdfRebuild(delay: Duration.zero);
    });
  }

  Future<void> _saveShopPrintInformationSetup() async {
    final state = _shopPrintState;
    if (state == null) return;
    await _shopPrintRepo.save(state);
    if (!mounted) return;
    AppFeedback.success(
      context,
      message: 'Business print profile saved.',
    );
  }

  void _showMissingShopPrintFieldGuidance(ShopPrintField field) {
    AppFeedback.warning(
      context,
      message:
          'Add ${field.label} in ${field.sourceSection} before enabling it.',
    );
  }

  Future<void> _selectDisplayMetal(String metal) async {
    if (_activeDisplayMetal == metal) return;
    _updateView(() => _activeDisplayMetal = metal);
    await _buildPdf();
  }

  Future<PurchaseBillingModel> _togglePurchaseDisplayField(
    String metal,
    PurchaseBillingFieldKey key,
    bool value,
  ) async {
    final current = _purchaseBillingSettings[metal] ??
        PurchaseBillingModel.defaultFor(metal);
    final updated = PurchaseBillingMetalProfiles.setValue(current, key, value);
    _updateView(() => _purchaseBillingSettings[updated.metal] = updated);
    _schedulePurchaseBillingSave(updated.metal);
    if (updated.metal == _activeMetalKey()) {
      _schedulePdfRebuild();
    }
    return updated;
  }

  Future<PurchaseBillingModel> _togglePurchasePolicyPrintOption(
    String metal,
    _PurchasePolicyPrintKey key,
    bool value,
  ) async {
    final current = _purchaseBillingSettings[metal] ??
        PurchaseBillingModel.defaultFor(metal);
    final updated = _setPurchasePolicyPrintValue(current, key, value);
    _updateView(() => _purchaseBillingSettings[updated.metal] = updated);
    _schedulePurchaseBillingSave(updated.metal);
    if (updated.metal == _activeMetalKey()) {
      _schedulePdfRebuild();
    }
    return updated;
  }

  void _schedulePurchaseBillingSave(String metal) {
    _purchaseBillingSaveDebounces.remove(metal)?.cancel();
    _purchaseBillingSaveDebounces[metal] = Timer(
      const Duration(milliseconds: 220),
      () async {
        final latest = _purchaseBillingSettings[metal];
        if (latest == null) return;
        await _billingRepo.saveForMetal(
          latest,
          preserveSelectedTemplate: true,
        );
        _purchaseBillingSaveDebounces.remove(metal);
      },
    );
  }

  Future<void> _restoreActivePurchaseBillingSetup() async {
    await _restorePurchaseBillingSetup(_activeMetalKey());
  }

  Future<PurchaseBillingModel> _restorePurchaseBillingSetup(
      String metal) async {
    final restored = await _billingRepo.fetchForMetal(metal);
    if (!mounted) return restored;
    _updateView(() {
      _purchaseBillingSettings[metal] = restored;
      if (metal == _activeMetalKey() && !_hasWorkspaceTemplateSelection) {
        _selectedTemplateId = _configuredTemplateForActiveMetal();
      }
    });
    if (metal == _activeMetalKey()) {
      await _buildPdf();
    }
    return restored;
  }

  Future<void> _savePurchaseBillingSetup(String metal) async {
    _purchaseBillingSaveDebounces.remove(metal)?.cancel();
    final latest = _purchaseBillingSettings[metal] ??
        PurchaseBillingModel.defaultFor(metal);
    final saved = await _billingRepo.saveForMetal(
      latest,
      preserveSelectedTemplate: true,
    );
    if (!mounted) return;
    if (!saved) {
      AppFeedback.error(
        context,
        message: 'Could not save the invoice display profile.',
      );
      return;
    }
    AppFeedback.success(
      context,
      message: '${_metalLabel(metal)} invoice display profile saved.',
    );
  }

  Future<void> _selectFormat(PrintFormat format) async {
    if (_selectedFormat == format) return;
    _updateView(() => _selectedFormat = format);
    await _buildPdf();
  }
}
