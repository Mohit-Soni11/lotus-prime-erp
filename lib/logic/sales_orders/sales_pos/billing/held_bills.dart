part of '../pos_billing_controller.dart';

extension _HeldBills on PosBillingController {
  Future<void> _restoreHeldBills() async {
    final restored = (await _holdRepo.loadHeldBills()).toList();
    if (_isDisposed) return;
    restored.sort((a, b) => b.holdTime.compareTo(a.holdTime));
    heldBills
      ..clear()
      ..addAll(restored);
    notifyListeners();
  }

  Future<void> _persistHeldBills() async {
    if (heldBills.isEmpty) {
      await _holdRepo.clear();
      return;
    }
    await _holdRepo.saveHeldBills(heldBills);
  }

  Future<void> _restoreSelectedCustomer(
    int? customerId, {
    bool syncPlaceOfSupply = true,
  }) async {
    if (customerId == null) {
      return;
    }

    try {
      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(customerId)))
          .getSingleOrNull();
      if (_isDisposed) return;
      if (row == null) {
        return;
      }

      selectedCustomer = _customerListItemFromRow(row);
      nameCtrl.text = selectedCustomer!.name;
      mobileCtrl.text = selectedCustomer!.mobile;
      cityCtrl.text = selectedCustomer!.city;
      panCtrl.text = selectedCustomer!.panCardNumber;
      gstCtrl.text = selectedCustomer!.gstNumber.trim().toUpperCase();
      if (syncPlaceOfSupply) {
        _setPlaceOfSupplyFromCustomer(
          stateText: selectedCustomer!.state,
          gstin: selectedCustomer!.gstNumber,
          notify: false,
        );
      }
      notifyListeners();
      unawaited(_fetchCustomerHistory(row.id));
    } catch (_) {
      selectedCustomer = null;
    }
  }

  PosHoldBillModel _buildHoldSnapshot() {
    return PosHoldBillModel(
      holdId: DateTime.now().millisecondsSinceEpoch.toString(),
      holdTime: DateTime.now(),
      selectedCustomerId: selectedCustomer?.id,
      customerName: nameCtrl.text,
      customerMobile: mobileCtrl.text,
      customerCity: cityCtrl.text,
      recipientDetailsRequested: _recipientDetailsRequested,
      customerPan: panCtrl.text,
      customerGst: gstCtrl.text,
      placeOfSupplyStateCode: placeOfSupplyStateCode,
      placeOfSupply: placeOfSupplyName,
      billingMode: billingMode,
      billType: billType,
      gstPricingMode: gstPricingMode,
      tradeInMode: tradeInMode,
      customerMetalSettlementType: customerMetalSettlementType,
      discountType: discountType,
      promiseDate: promiseDate,
      discountInput: discountCtrl.text,
      metalDiscounts: Map.of(_metalDiscounts),
      settleFirstMetal:
          _manualMetalSettlement ? null : settleFirstMetals.firstOrNull,
      manualPaidByMetal:
          _manualMetalSettlement ? Map.of(_manualPaidByMetal) : const {},
      cashInput: cashCtrl.text,
      upiInput: upiCtrl.text,
      cardInput: cardCtrl.text,
      advanceInput: advCtrl.text,
      goldBhawInput: goldBhawCtrl.text,
      silverBhawInput: silverBhawCtrl.text,
      platinumBhawInput: platBhawCtrl.text,
      diamondBhawInput: diaBhawCtrl.text,
      grandTotal: finalPayableAmount,
      savedSaleItems: saleItems
          .map(PosHoldSaleItemSnapshot.capture)
          .toList(growable: false),
      savedTradeInItems: tradeInItems
          .map(PosHoldTradeInSnapshot.capture)
          .toList(growable: false),
    );
  }

  void _restoreHoldSnapshot(PosHoldBillModel holdBill) {
    billingMode = holdBill.billingMode;
    billType = holdBill.billType;
    gstPricingMode = holdBill.gstPricingMode;
    tradeInMode = holdBill.tradeInMode;
    customerMetalSettlementType = holdBill.customerMetalSettlementType;
    discountType = holdBill.discountType;
    promiseDate = holdBill.promiseDate;

    nameCtrl.text = holdBill.customerName;
    mobileCtrl.text = holdBill.customerMobile;
    cityCtrl.text = holdBill.customerCity;
    _recipientDetailsRequested = holdBill.recipientDetailsRequested;
    panCtrl.text = holdBill.customerPan;
    gstCtrl.text = holdBill.customerGst;
    _setPlaceOfSupplyFromSnapshot(
      stateCode: holdBill.placeOfSupplyStateCode,
      placeOfSupply: holdBill.placeOfSupply,
      notify: false,
    );

    discountCtrl.text = holdBill.discountInput;
    cashCtrl.text = holdBill.cashInput;
    upiCtrl.text = holdBill.upiInput;
    cardCtrl.text = holdBill.cardInput;
    advCtrl.clear(); // A parked draft is not proof of a booking payment.

    goldBhawCtrl.text = holdBill.goldBhawInput;
    silverBhawCtrl.text = holdBill.silverBhawInput;
    platBhawCtrl.text = holdBill.platinumBhawInput;
    diaBhawCtrl.text = holdBill.diamondBhawInput;

    for (final snapshot in holdBill.savedSaleItems) {
      final item = snapshot.restore();
      item.addListener(_onChildItemChanged);
      saleItems.add(item);
    }

    for (final snapshot in holdBill.savedTradeInItems) {
      final item = snapshot.restore();
      item.addListener(_onChildItemChanged);
      tradeInItems.add(item);
    }

    _metalDiscounts.addAll(holdBill.metalDiscounts);
    if (holdBill.settleFirstMetal != null) {
      _settleFirstMetals.add(holdBill.settleFirstMetal!);
    }
    _manualPaidByMetal.addAll(holdBill.manualPaidByMetal);
    _manualMetalSettlement = _manualPaidByMetal.isNotEmpty;

    activeRowIndex = saleItems.isEmpty ? -1 : 0;
    unawaited(
      _restoreSelectedCustomer(
        holdBill.selectedCustomerId,
        syncPlaceOfSupply: false,
      ),
    );
  }

  bool _holdCurrentBill() {
    if (!canHoldCurrentBill) return false;

    final newHold = _buildHoldSnapshot();
    heldBills.insert(0, newHold);
    clearEntirePOS(isHolding: false);
    notifyListeners();
    unawaited(_persistHeldBills());
    return true;
  }

  void _resumeBill(String holdId) {
    final targetBillIndex = heldBills.indexWhere((b) => b.holdId == holdId);
    if (targetBillIndex == -1) return;

    final targetBill = heldBills[targetBillIndex];

    // Reattach listeners because held items lose listeners during parking.
    heldBills.removeAt(targetBillIndex);
    clearEntirePOS(isHolding: false);
    _restoreHoldSnapshot(targetBill);
    notifyListeners();
    unawaited(_persistHeldBills());
  }

  void _deleteHeldBill(String holdId) {
    heldBills.removeWhere((b) => b.holdId == holdId);
    notifyListeners();
    unawaited(_persistHeldBills());
  }
}
