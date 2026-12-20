part of '../pos_billing_controller.dart';

extension _BillImport on PosBillingController {
  Future<bool> _initializeForEdit(int billId) async {
    isLoadingEditBill = true;
    editLoadError = null;
    notifyListeners();

    try {
      final details = await _checkoutRepo.fetchEditableBill(billId);
      if (_isDisposed) return false;
      if (details == null) {
        editLoadError = 'Sales bill could not be loaded for editing.';
        return false;
      }

      clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
      editingBillId = billId;

      final bill = details.bill;
      editingBillDate = bill.billDate;
      _laterReceipts = details.laterReceipts;
      _committedInvoiceNumber = bill.billNo;
      billingMode = _billingModeFromDb(bill.billingMode);
      billType = _billTypeFromDb(bill.billType);
      gstPricingMode = _gstPricingModeFromDb(bill.gstPricingMode);
      tradeInMode = _tradeInModeFromDb(bill.tradeInMode);
      customerMetalSettlementType = details.tradeInItems.isEmpty
          ? CustomerMetalSettlementType.exchangeAdjustment
          : _customerMetalSettlementTypeFromDb(
              details.tradeInItems.first.settlementType,
            );
      discountType = DiscountType.flatAmount;
      promiseDate = bill.promiseDate;

      nameCtrl.text = bill.customerName ?? '';
      mobileCtrl.text = bill.mobile ?? '';
      cityCtrl.clear();
      _setPlaceOfSupplyFromSnapshot(
        stateCode: bill.customerStateCodeSnapshot,
        placeOfSupply: bill.placeOfSupplySnapshot,
        notify: false,
      );
      discountCtrl.text = _formatEditNumber(bill.discount);
      cashCtrl.text = _formatEditNumber(bill.cashPaid);
      upiCtrl.text = _formatEditNumber(bill.upiPaid);
      cardCtrl.text = _formatEditNumber(bill.cardPaid);
      final existingBankRows = await (_db.select(_db.bankTransactions)
            ..where((row) => row.referenceId.isIn([
                  '${bill.billNo}#UPI',
                  '${bill.billNo}#CARD',
                  '${bill.billNo}#CHANGE_RETURN#RETURN_UPI',
                ]))
            ..where((row) => row.isVoided.equals(false)))
          .get();
      for (final row in existingBankRows) {
        if (row.paymentMode == 'UPI' &&
            row.referenceId == '${bill.billNo}#UPI') {
          upiBankAccountId = row.accountId;
        }
        if (row.paymentMode == 'CARD' &&
            row.referenceId == '${bill.billNo}#CARD') {
          cardBankAccountId = row.accountId;
        }
        if (row.referenceType == 'CUSTOMER_CHANGE' &&
            row.referenceId?.endsWith('#RETURN_UPI') == true) {
          refundBankAccountId = row.accountId;
        }
      }
      advCtrl.text = _formatEditNumber(bill.advancePaid);

      if (bill.customerId != null) {
        await _restoreSelectedCustomer(bill.customerId);
      }
      _setPlaceOfSupplyFromSnapshot(
        stateCode: bill.customerStateCodeSnapshot,
        placeOfSupply: bill.placeOfSupplySnapshot,
        notify: false,
      );

      for (final row in details.items) {
        final item = SaleItemModel(
          metal: _metalFromDb(row.metalType),
          makingChargeType: _makingChargeTypeFromDb(row.makingChargeType),
          isLessPerPiece: row.lessWeightPerPiece,
        );
        item.addListener(_onChildItemChanged);
        final unitProfile = PosItemUnitProfile.fromStorageValue(
          row.quantityUnitCode,
        );
        if (unitProfile != null) {
          item.setStoredUnitProfile(unitProfile);
        }
        item.setInvoiceUnitLabel(row.quantityUnitDisplayName);
        item.descCtrl.text = row.itemName;
        item.pcsCtrl.text = row.quantity.toString();
        item.setHuidText(row.huid ?? '');
        item.purityCtrl.text =
            item.metal == MetalType.silver && row.purity == '-'
                ? ''
                : row.purity;
        item.grossCtrl.text = _formatEditNumber(row.grossWeight);
        item.lessCtrl.text = _formatEditNumber(row.lessWeight);
        item.rateCtrl.text = _formatEditNumber(row.rate);
        item.makingCtrl.text = _formatEditNumber(row.makingChargeInput);
        if (row.linkedStockItemId != null && row.linkedStockSku != null) {
          item.attachStockReference(
            stockItemId: row.linkedStockItemId!,
            stockUnitId: row.linkedStockUnitId,
            stockUnitCost: row.stockUnitCost,
            stockSnapshotNetWeight: row.netWeight,
            sku: row.linkedStockSku!,
          );
        }
        saleItems.add(item);
      }

      for (final row in details.tradeInItems) {
        final item = TradeInItemModel(metal: _metalFromDb(row.metalType));
        item.addListener(_onChildItemChanged);
        item.descCtrl.text = row.itemDescription;
        item.grossCtrl.text = _formatEditNumber(row.grossWeight);
        item.lessCtrl.text = _formatEditNumber(row.lessWeight);
        // Preserve legacy zero-value silver lines when editing an older bill.
        item.purityCtrl.text = item.metal == MetalType.silver &&
                row.purity == 0 &&
                row.lineAmount == 0
            ? '0'
            : _formatEditNumber(row.purity);
        item.rateCtrl.text = _formatEditNumber(row.rate);
        tradeInItems.add(item);
      }

      if (details.metalAllocations.isNotEmpty) {
        _metalDiscounts.addEntries(details.metalAllocations.map(
          (allocation) => MapEntry(allocation.metal, allocation.discountAmount),
        ));
        _settleFirstMetals.addAll(details.metalAllocations
            .where((allocation) => allocation.settleFirst)
            .map((allocation) => allocation.metal));
        _manualMetalSettlement = _settleFirstMetals.isEmpty;
        if (_manualMetalSettlement) {
          _manualPaidByMetal.addEntries(details.metalAllocations.map(
            (allocation) => MapEntry(allocation.metal, allocation.totalPaid),
          ));
        }
      }

      activeRowIndex = saleItems.isEmpty ? -1 : 0;
      notifyListeners();
      return true;
    } catch (error) {
      editLoadError = 'Sales bill could not be loaded for editing.';
      return false;
    } finally {
      isLoadingEditBill = false;
      notifyListeners();
    }
  }

  Future<bool> _initializeFromAdvanceOrder(int orderId) async {
    isLoadingAdvanceConversion = true;
    advanceConversionError = null;
    notifyListeners();

    try {
      final details = await _bookingAdvanceRepo.fetchEditableBooking(orderId);
      if (_isDisposed) return false;
      if (details == null ||
          !const {'PENDING', 'READY'}.contains(details.order.status)) {
        advanceConversionError =
            'Advance order could not be loaded for conversion.';
        return false;
      }

      clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
      convertedAdvanceOrderId = orderId;

      final order = details.order;
      convertedAdvanceOrderNo = order.orderNo;
      await _restoreSelectedCustomer(order.customerId);
      billingMode = BillingMode.retail;
      billType = SalesInvoiceTaxPolicy.defaultBillType;
      gstPricingMode = SalesInvoiceTaxPolicy.gstPricingModeFor(billType);

      final item = SaleItemModel(metal: _metalFromDb(order.metalType));
      item.addListener(_onChildItemChanged);
      item.descCtrl.text = order.itemName;
      item.pcsCtrl.text = '1';
      item.purityCtrl.text = order.purity;
      item.grossCtrl.text = _formatEditNumber(order.approxWeight);
      item.lessCtrl.clear();
      item.rateCtrl.text = _formatEditNumber(order.lockedRate);
      saleItems.add(item);
      _convertedAdvanceSaleItem = item;
      activeRowIndex = 0;

      final totalAdvance =
          details.advances.fold<double>(0, (sum, row) => sum + row.amountPaid);
      advCtrl.text = _formatEditNumber(totalAdvance);

      notifyListeners();
      return true;
    } catch (_) {
      advanceConversionError =
          'Advance order could not be loaded for conversion.';
      return false;
    } finally {
      isLoadingAdvanceConversion = false;
      notifyListeners();
    }
  }

  Future<bool> _cancelAdvanceSaleDraft() async {
    if (convertedAdvanceOrderId == null || isCurrentSaleCommitted) {
      return false;
    }

    final customerId = selectedCustomer?.id ?? customerHistory?.id;
    clearEntirePOS(isHolding: false, refreshInvoicePreview: false);
    await _restoreSelectedCustomer(customerId);
    return true;
  }

  void _finishAdvanceConversion() {
    if (convertedAdvanceOrderId == null || _isDisposed) return;
    convertedAdvanceOrderId = null;
    convertedAdvanceOrderNo = null;
    _convertedAdvanceSaleItem = null;
    advanceConversionError = null;
    notifyListeners();
  }

  String _formatEditNumber(double value) {
    return PosNumberFormatter.compact(value, maxFractionDigits: 3);
  }

  MetalType _metalFromDb(String value) {
    final normalized = value.trim().toUpperCase();
    for (final metal in MetalType.values) {
      if (metal.displayName == normalized ||
          metal.name.toUpperCase() == normalized) {
        return metal;
      }
    }
    return MetalType.gold;
  }

  MakingChargeType _makingChargeTypeFromDb(String value) {
    switch (value.trim().toUpperCase()) {
      case 'PERCENTAGE':
        return MakingChargeType.percentage;
      case 'PER_KG':
        return MakingChargeType.perKg;
      case 'PER_PIECE':
        return MakingChargeType.perPiece;
      case 'PER_GRAM':
      default:
        return MakingChargeType.perGram;
    }
  }

  BillingMode _billingModeFromDb(String value) {
    return value.trim().toUpperCase() == 'WHOLESALE'
        ? BillingMode.wholesale
        : BillingMode.retail;
  }

  BillType _billTypeFromDb(String value) {
    return SalesInvoiceTaxPolicy.billTypeFromStorage(value);
  }

  GstPricingMode _gstPricingModeFromDb(String value) {
    return value.trim().toUpperCase() == GstPricingMode.inclusive.storageValue
        ? GstPricingMode.inclusive
        : GstPricingMode.exclusive;
  }

  TradeInAdjustMode _tradeInModeFromDb(String value) {
    return value.trim().toUpperCase() == 'METAL_ADJUST'
        ? TradeInAdjustMode.metalAdjust
        : TradeInAdjustMode.cashAdjust;
  }

  CustomerMetalSettlementType _customerMetalSettlementTypeFromDb(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized == 'PURCHASE_FROM_CUSTOMER') {
      return CustomerMetalSettlementType.purchaseFromCustomer;
    }
    return CustomerMetalSettlementType.exchangeAdjustment;
  }

  Future<void> _initializeInvoiceNumberPreview() async {
    await _initShopName();
    await refreshInvoiceSequencePreview();
  }

  double _parseSafeNumber(String text) {
    return PosNumberParser.parseNonNegative(text);
  }
}
