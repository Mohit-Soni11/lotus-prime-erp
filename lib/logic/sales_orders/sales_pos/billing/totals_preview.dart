part of '../pos_billing_controller.dart';

extension _TotalsPreview on PosBillingController {
  String get _formattedInvoice =>
      _committedInvoiceNumber ??
      PosInvoiceSeriesFormatter.build(
        businessCode: shopInitials,
        documentCode: invoiceDocumentCode,
        financialYearToken: currentFinancialYear,
        sequence: nextSequence,
      );

  Future<void> _refreshInvoiceSequencePreview() async {
    if (isCurrentSaleCommitted) return;

    try {
      final sequence = await _checkoutRepo.fetchNextInvoiceSequence(
        shopInitials: shopInitials,
        financialYear: currentFinancialYear,
        billType: billType,
      );
      updateInvoiceSequencePreview(sequence);
    } catch (_) {
      // Keep the current preview when invoice sequence lookup is unavailable.
    }
  }

  void _updateInvoiceSequencePreview(int sequence) {
    final sanitizedSequence = sequence < 1 ? 1 : sequence;
    if (nextSequence == sanitizedSequence) {
      return;
    }
    nextSequence = sanitizedSequence;
    if (!isCurrentSaleCommitted) {
      notifyListeners();
    }
  }

  void _markCurrentSaleCommitted(String invoiceNumber) {
    _committedInvoiceNumber ??= invoiceNumber;
    notifyListeners();
  }

  void _releaseUncommittedInvoicePreview() {
    if (_committedInvoiceNumber == null || editingBillId != null) {
      return;
    }
    _committedInvoiceNumber = null;
    unawaited(refreshInvoiceSequencePreview());
    notifyListeners();
  }

  PosTotals get _previewTotals {
    return _cachedTotals ??= const CalculatePosTotals()(
      PosTotalsInput(
        saleItems: saleItems,
        tradeInItems: tradeInItems,
        billingMode: billingMode,
        billType: billType,
        gstPricingMode: gstPricingMode,
        tradeInMode: tradeInMode,
        discountType: discountType,
        discountInput: _discountInput,
        metalDiscounts: _metalDiscounts,
        cashInput: _cashInput,
        upiInput: _upiInput,
        cardInput: _cardInput,
        advanceInput:
            isEditingExistingBill || isConvertingAdvance ? _advInput : 0,
        laterReceipts: _laterReceipts,
        goldBhawInput: _goldBhawInput,
        silverBhawInput: _silverBhawInput,
        platinumBhawInput: _platBhawInput,
        diamondBhawInput: _diaBhawInput,
        metalGstRates: _metalGstRates,
        defaultJewelleryGstRate: PosBillingController._defaultJewelleryGstRate,
        makingGstRate: _makingGstRate,
        roundOffGstAmount: _roundOffGstAmount,
        amountTolerance: PosBillingController._invoiceAmountTolerance,
      ),
    );
  }
}
