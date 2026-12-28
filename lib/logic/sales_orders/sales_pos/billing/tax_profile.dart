part of '../pos_billing_controller.dart';

extension _TaxProfile on PosBillingController {
  String get _effectivePlaceOfSupplyStateCode {
    final resolved = GstJurisdictionResolver.firstStateCode([
      if (isGstInvoice && gstCtrl.text.trim().isEmpty && !isEditingExistingBill)
        GstJurisdictionResolver.stateCodeFromAddress(customerAddressForInvoice),
      _placeOfSupplyStateCode,
      selectedCustomer?.gstNumber,
      selectedCustomer?.state,
      GstJurisdictionResolver.stateCodeFromAddress(cityCtrl.text),
      _shopStateCode,
    ]);
    return resolved;
  }

  String get _placeOfSupplyName => GstJurisdictionResolver.firstText([
        GstJurisdictionResolver.canonicalStateName(placeOfSupplyStateCode),
        selectedCustomer?.state,
        _shopStateName,
      ]);

  GstJurisdiction get _gstJurisdictionPreview =>
      GstJurisdictionResolver.resolve(
        shopGstin: '',
        shopStateCode: _shopStateCode,
        shopStateName: _shopStateName,
        customerGstin: gstCtrl.text,
        customerStateCode: placeOfSupplyStateCode,
        customerStateName: placeOfSupplyName,
        placeOfSupply: placeOfSupplyName,
      );

  bool get _isInterStateSupplyPreview {
    final jurisdiction = _gstJurisdictionPreview;
    return jurisdiction.isResolved && jurisdiction.isInterState;
  }

  String get _gstJurisdictionLabel {
    final jurisdiction = _gstJurisdictionPreview;
    if (!jurisdiction.isResolved) return 'Shop GST state pending';
    return jurisdiction.isInterState
        ? 'Inter-state supply: IGST'
        : 'Intra-state supply: CGST + SGST';
  }

  Future<void> _initShopName() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final shopData = await _shopRepo.fetchExistingSetup(tenantId);
      if (_isDisposed) return;
      var shouldNotify = false;
      if (shopData != null) {
        final basicInfo = shopData['basic_info'] as Map<String, dynamic>?;
        if (basicInfo != null) {
          final brand = basicInfo['brand_display_name']?.toString() ?? '';
          final display = basicInfo['display_name']?.toString() ?? '';
          final name = brand.isNotEmpty ? brand : display;
          if (name.isNotEmpty) {
            shopName = name.trim();
            shouldNotify = true;
          }
        }
        final addressData = shopData['address'] as Map<String, dynamic>?;
        final taxData = shopData['tax_compliance'] as Map<String, dynamic>?;
        final rawState = addressData?['state']?.toString() ?? '';
        final rawGstin = taxData?['gstin']?.toString() ?? '';
        final stateCode = GstJurisdictionResolver.firstStateCode([
          taxData?['state_code']?.toString(),
          rawGstin,
          rawState,
        ]);
        final stateName = GstJurisdictionResolver.firstText([
          GstJurisdictionResolver.canonicalStateName(stateCode),
          rawState,
        ]);
        if (_shopStateCode != stateCode || _shopStateName != stateName) {
          _shopStateCode = stateCode;
          _shopStateName = stateName;
          shouldNotify = true;
        }
        _ensureDefaultPlaceOfSupply(notify: false);
      }
      if (shouldNotify) {
        notifyListeners();
      }
    } catch (_) {
      // Keep the default name when shop setup cannot be loaded.
    }
  }

  Future<void> _loadTaxGstConfig() async {
    try {
      final config = await _db.taxGstDao.fetchConfig();
      if (_isDisposed) return;
      final slabs = gstSlabListFromJson(config?.gstSlabsJson);
      _hsnClassifications = hsnListFromJson(config?.hsnCodesJson).map((code) {
        for (final slab in slabs) {
          if (slab.category.toLowerCase() == code.category.toLowerCase()) {
            return code.copyWith(gstRate: slab.rate);
          }
        }
        return code;
      }).toList(growable: false);
      if (_shopStateCode.isEmpty &&
          config?.stateCode?.trim().isNotEmpty == true) {
        _shopStateCode = config!.stateCode!.trim();
        _shopStateName =
            GstJurisdictionResolver.canonicalStateName(_shopStateCode);
        _ensureDefaultPlaceOfSupply(notify: false);
      }
      _metalGstRates[MetalType.gold] = _rateForCategory(
          slabs, const ['gold'], PosBillingController._defaultJewelleryGstRate);
      _metalGstRates[MetalType.silver] = _rateForCategory(slabs,
          const ['silver'], PosBillingController._defaultJewelleryGstRate);
      _metalGstRates[MetalType.platinum] = _rateForCategory(slabs,
          const ['platinum'], PosBillingController._defaultJewelleryGstRate);
      _metalGstRates[MetalType.diamond] = _rateForCategory(
        slabs,
        const ['diamond', 'gemstone'],
        PosBillingController._defaultJewelleryGstRate,
      );
      _makingGstRate = _rateForCategory(
          slabs, const ['making'], PosBillingController._defaultMakingGstRate);
      _roundOffGstAmount = config?.roundOffGstAmount ?? true;
      notifyListeners();
    } catch (_) {
      // Keep default GST rates when the settings table is unavailable.
    }
  }

  double _rateForCategory(
    List<GstSlabModel> slabs,
    List<String> keywords,
    double fallback,
  ) {
    for (final slab in slabs) {
      final category = slab.category.toLowerCase();
      if (keywords.any((keyword) => category.contains(keyword))) {
        return _parseGstRate(slab.rate, fallback);
      }
    }
    return fallback;
  }

  double _parseGstRate(String label, double fallback) {
    final normalized = label.replaceAll('%', '').trim();
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed < 0) {
      return fallback;
    }
    return parsed / 100;
  }

  List<PosGstClassificationLine> get _gstClassificationLines {
    return const PosGstClassificationResolver().resolve(
      saleItems: saleItems,
      hsnCodes: _hsnClassifications,
    );
  }

  String? _invoiceHsnCodeForMetal(MetalType metal) {
    return const PosGstClassificationResolver().invoiceHsnForMetal(
      metal: metal,
      hsnCodes: _hsnClassifications,
    );
  }

  String get _jewelleryGstRateLabel {
    final activeRates = <double>{};
    if (totalGoldWt > 0 || goldNetFine != 0) {
      activeRates.add(_metalGstRates[MetalType.gold] ??
          PosBillingController._defaultJewelleryGstRate);
    }
    if (totalSilverWt > 0 || silverNetFine != 0) {
      activeRates.add(_metalGstRates[MetalType.silver] ??
          PosBillingController._defaultJewelleryGstRate);
    }
    if (totalPlatinumWt > 0 || platNetFine != 0) {
      activeRates.add(_metalGstRates[MetalType.platinum] ??
          PosBillingController._defaultJewelleryGstRate);
    }
    if (totalDiamondWt > 0 || diaNetFine != 0) {
      activeRates.add(_metalGstRates[MetalType.diamond] ??
          PosBillingController._defaultJewelleryGstRate);
    }
    if (activeRates.length == 1) {
      return _formatRateLabel(activeRates.first);
    }
    if (activeRates.length > 1) return 'Mixed rates';
    return _formatRateLabel(PosBillingController._defaultJewelleryGstRate);
  }

  String get _halfJewelleryGstRateLabel {
    final rate = _parsePercentLabel(jewelleryGstRateLabel);
    if (rate == null) {
      return 'Mixed rates';
    }
    return _formatRateLabel(rate / 2);
  }

  String _formatRateLabel(double decimalRate) {
    final percent = decimalRate * 100;
    final fixed = percent.toStringAsFixed(percent % 1 == 0 ? 0 : 2);
    return '$fixed%';
  }

  double? _parsePercentLabel(String label) {
    final parsed = double.tryParse(label.replaceAll('%', '').trim());
    if (parsed == null) {
      return null;
    }
    return parsed / 100;
  }
}
