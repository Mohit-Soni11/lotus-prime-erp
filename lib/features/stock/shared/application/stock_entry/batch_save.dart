part of '../add_stock_controller.dart';

extension _BatchSave on AddStockController {
  Future<bool> _saveAll() async {
    if (_isSaving) {
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    _notifyStockChanged();

    try {
      final validationError = await _validateBeforeSave();
      if (validationError != null) {
        _errorMessage = validationError;
        _isSaving = false;
        _notifyStockChanged();
        return false;
      }

      final rowsToSave = enteredRows;

      final purchaseDraft = await buildPurchaseVoucherDraft(rowsToSave);
      if (purchaseDraft != null) {
        final result = await _purchaseRepo.savePurchase(purchaseDraft);
        if (result == null) {
          _errorMessage = _purchaseSaveFailureMessage(
            '${_selectedMetal.label} stock batch could not be saved. Please review the rows and try again.',
          );
          _isSaving = false;
          _notifyStockChanged();
          return false;
        }

        _successMessage = buildPurchaseSuccessMessage(result, rowsToSave);
        _isSaving = false;
        _notifyStockChanged();
        return true;
      }

      final result = await DirectStockIntakeRepository(_db).save(
        metal: _selectedMetal,
        rows: rowsToSave,
        purityLabel: resolvedPurityStorageLabel,
        fallbackTouch: selectedPurityBasePercent,
        defaultHsnCode: defaultHsnCode,
      );
      _successMessage =
          '${result.itemCount} item${result.itemCount == 1 ? '' : 's'} saved in batch ${result.batchCode}.';
      _isSaving = false;
      _notifyStockChanged();
      return true;
    } catch (error) {
      _errorMessage = 'Save failed: $error';
      _isSaving = false;
      _notifyStockChanged();
      return false;
    }
  }

  void _resetAllRows() {
    _rows
      ..clear()
      ..add(_buildEmptyRow());
    _pendingFocusRowId = null;
    _activeRowId = null;
    _errorMessage = null;
    _successMessage = null;
    _step = _purityDisplay.trim().isEmpty
        ? AddStockStep.purity
        : AddStockStep.items;
    _notifyStockChanged();
  }

  void _resetForNewBatch() {
    _sessionSupplierId = null;
    _sessionSupplierName = '';
    _sameForAll = true;
    _linkedSupplier = null;
    supplierMobileCtrl.clear();
    supplierNameCtrl.clear();
    supplierRegionCtrl.clear();
    supplierPanCtrl.clear();
    supplierGstCtrl.clear();
    _gstEnabled = false;
    _purityDisplay = '';
    _isCustomPurity = false;
    _rows
      ..clear()
      ..add(_buildEmptyRow());
    _pendingFocusRowId = null;
    _activeRowId = null;
    _manualGold24kRatePer10g = null;
    gold24kManualCtrl.text =
        AddStockPurityUtils.formatRateText(_gold24kRatePer10g);
    _errorMessage = null;
    _successMessage = null;
    _step = AddStockStep.purity;
    _notifyStockChanged();
  }
}
