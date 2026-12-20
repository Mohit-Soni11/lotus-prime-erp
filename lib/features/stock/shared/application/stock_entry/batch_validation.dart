part of '../add_stock_controller.dart';

extension _BatchValidation on AddStockController {
  double _metalAmount(StockRowEntry row) {
    if (_selectedMetal != StockCategory.gold) {
      return row.costPrice;
    }
    if (pureGoldRatePerGram <= 0) {
      return selectedPurityRatePerGram > 0
          ? row.netWeight * selectedPurityRatePerGram
          : 0.0;
    }
    return fineWeightOf(row) * pureGoldRatePerGram;
  }

  double _labourAmount(StockRowEntry row) {
    return row.labourAmount(
      metalAmount: metalAmount(row),
      fallbackTouch: selectedPurityBasePercent,
    );
  }

  double _rowGstAmount(StockRowEntry row) {
    if (!_gstEnabled) {
      return 0.0;
    }
    final appliedRate = row.gstRate > 0 ? row.gstRate : gstRate;
    return rowSubtotal(row) * (appliedRate / 100.0);
  }

  double _effectiveRatePerGram(StockRowEntry row) {
    if (row.netWeight <= 0) {
      return 0.0;
    }
    return metalAmount(row) / row.netWeight;
  }

  String _composedPurityLabel(StockRowEntry row) {
    final shortLabel = selectedPurityShortLabel.isEmpty
        ? purityDisplay.trim()
        : selectedPurityShortLabel;
    final touch = touchOf(row);
    final touchLabel = touch == touch.roundToDouble()
        ? touch.round().toString()
        : touch.toStringAsFixed(2);

    if (shortLabel.isEmpty) {
      return '$touchLabel% Touch';
    }
    return '$shortLabel • $touchLabel% Touch';
  }

  String _resolvedPurityStorageLabel(StockRowEntry row) {
    final baseLabel = row.purityLabel.trim().isNotEmpty
        ? row.purityLabel.trim()
        : _purityDisplay.trim();
    if (baseLabel.isEmpty) {
      return '';
    }

    if (_selectedMetal != StockCategory.silver) {
      return baseLabel;
    }

    final touch = row.resolveTouch(selectedPurityBasePercent);
    if (AddStockRowValidator.purityMatchesTouch(
      purityLabel: baseLabel,
      touch: touch,
    )) {
      return baseLabel;
    }

    final touchLabel = touch == touch.roundToDouble()
        ? touch.round().toString()
        : touch.toStringAsFixed(2);
    return '$baseLabel • $touchLabel% Touch';
  }

  String? _validateRow(StockRowEntry row) {
    return AddStockRowValidator.validate(
      row: row,
      selectedMetal: _selectedMetal,
      selectedPurityBasePercent: selectedPurityBasePercent,
      purityDisplay: _purityDisplay,
    );
  }

  Future<String?> _validateBeforeSave() async {
    return AddStockSaveGuard.validateBeforeSave(
      db: _db,
      canProceedFromPurity: canProceedFromPurity,
      rowsToSave: enteredRows,
      selectedMetal: _selectedMetal,
      hasSessionSupplier: _sessionSupplierId != null,
      hasActiveRateSnapshot: hasActiveRateSnapshot,
      validateRow: validateRow,
      validateCustomBatch: validateCustomBatch,
    );
  }

  String _purchaseSaveFailureMessage(String fallback) {
    final detail = _purchaseRepo.lastErrorMessage?.trim();
    if (detail == null || detail.isEmpty) {
      return fallback;
    }
    return '$fallback Detail: $detail';
  }
}
