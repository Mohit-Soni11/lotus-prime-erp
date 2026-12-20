part of 'purchase_entry_controller.dart';

extension _PurchaseEntryPosting on PurchaseEntryController {
  Future<bool> _runSavePurchase() async {
    if (upiPaid > 0 && upiBankAccountId == null) {
      _saveErrorMessage = 'Select the account used for the UPI payout.';
      notifyListeners();
      return false;
    }
    if (cardPaid > 0 && cardBankAccountId == null) {
      _saveErrorMessage = 'Select the account used for the card payout.';
      notifyListeners();
      return false;
    }
    if (_isSaving) {
      return false;
    }

    final enteredItems = items.where((item) => item.hasContent).toList();
    if (enteredItems.isEmpty) {
      _saveErrorMessage = 'Add at least one purchase item before saving.';
      notifyListeners();
      return false;
    }

    if (enteredItems.any((item) => !item.isValidEntry)) {
      _saveErrorMessage =
          'Complete every purchase line with a net weight and rate before saving.';
      notifyListeners();
      return false;
    }

    if (nameCtrl.text.trim().isEmpty) {
      _saveErrorMessage =
          'Enter or select the customer seller before saving this voucher.';
      notifyListeners();
      return false;
    }

    final readinessError = invoiceReadinessError;
    if (readinessError != null) {
      _saveErrorMessage = readinessError.replaceFirst(
        'generating invoice',
        'saving this voucher',
      );
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _saveErrorMessage = null;
    notifyListeners();

    try {
      final pendingSellerPayout = hasPendingSellerPayout;
      final sellerPayoutExcess = hasSellerPayoutExcess;
      final result = await _purchaseRepository.savePurchase(
        PurchaseVoucherDraft(
          sequenceNo: _purchaseNo,
          voucherNo: formattedPurchaseNo,
          source: purchaseSource,
          taxType: PurchaseTaxType.normal,
          discountType: PurchaseDiscountType.flatAmount,
          discountValue: 0.0,
          discountAmount: 0.0,
          grossAmount: grossPurchaseAmount,
          taxableAmount: netPurchaseAmount,
          gstAmount: 0.0,
          cgstAmount: 0.0,
          sgstAmount: 0.0,
          grandTotal: grandTotal,
          cashPaid: cashPaid,
          upiPaid: upiPaid,
          upiBankAccountId: upiBankAccountId,
          bankPaid: 0.0,
          cardPaid: cardPaid,
          cardBankAccountId: cardBankAccountId,
          totalPaid: totalPaid,
          balanceDue: balanceDue,
          dueMode: pendingSellerPayout
              ? PurchaseEntryController.sellerPayoutPendingMode
              : null,
          excessMode: sellerPayoutExcess
              ? PurchaseEntryController.sellerPayoutExcessMode
              : null,
          promiseDate: pendingSellerPayout ? payoutCommitmentDate : null,
          paymentMeta: pendingSellerPayout
              ? 'Remaining seller payout scheduled by commitment date.'
              : null,
          sellerPhotoPath: sellerPhotoPath,
          party: PurchaseVoucherPartyDraft(
            customerId: selectedCustomer?.id,
            supplierId: null,
            name: nameCtrl.text.trim(),
            mobile:
                mobileCtrl.text.trim().isEmpty ? null : mobileCtrl.text.trim(),
            city: cityCtrl.text.trim().isEmpty ? null : cityCtrl.text.trim(),
            panNumber: panCtrl.text.trim().isEmpty ? null : panCtrl.text.trim(),
            gstNumber: null,
          ),
          items: enteredItems
              .map(
                (item) => PurchaseVoucherItemDraft(
                  metal: item.metal,
                  description: item.descCtrl.text.trim(),
                  grossWeight: item.grossWt,
                  lessWeight: item.lessWt,
                  netWeight: item.netWt,
                  purity: item.purity,
                  fineWeight: item.fineWt,
                  rate: item.rate,
                  lineAmount: item.totalValue,
                ),
              )
              .toList(),
        ),
      );

      if (result == null) {
        _saveErrorMessage =
            'The purchase could not be saved. Please review the item details and try again.';
        return false;
      }

      _resetForm();
      await _syncNextPurchaseSequence();
      return true;
    } catch (error) {
      AppLogger.debug('PurchaseEntryController.savePurchase: $error');
      _saveErrorMessage =
          'The purchase could not be saved. Please review the details and try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _resetForm() {
    FocusManager.instance.primaryFocus?.unfocus();
    final removedItems = List<PurchaseItemModel>.from(items);
    for (final item in removedItems) {
      item.removeListener(_notify);
    }
    items.clear();

    mobileCtrl.clear();
    nameCtrl.clear();
    cityCtrl.clear();
    panCtrl.clear();
    cashCtrl.clear();
    upiCtrl.clear();
    cardCtrl.clear();
    upiBankAccountId = null;
    cardBankAccountId = null;
    payoutCommitmentDateCtrl.clear();

    payoutCommitmentDate = null;
    sellerPhotoPath = null;
    customerSuggestions = [];
    selectedCustomer = null;
    counterpartNotFound = false;
    _saveErrorMessage = null;

    for (final item in removedItems) {
      _disposeItemAfterUnmount(item);
    }
  }

  void _disposeItemAfterUnmount(PurchaseItemModel item) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!item.isDisposed) {
        item.dispose();
      }
    });
  }

  double _parseAmount(String text) {
    if (text.trim().isEmpty) {
      return 0.0;
    }
    final normalized = text.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0.0;
  }
}
