part of '../pos_invoice_controller.dart';

extension _InvoiceSnapshot on PosInvoiceController {
  Future<void> _fetchRealShopData() async {
    try {
      final String activeTenantId =
          await ShopSessionManager.getPermanentTenantId();
      final shopData = await _shopSetupLoader(activeTenantId);

      if (shopData != null) {
        final basicInfo = shopData['basic_info'] as Map<String, dynamic>?;
        final addressData = shopData['address'] as Map<String, dynamic>?;
        final taxData = shopData['tax_compliance'] as Map<String, dynamic>?;

        if (basicInfo != null) {
          final brandName = basicInfo['brand_display_name']?.toString() ?? '';
          final displayName = basicInfo['display_name']?.toString() ?? '';
          _realShopName = brandName.isNotEmpty
              ? brandName
              : displayName.isNotEmpty
                  ? displayName
                  : "Shop Name Not Set";

          final shopPhone = basicInfo['shop_phone']?.toString() ?? '';
          final ownerPhone = basicInfo['owner_phone']?.toString() ?? '';
          _realShopPhone = shopPhone.isNotEmpty
              ? shopPhone
              : ownerPhone.isNotEmpty
                  ? ownerPhone
                  : "Phone not set";

          _realShopLogoPath = basicInfo['logo_path']?.toString().trim() ?? '';
          _realShopLogoShape =
              basicInfo['logo_shape']?.toString().trim().toLowerCase() ??
                  'square';
        }

        if (addressData != null) {
          final addrLine = addressData['addr1']?.toString() ?? '';
          final city = addressData['city']?.toString() ?? '';
          final state = addressData['state']?.toString() ?? '';
          final pincode = addressData['pincode']?.toString() ?? '';

          final parts = [addrLine, city, state, pincode]
              .where((p) => p.isNotEmpty)
              .toList();
          _realShopAddress =
              parts.isNotEmpty ? parts.join(', ') : "Address not set";
        }

        if (taxData != null) {
          final gstin = taxData['gstin']?.toString() ?? '';
          _realShopGstin = gstin.isNotEmpty ? gstin : "Not Registered";
          _realShopStateCode =
              taxData['state_code']?.toString() ?? _stateCodeFromGstin(gstin);
        }

        AppLogger.debug(
            " [INVOICE] Shop data loaded: $_realShopName | $_realShopPhone | $_realShopAddress");
      } else {
        AppLogger.debug(
            " [INVOICE] No shop profile found in DB. Using defaults.");
        _realShopName = "Shop Name Not Set";
        _realShopAddress = "Please complete Shop Setup";
        _realShopPhone = "Phone not set";
      }

      await _ensureShopPrintStateLoaded();
      final printProfile = await _shopPrintRepo.buildDocumentProfile(
        _shopPrintState!,
      );
      _applyShopPrintProfile(printProfile);
    } catch (e) {
      AppLogger.error(" [INVOICE] Error fetching shop data: $e");
      _realShopName =
          billing.shopName.isNotEmpty ? billing.shopName : "Shop Name Not Set";
      _realShopLogoPath = "";
      _realShopLogoShape = "square";
      _shopPrintProfile = ShopPrintDocumentProfile.empty;
    }
  }

  void _applyShopPrintProfile(ShopPrintDocumentProfile profile) {
    _shopPrintProfile = profile;
    _realShopName = profile.invoiceHeaderName;
    _realShopAddress = profile.primaryAddress;
    _realShopPhone = profile.primaryPhone;
    _realShopGstin =
        profile.gstin.isNotEmpty ? profile.gstin : "Not Registered";
    _realShopLogoPath = profile.logoPath ?? '';
    _realShopLogoShape = profile.logoShape;
  }

  PosInvoiceModel _buildInvoiceSnapshot() {
    final billType = billing.billType;
    final gstPricingMode = SalesInvoiceTaxPolicy.appliesGst(billType) &&
            billing.isEditingExistingBill &&
            billing.gstPricingMode == GstPricingMode.inclusive
        ? GstPricingMode.inclusive
        : SalesInvoiceTaxPolicy.gstPricingModeFor(billType);
    return PosInvoiceModel(
      invoiceNumber: billing.formattedInvoice,
      invoiceDate: billing.editingBillDate ?? DateTime.now(),
      billType: billType,
      gstPricingMode: gstPricingMode,
      documentType: SalesInvoiceTaxPolicy.documentTypeFor(billType),
      billingMode: billing.billingMode,
      shopName: _realShopName,
      shopAddress: _realShopAddress,
      shopPhone: _realShopPhone,
      shopGstin: _realShopGstin,
      shopStateCode: _realShopStateCode,
      shopLogoPath: _realShopLogoPath,
      shopLogoShape: _realShopLogoShape,
      shopPrintFields: _shopPrintProfile.fields,
      shopPrintProfileApplied: _shopPrintProfile.tenantId.isNotEmpty,
      shopSignaturePath: _shopPrintProfile.signaturePath ?? '',
      shopSignatureShape: _shopPrintProfile.signatureShape,
      customerName: billing.nameCtrl.text,
      customerMobile: billing.mobileCtrl.text,
      customerCity: _customerAddressForInvoice(),
      customerPan: billing.panCtrl.text,
      customerAadhaar: billing.selectedCustomer?.aadhaarNumber ?? '',
      customerGstin: billing.gstCtrl.text,
      customerStateCode: billing.placeOfSupplyStateCode,
      placeOfSupply: billing.placeOfSupplyName,
      tradeInMode: billing.tradeInMode,
      customerMetalSettlementType: billing.customerMetalSettlementType,
      saleItems: _buildPrintableSaleItemSnapshots(),
      tradeInItems: List.from(billing.tradeInItems),
      grossAmount: billing.grossAmount,
      discountAmount: billing.discountAmount,
      taxableAmount: billing.taxableAmount,
      cgst: billing.outputCgst,
      sgst: billing.outputSgst,
      totalGst: billing.totalGst,
      totalTradeInDeduction: billing.tradeInCashDeduction,
      grandTotal: billing.grandTotal,
      roundOffAmount: billing.roundOffAmount,
      totalMakingCharge: billing.totalMakingCharge,
      cashPaid: billing.cashPaidAmount,
      upiPaid: billing.upiPaidAmount,
      cardPaid: billing.cardPaidAmount,
      upiBankAccountId: billing.upiBankAccountId,
      cardBankAccountId: billing.cardBankAccountId,
      refundBankAccountId: billing.refundBankAccountId,
      advancePaid: billing.advancePaidAmount,
      dueCollectionPaid: billing.laterReceipts,
      balanceDue: billing.invoiceBalanceDue,
      changeSettlementMethod: billing.changeReturnMethod,
      changeSettlementAmount: billing.changeReturnAmount,
      changeSettlementPaymentMode: billing.changeCreditSourcePaymentMode,
      promiseDate: dueDate,
      metalPaymentAllocations: billing.metalPaymentAllocations,
    );
  }

  String _customerAddressForInvoice() {
    final enteredAddress = InvoiceAddressFormatter.withoutCountry(
      billing.cityCtrl.text,
    );
    final selectedCustomer = billing.selectedCustomer;
    final selectedAddress = selectedCustomer == null
        ? ''
        : InvoiceAddressFormatter.fromParts(
            street: selectedCustomer.addressLine1,
            addressLine2: selectedCustomer.addressLine2,
            city: selectedCustomer.city,
            state: selectedCustomer.state,
            pincode: selectedCustomer.pincode,
          );
    if (selectedAddress.isEmpty) return enteredAddress;
    if (enteredAddress.isEmpty) return selectedAddress;

    final normalizedEntered = _normalizeAddressForComparison(enteredAddress);
    final normalizedSelected = _normalizeAddressForComparison(selectedAddress);
    final normalizedCity =
        _normalizeAddressForComparison(selectedCustomer?.city ?? '');
    if (normalizedSelected.length > normalizedEntered.length &&
        (normalizedEntered == normalizedCity ||
            normalizedSelected.contains(normalizedEntered))) {
      return selectedAddress;
    }
    return enteredAddress;
  }

  String _normalizeAddressForComparison(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  List<SaleItemModel> _buildPrintableSaleItemSnapshots() {
    return billing.saleItems.map((source) {
      final item = SaleItemModel(
        metal: source.metal,
        makingChargeType: source.makingChargeType,
        isLessPerPiece: source.isLessPerPiece,
      );
      item.descCtrl.text = source.descCtrl.text;
      item.pcsCtrl.text = source.pcs.toString();
      item.setUnitProfile(source.unitProfile);
      item.setHuidText(source.huidText);
      item.purityCtrl.text = source.purityCtrl.text;
      item.grossCtrl.text = source.grossCtrl.text;
      item.lessCtrl.text = source.lessCtrl.text;
      item.rateCtrl.text = source.rateCtrl.text;
      item.makingCtrl.text = source.makingCtrl.text;
      item.setInvoiceHsnCode(billing.invoiceHsnCodeForMetal(source.metal));
      if (source.linkedStockItemId != null) {
        item.attachStockReference(
          stockItemId: source.linkedStockItemId!,
          stockUnitId: source.linkedStockUnitId,
          stockUnitCost: source.linkedStockUnitCost,
          stockSnapshotNetWeight: source.linkedStockSnapshotNetWeight,
          sku: source.linkedStockSku ?? '',
        );
      }
      return item;
    }).toList(growable: false);
  }

  // Reserve the next sequence number from the database for the preview invoice.
  Future<void> _syncNextInvoicePreview() async {
    if (billing.isCurrentSaleCommitted) {
      return;
    }

    try {
      final nextSequence = await _checkoutRepo.fetchNextInvoiceSequence(
        shopInitials: billing.shopInitials,
        financialYear: billing.currentFinancialYear,
        billType: billing.billType,
      );
      billing.updateInvoiceSequencePreview(nextSequence);
    } catch (_) {
      // Fall back to the invoice already held in preview memory.
    }
  }

  // Persist the bill and line items to the database.
  PosInvoiceModel _copyInvoiceWithNumber(
    PosInvoiceModel source,
    String invoiceNumber,
  ) {
    return source.copyWith(invoiceNumber: invoiceNumber);
  }

  PosInvoiceModel _copyInvoiceWithSaleItems(
    PosInvoiceModel source,
    List<SaleItemModel> saleItems,
  ) {
    return source.copyWith(saleItems: saleItems);
  }
}
