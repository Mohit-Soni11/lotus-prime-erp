part of 'girvi_invoice_hub_controller.dart';

extension _GirviInvoiceHubDisplaySettings on GirviInvoiceHubController {
  bool _runGetMetalCustomizationValue(String metal, String key) {
    final settings = getMetalSettings(metal);
    switch (key) {
      case 'serial':
        return settings.showSerialNumber;
      case 'metal':
        return settings.showMetal;
      case 'item':
        return settings.showItemName;
      case 'pieces':
        return settings.showPieces;
      case 'huid':
        return settings.showHuid;
      case 'purity':
        return settings.showPurity;
      case 'gross':
        return settings.showGrossWeight;
      case 'less':
        return settings.showLessWeight;
      case 'net':
        return settings.showNetWeight;
      case 'photos':
        return settings.showItemPhotos;
      default:
        return false;
    }
  }

  bool _runGetCombinedCustomizationValue(String key) {
    final metals = presentMetals;
    if (metals.isEmpty) return false;
    return metals.every((metal) => getMetalCustomizationValue(metal, key));
  }

  Future<void> _runSetMetalCustomization(
    String metal,
    String key,
    bool value,
  ) async {
    final current = getMetalSettings(metal);
    final updated = _updateMetalSetting(current, key, value);
    if (updated == null) return;
    invoiceSettings = invoiceSettings.withMetalSettings(metal, updated);
    await generatePreview();
  }

  Future<void> _runSetCombinedCustomization(String key, bool value) async {
    final metals = presentMetals;
    if (metals.isEmpty) return;
    var updatedModel = invoiceSettings;
    for (final metal in metals) {
      final updated = _updateMetalSetting(
        updatedModel.settingsForMetal(metal),
        key,
        value,
      );
      if (updated != null) {
        updatedModel = updatedModel.withMetalSettings(metal, updated);
      }
    }
    invoiceSettings = updatedModel;
    await generatePreview();
  }

  GirviInvoiceFieldSettings? _updateMetalSetting(
    GirviInvoiceFieldSettings current,
    String key,
    bool value,
  ) {
    switch (key) {
      case 'serial':
        return current.copyWith(showSerialNumber: value);
      case 'metal':
        return current.copyWith(showMetal: value);
      case 'item':
        return current.copyWith(showItemName: value);
      case 'pieces':
        return current.copyWith(showPieces: value);
      case 'huid':
        return current.copyWith(showHuid: value);
      case 'purity':
        return current.copyWith(showPurity: value);
      case 'gross':
        return current.copyWith(showGrossWeight: value);
      case 'less':
        return current.copyWith(showLessWeight: value);
      case 'net':
        return current.copyWith(showNetWeight: value);
      case 'photos':
        return current.copyWith(showItemPhotos: value);
      default:
        return null;
    }
  }

  bool _runGetDocumentCustomizationValue(String key) {
    switch (key) {
      case 'customerMobile':
        return invoiceSettings.showCustomerMobile;
      case 'customerCity':
        return invoiceSettings.showCustomerCity;
      case 'loanAmount':
        return invoiceSettings.showLoanAmount;
      case 'interestRate':
        return invoiceSettings.showInterestRate;
      case 'duration':
        return invoiceSettings.showDuration;
      case 'startDate':
        return invoiceSettings.showStartDate;
      case 'maturityDate':
        return invoiceSettings.showMaturityDate;
      case 'disbursement':
        return invoiceSettings.showDisbursementDetails;
      case 'kycDetails':
        return invoiceSettings.showKycDetails;
      case 'kycPhoto':
        return invoiceSettings.showKycPhoto;
      case 'notes':
        return invoiceSettings.showNotes;
      case 'terms':
        return invoiceSettings.printTermsAndConditions;
      case 'declaration':
        return invoiceSettings.printCustomerDeclaration;
      case 'footer':
        return invoiceSettings.printFooterMessage;
      default:
        return false;
    }
  }

  Future<void> _runSetDocumentCustomization(String key, bool value) async {
    switch (key) {
      case 'customerMobile':
        invoiceSettings = invoiceSettings.copyWith(showCustomerMobile: value);
        break;
      case 'customerCity':
        invoiceSettings = invoiceSettings.copyWith(showCustomerCity: value);
        break;
      case 'loanAmount':
        invoiceSettings = invoiceSettings.copyWith(showLoanAmount: value);
        break;
      case 'interestRate':
        invoiceSettings = invoiceSettings.copyWith(showInterestRate: value);
        break;
      case 'duration':
        invoiceSettings = invoiceSettings.copyWith(showDuration: value);
        break;
      case 'startDate':
        invoiceSettings = invoiceSettings.copyWith(showStartDate: value);
        break;
      case 'maturityDate':
        invoiceSettings = invoiceSettings.copyWith(showMaturityDate: value);
        break;
      case 'disbursement':
        invoiceSettings =
            invoiceSettings.copyWith(showDisbursementDetails: value);
        break;
      case 'kycDetails':
        invoiceSettings = invoiceSettings.copyWith(showKycDetails: value);
        break;
      case 'kycPhoto':
        invoiceSettings = invoiceSettings.copyWith(showKycPhoto: value);
        break;
      case 'notes':
        invoiceSettings = invoiceSettings.copyWith(showNotes: value);
        break;
      case 'terms':
        invoiceSettings =
            invoiceSettings.copyWith(printTermsAndConditions: value);
        break;
      case 'declaration':
        invoiceSettings =
            invoiceSettings.copyWith(printCustomerDeclaration: value);
        break;
      case 'footer':
        invoiceSettings = invoiceSettings.copyWith(printFooterMessage: value);
        break;
      default:
        return;
    }
    await generatePreview();
  }

  Future<void> _runRestoreMetalSavedSetup(String metal) async {
    try {
      final saved = await _settingsLoader();
      invoiceSettings = invoiceSettings.withMetalSettings(
        metal,
        saved.settingsForMetal(metal),
      );
      await generatePreview();
    } catch (error) {
      errorMessage = 'Saved Girvi billing setup could not be loaded.';
      AppLogger.debug(
        'GirviInvoiceHubController.restoreMetalSavedSetup error: $error',
      );
      _publishChange();
    }
  }

  Future<void> _runRestoreCombinedSavedSetup() async {
    try {
      final saved = await _settingsLoader();
      var updated = invoiceSettings;
      for (final metal in presentMetals) {
        updated = updated.withMetalSettings(
          metal,
          saved.settingsForMetal(metal),
        );
      }
      invoiceSettings = updated;
      await generatePreview();
    } catch (error) {
      errorMessage = 'Saved Girvi billing setup could not be loaded.';
      AppLogger.debug(
        'GirviInvoiceHubController.restoreCombinedSavedSetup error: $error',
      );
      _publishChange();
    }
  }

  Future<void> _runRestoreDocumentSavedSetup() async {
    try {
      final saved = await _settingsLoader();
      invoiceSettings = invoiceSettings.copyWith(
        showCustomerMobile: saved.showCustomerMobile,
        showCustomerCity: saved.showCustomerCity,
        showLoanAmount: saved.showLoanAmount,
        showInterestRate: saved.showInterestRate,
        showDuration: saved.showDuration,
        showStartDate: saved.showStartDate,
        showMaturityDate: saved.showMaturityDate,
        showDisbursementDetails: saved.showDisbursementDetails,
        showKycDetails: saved.showKycDetails,
        showKycPhoto: saved.showKycPhoto,
        showNotes: saved.showNotes,
        printTermsAndConditions: saved.printTermsAndConditions,
        printCustomerDeclaration: saved.printCustomerDeclaration,
        printFooterMessage: saved.printFooterMessage,
        termsAndConditions: saved.termsAndConditions,
        termsAndConditionsHindi: saved.termsAndConditionsHindi,
        customerDeclaration: saved.customerDeclaration,
        customerDeclarationHindi: saved.customerDeclarationHindi,
        footerMessage: saved.footerMessage,
      );
      await generatePreview();
    } catch (error) {
      errorMessage = 'Saved Girvi receipt setup could not be loaded.';
      AppLogger.debug(
        'GirviInvoiceHubController.restoreDocumentSavedSetup error: $error',
      );
      _publishChange();
    }
  }

  Future<bool> _runSaveInvoiceDisplaySetup() async {
    try {
      final modelToSave = invoiceSettings;
      final saved = await _settingsSaver(modelToSave);
      if (!saved) {
        errorMessage = 'Girvi invoice display setup could not be saved.';
        _publishChange();
        return false;
      }
      invoiceSettings = modelToSave;
      _settingsLoaded = true;
      errorMessage = null;
      _publishChange();
      return true;
    } catch (error) {
      errorMessage = 'Girvi invoice display setup could not be saved.';
      AppLogger.debug(
        'GirviInvoiceHubController.saveInvoiceDisplaySetup error: $error',
      );
      _publishChange();
      return false;
    }
  }

  Future<void> _runSwitchFormat(GirviInvoiceFormat format) async {
    if (isFinalized) return;
    if (selectedFormat == format) return;
    selectedFormat = format;
    await generatePreview();
  }

  Future<void> _runSwitchTemplate(String templateId) async {
    if (isFinalized) return;
    final resolvedTemplateId = _resolveTemplateId(templateId);
    if (selectedTemplateId == resolvedTemplateId) return;
    selectedTemplateId = resolvedTemplateId;
    await generatePreview();
  }
}
