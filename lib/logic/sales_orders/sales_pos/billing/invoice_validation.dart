part of '../pos_billing_controller.dart';

extension _InvoiceValidation on PosBillingController {
  bool _isBillableSaleItem(SaleItemModel item) {
    if (item.netWt <= PosBillingController._invoiceWeightTolerance) {
      return false;
    }
    if (billingMode == BillingMode.wholesale) {
      return true;
    }
    return item.rate > 0 &&
        item.totalValue > PosBillingController._invoiceAmountTolerance;
  }

  bool _isBillableTradeInItem(TradeInItemModel item) {
    return item.netWt > PosBillingController._invoiceWeightTolerance &&
        item.rate > 0 &&
        item.totalValue > PosBillingController._invoiceAmountTolerance;
  }

  Future<PosStockLinkIssue?> _validateStockLinkReadiness() async {
    for (var index = 0; index < saleItems.length; index++) {
      final item = saleItems[index];
      if (!_isBillableSaleItem(item) || item.hasLinkedStock) {
        continue;
      }

      final autoLinked = await _autoLinkUniqueExactStockForUnlinkedItem(
        rowIndex: index,
        item: item,
      );
      if (_isDisposed) {
        return null;
      }
      if (autoLinked) {
        continue;
      }

      final match = await _findMatchingStockForUnlinkedItem(item);
      if (_isDisposed) {
        return null;
      }
      if (match == null) {
        if (convertedAdvanceOrderId != null) {
          return PosStockLinkIssue(
            rowIndex: index,
            type: PosStockLinkIssueType.missingStock,
            message:
                'Add stock for item row ${index + 1} before generating the sales invoice. Advance booking conversion must be linked to inventory.',
          );
        }
        continue;
      }

      final label = item.descCtrl.text.trim().isEmpty
          ? match.displayTitle
          : item.descCtrl.text.trim();
      return PosStockLinkIssue(
        rowIndex: index,
        message:
            'Select stock for item row ${index + 1} ($label). Matching inventory is available, but this row is not linked, so stock will not deduct.',
      );
    }
    return null;
  }

  PosQuickStockIntakeModel _quickStockDraftForRow({
    required int rowIndex,
    required double wastagePercent,
    required double purchaseRate,
    required String huid,
    required int? supplierId,
    required String supplierName,
    String? purityLabel,
  }) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      throw RangeError.index(rowIndex, saleItems, 'rowIndex');
    }
    final item = saleItems[rowIndex];
    return PosQuickStockIntakeModel(
      rowIndex: rowIndex,
      itemName: item.descCtrl.text,
      metal: item.metal,
      purityLabel: (purityLabel ?? item.purityCtrl.text).trim(),
      grossWeight: _parseSafeNumber(item.grossCtrl.text),
      lessWeight: item.totalLessWt,
      netWeight: item.netWt,
      wastagePercent: wastagePercent,
      purchaseRate: purchaseRate,
      huid: huid,
      supplierId: supplierId,
      supplierName: supplierName,
    );
  }

  Future<void> _quickAddStockForSaleRow(PosQuickStockIntakeModel intake) async {
    if (intake.rowIndex < 0 || intake.rowIndex >= saleItems.length) {
      throw RangeError.index(intake.rowIndex, saleItems, 'rowIndex');
    }
    final stock = await _quickStockRepo.createSaleReadyStock(intake);
    if (_isDisposed) return;
    final item = saleItems[intake.rowIndex];
    _attachStockReferenceToExistingRow(
      rowIndex: intake.rowIndex,
      item: item,
      suggestion: stock,
    );
    notifyListeners();
  }

  Future<bool> _autoLinkUniqueExactStockForUnlinkedItem({
    required int rowIndex,
    required SaleItemModel item,
  }) async {
    final description = item.descCtrl.text.trim();
    if (description.isEmpty) {
      return false;
    }

    final match = await _stockLookupRepo.findUniqueExactDescription(
      query: description,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
    );
    if (match == null ||
        item.pcs > match.quantity ||
        item.netWt >
            match.netWeight + PosBillingController._invoiceWeightTolerance) {
      return false;
    }

    _attachStockReferenceToExistingRow(
      rowIndex: rowIndex,
      item: item,
      suggestion: match,
    );
    return true;
  }

  void _attachStockReferenceToExistingRow({
    required int rowIndex,
    required SaleItemModel item,
    required PosStockLookupModel suggestion,
  }) {
    _isApplyingStockSuggestion = true;
    try {
      if (item.purityCtrl.text.trim().isEmpty) {
        item.purityCtrl.text = _displayPurityForSuggestion(suggestion);
      }
      if (item.primaryHuidText.trim().isEmpty && suggestion.huids.isNotEmpty) {
        item.setHuidValues(suggestion.huids);
      }
      item.attachStockReference(
        stockItemId: suggestion.stockItemId,
        stockUnitId: suggestion.stockUnitId,
        stockUnitCost: suggestion.unitCost,
        stockSnapshotNetWeight: suggestion.netWeight,
        sku: suggestion.sku,
        category: suggestion.categoryLabel,
      );
      activeRowIndex = rowIndex;
    } finally {
      _isApplyingStockSuggestion = false;
    }
    clearAllStockSuggestions();
  }

  Future<PosStockLookupModel?> _findMatchingStockForUnlinkedItem(
    SaleItemModel item,
  ) async {
    final huid = item.primaryHuidText.trim();
    if (huid.isNotEmpty) {
      final match = await _stockLookupRepo.findExactByHuid(
        query: huid,
        metal: item.metal,
        purityLabel: item.purityCtrl.text,
      );
      if (match != null) {
        return match;
      }
    }

    final description = item.descCtrl.text.trim();
    if (description.isEmpty) {
      return null;
    }

    final matches = await _stockLookupRepo.searchByDescription(
      query: description,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
      limit: 1,
    );
    return matches.isEmpty ? null : matches.first;
  }

  String? _validateInvoiceReadiness() {
    if (_advInput != 0 && !isConvertingAdvance && !isEditingExistingBill) {
      return 'Open the saved booking to apply customer advance.';
    }
    if (upiPaidAmount > 0 && upiBankAccountId == null) {
      return 'Select the bank account that received the UPI payment.';
    }
    if (cardPaidAmount > 0 && cardBankAccountId == null) {
      return 'Select the bank account that received the card payment.';
    }
    if (hasChangeReturn &&
        changeReturnMethod == RefundMethod.upi &&
        refundBankAccountId == null) {
      return 'Select the bank account used to return UPI change.';
    }
    final baseError = const PosInvoiceReadinessValidator().validate(
      PosInvoiceReadinessInput(
        saleItems: saleItems,
        tradeInItems: tradeInItems,
        billingMode: billingMode,
        finalPayableAmount: finalPayableAmount,
        hasChangeReturn: hasChangeReturn,
        hasConfirmedChangeReturn: hasConfirmedChangeReturn,
        changeReturnMethod: changeReturnMethod,
        balanceDue: balanceDue,
        hasSelectedCustomer: selectedCustomer != null,
        hasPromiseDate: promiseDate != null,
        cashInput: _cashInput,
        upiInput: _upiInput,
        cardInput: _cardInput,
        advanceInput: _advInput,
        amountTolerance: PosBillingController._invoiceAmountTolerance,
        weightTolerance: PosBillingController._invoiceWeightTolerance,
      ),
    );
    if (baseError != null) return baseError;
    final allocationError = metalSettlementError;
    if (allocationError != null) return allocationError;

    if (billingMode == BillingMode.wholesale) {
      for (final line in saleItems) {
        final bhaw = switch (line.metal) {
          MetalType.gold => goldBhawCtrl,
          MetalType.silver => silverBhawCtrl,
          MetalType.platinum => platBhawCtrl,
          MetalType.diamond => diaBhawCtrl,
        };
        if ((double.tryParse(bhaw.text.replaceAll(',', '').trim()) ?? 0) <= 0) {
          return 'Enter a valid wholesale rate for each metal sold.';
        }
      }
    }
    if (isB2BTaxInvoice) {
      if (selectedCustomer == null) {
        return 'Select or create a B2B customer before generating the tax invoice.';
      }
      final gstin = gstCtrl.text.trim();
      final result = GstJurisdictionResolver.validateGstin(gstin);
      if (result.isEmpty) {
        return 'Add customer GSTIN before generating a B2B tax invoice.';
      }
      if (!result.isValidFormat) {
        return 'Enter a valid customer GSTIN before generating a B2B tax invoice.';
      }
    }

    return SalesInvoiceTaxPolicy.recipientIssue(
        type: billType,
        taxableAmount: taxableAmount,
        gstin: gstCtrl.text,
        name: nameCtrl.text,
        address: customerAddressForInvoice,
        requested: recipientDetailsRequested);
  }

  void _focusFirstInvoiceIssue() {
    for (int index = 0; index < saleItems.length; index++) {
      final item = saleItems[index];
      FocusNode focusNode = item.grossFocus;
      if (item.netWt <= PosBillingController._invoiceWeightTolerance) {
        focusNode = item.grossFocus;
      } else if (billingMode == BillingMode.retail && item.rate <= 0) {
        focusNode = item.rateFocus;
      } else if (billingMode == BillingMode.retail &&
          item.totalValue <= PosBillingController._invoiceAmountTolerance) {
        focusNode = item.grossFocus;
      } else {
        continue;
      }

      activeRowIndex = index;
      notifyListeners();
      Future.delayed(const Duration(milliseconds: 80), () {
        if (saleItems.contains(item)) {
          focusNode.requestFocus();
        }
      });
      return;
    }

    for (final item in tradeInItems) {
      if (_isBillableTradeInItem(item)) {
        continue;
      }
      Future.delayed(const Duration(milliseconds: 80), () {
        if (tradeInItems.contains(item)) {
          item.firstFieldFocus.requestFocus();
        }
      });
      return;
    }
  }

  void _focusSaleItemDescription(int rowIndex) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }
    final item = saleItems[rowIndex];
    activeRowIndex = rowIndex;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (saleItems.contains(item)) {
        item.firstFieldFocus.requestFocus();
      }
    });
  }

  // ==========================================
  // UI ACTIONS & MEMORY SAFE LISTENERS
  // ==========================================
  void _onChildItemChanged() {
    _clearChangeReturnMethod();
    _pruneMetalSettlementPreferences();
    notifyListeners();
  }
}
