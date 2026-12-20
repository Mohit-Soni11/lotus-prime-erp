part of '../pos_billing_controller.dart';

extension _PaymentAllocation on PosBillingController {
  Map<MetalType, double> get _effectiveMetalDiscounts {
    if (_metalDiscounts.isNotEmpty) return Map.unmodifiable(_metalDiscounts);
    final gross = grossAmount;
    if (gross <= PosBillingController._invoiceAmountTolerance ||
        discountAmount <= 0) {
      return const {};
    }
    return {
      for (final metal in presentPaymentAllocationMetals)
        metal: discountAmount * _grossForMetal(metal) / gross,
    };
  }

  double _grossForMetal(MetalType metal) {
    if (billingMode == BillingMode.retail) {
      return saleItems
          .where((item) => item.metal == metal)
          .fold(0.0, (sum, item) => sum + item.totalValue);
    }
    switch (metal) {
      case MetalType.gold:
        return goldBhawAmt + goldMakingCharge;
      case MetalType.silver:
        return silverBhawAmt + silverMakingCharge;
      case MetalType.platinum:
        return platBhawAmt + platinumMakingCharge;
      case MetalType.diamond:
        return diaBhawAmt + diamondMakingCharge;
    }
  }

  void _setMetalDiscount(MetalType metal, double amount) {
    if (!presentPaymentAllocationMetals.contains(metal)) return;
    if (_metalDiscounts.isEmpty) _metalDiscounts.addAll(metalDiscounts);
    _metalDiscounts[metal] = amount.clamp(0.0, double.infinity).toDouble();
    notifyListeners();
  }

  bool get _hasConfirmedChangeReturn =>
      hasChangeReturn &&
      changeReturnMethod != null &&
      canReturnChangeWith(changeReturnMethod!);

  List<MetalType> get _presentPaymentAllocationMetals {
    return _metalPaymentAllocator.collectMetals(
      saleItems: saleItems,
      tradeInItems: tradeInItems,
    );
  }

  Set<MetalType> get _effectiveSettleFirstMetals {
    if (_manualMetalSettlement) return const {};
    final present = presentPaymentAllocationMetals.toSet();
    final selected = _settleFirstMetals.where(present.contains).toSet();
    if (selected.isNotEmpty || present.isEmpty) return selected;
    return {presentPaymentAllocationMetals.first};
  }

  List<PosInvoiceMetalPaymentAllocation> get _metalPaymentAllocations {
    return _metalPaymentAllocator.allocate(
      saleItems: saleItems,
      tradeInItems: tradeInItems,
      billingMode: billingMode,
      tradeInMode: tradeInMode,
      grossAmount: grossAmount,
      discountAmount: discountAmount,
      metalDiscounts: _metalDiscounts,
      metalGstAmounts: {
        MetalType.gold: goldGst,
        MetalType.silver: silverGst,
        MetalType.platinum: platinumGst,
        MetalType.diamond: diamondGst,
      },
      metalGrossAmounts: {
        for (final metal in presentPaymentAllocationMetals)
          metal: _grossForMetal(metal),
      },
      gstPricingMode: gstPricingMode,
      taxableAmount: taxableAmount,
      totalGst: totalGst,
      roundOffAmount: roundOffAmount,
      netPayable: finalPayableAmount,
      cashPaid: cashPaidAmount,
      upiPaid: upiPaidAmount,
      cardPaid: cardPaidAmount,
      advancePaid: advancePaidAmount,
      settleFirstMetals: settleFirstMetals,
      manualPaidByMetal: _manualMetalSettlement ? _manualPaidByMetal : const {},
    );
  }

  void _setManualMetalSettlement(bool manual) {
    if (_manualMetalSettlement == manual) return;
    if (manual) {
      _manualPaidByMetal
        ..clear()
        ..addEntries(metalPaymentAllocations.map(
          (allocation) => MapEntry(allocation.metal, allocation.totalPaid),
        ));
    } else {
      _manualPaidByMetal.clear();
    }
    _manualMetalSettlement = manual;
    notifyListeners();
  }

  void _setManualMetalPaid(MetalType metal, double amount) {
    if (!_manualMetalSettlement ||
        !presentPaymentAllocationMetals.contains(metal)) {
      return;
    }
    _manualPaidByMetal[metal] = amount.clamp(0.0, double.infinity).toDouble();
    notifyListeners();
  }

  String? get _metalSettlementError {
    for (final metal in presentPaymentAllocationMetals) {
      if ((_metalDiscounts[metal] ?? 0) >
          _grossForMetal(metal) +
              PosBillingController._invoiceAmountTolerance) {
        return '${metal.displayName} discount exceeds its gross amount.';
      }
    }
    if (!_manualMetalSettlement || !shouldShowMetalPaymentAllocation) {
      return null;
    }
    final allocations = metalPaymentAllocations;
    for (final allocation in allocations) {
      final payable = allocation.netPayable < 0 ? 0.0 : allocation.netPayable;
      if ((_manualPaidByMetal[allocation.metal] ?? 0) >
          payable + PosBillingController._invoiceAmountTolerance) {
        return '${allocation.metal.displayName} payment exceeds its payable amount.';
      }
    }
    final entered =
        _manualPaidByMetal.values.fold(0.0, (sum, value) => sum + value);
    // Metal allocations describe tender at issue. Later receipts are applied separately.
    final issueTender = invoiceTotalPaid - laterReceipts;
    if ((entered - issueTender).abs() >
        PosBillingController._invoiceAmountTolerance) {
      return 'Metal payments must total Rs ${issueTender.toStringAsFixed(2)}.';
    }
    return null;
  }

  bool _canReturnChangeWith(RefundMethod method) {
    if (!hasChangeReturn) return false;
    if (method == RefundMethod.refundPayable) {
      return selectedCustomer != null;
    }
    return true;
  }

  void _setChangeReturnMethod(RefundMethod? method) {
    if (changeReturnMethod == method) {
      return;
    }
    changeReturnMethod = method;
    notifyListeners();
  }

  void _clearChangeReturnMethod() {
    if (changeReturnMethod != null) {
      changeReturnMethod = null;
    }
  }

  void _toggleSettleFirstMetal(MetalType metal) {
    final present = presentPaymentAllocationMetals.toSet();
    if (!present.contains(metal)) return;
    _manualMetalSettlement = false;
    _manualPaidByMetal.clear();
    _settleFirstMetals
      ..clear()
      ..add(metal);
    notifyListeners();
  }

  void _clearMetalSettlementPreferences() {
    if (_settleFirstMetals.isEmpty) return;
    _settleFirstMetals.clear();
    notifyListeners();
  }

  void _pruneMetalSettlementPreferences() {
    final present = presentPaymentAllocationMetals.toSet();
    _settleFirstMetals.removeWhere((metal) => !present.contains(metal));
    _manualPaidByMetal.removeWhere((metal, _) => !present.contains(metal));
    _metalDiscounts.removeWhere((metal, _) => !present.contains(metal));
    if (present.length <= 1) {
      if (_metalDiscounts.isNotEmpty) {
        final remaining =
            _metalDiscounts.values.fold(0.0, (sum, value) => sum + value);
        discountType = DiscountType.flatAmount;
        discountCtrl.text = remaining.toStringAsFixed(2);
        _metalDiscounts.clear();
      }
      _manualPaidByMetal.clear();
      _manualMetalSettlement = false;
    }
  }
}
