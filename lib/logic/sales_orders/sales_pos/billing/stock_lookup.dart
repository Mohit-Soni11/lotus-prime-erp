part of '../pos_billing_controller.dart';

extension _StockLookup on PosBillingController {
  Future<void> _searchDescriptions(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) async {
    _descSearchTimer?.cancel();
    if (_isApplyingStockSuggestion) {
      return;
    }
    final term = query.toLowerCase().trim();
    void refreshSilverRate() {
      if (_isDisposed ||
          billingMode != BillingMode.retail ||
          metal != MetalType.silver ||
          rowIndex < 0 ||
          rowIndex >= saleItems.length) {
        return;
      }
      final item = saleItems[rowIndex];
      if (item.metal == metal &&
          item.purityCtrl.text.trim().isEmpty &&
          !item.hasLinkedStock &&
          item.descCtrl.text == query) {
        unawaited(applySaleItemMasterRate(item));
      }
    }

    if (term.isEmpty) {
      refreshSilverRate();
      _descriptionSuggestions = [];
      _descSuggestionRowIndex = -1;
      notifyListeners();
      return;
    }
    _descSearchTimer = Timer(const Duration(milliseconds: 220), () async {
      try {
        refreshSilverRate();
        _descriptionSuggestions = await _stockLookupRepo.searchByDescription(
          query: term,
          metal: metal,
          purityLabel: purityLabel,
        );
        if (_isDisposed) return;
        _descSuggestionRowIndex = rowIndex;
      } catch (_) {
        _descriptionSuggestions = [];
        _descSuggestionRowIndex = -1;
      }
      notifyListeners();
    });
  }

  Future<void> _searchHuids(
    String query,
    int rowIndex,
    MetalType metal,
    String purityLabel,
  ) async {
    _huidSearchTimer?.cancel();
    if (_isApplyingStockSuggestion) {
      return;
    }
    final term = query.toLowerCase().trim();
    if (term.isEmpty) {
      _huidSuggestions = [];
      _huidSuggestionRowIndex = -1;
      notifyListeners();
      return;
    }
    _huidSearchTimer = Timer(const Duration(milliseconds: 120), () async {
      try {
        _huidSuggestions = await _stockLookupRepo.searchByHuid(
          query: term,
          metal: metal,
          purityLabel: purityLabel,
        );
        if (_isDisposed) return;
        _huidSuggestionRowIndex = rowIndex;
      } catch (_) {
        _huidSuggestions = [];
        _huidSuggestionRowIndex = -1;
      }
      notifyListeners();
    });
  }

  List<PosStockLookupModel> _getDescSuggestionsForRow(int rowIndex) {
    if (_descSuggestionRowIndex == rowIndex) return _descriptionSuggestions;
    return const [];
  }

  List<PosStockLookupModel> _getHuidSuggestionsForRow(int rowIndex) {
    if (_huidSuggestionRowIndex == rowIndex) return _huidSuggestions;
    return const [];
  }

  void _clearDescriptionSuggestions() {
    _descSearchTimer?.cancel();
    _descriptionSuggestions = [];
    _descSuggestionRowIndex = -1;
    notifyListeners();
  }

  void _clearHuidSuggestions() {
    _huidSearchTimer?.cancel();
    _huidSuggestions = [];
    _huidSuggestionRowIndex = -1;
    notifyListeners();
  }

  void _clearAllStockSuggestions() {
    _descSearchTimer?.cancel();
    _huidSearchTimer?.cancel();
    _descriptionSuggestions = [];
    _huidSuggestions = [];
    _descSuggestionRowIndex = -1;
    _huidSuggestionRowIndex = -1;
    notifyListeners();
  }

  Future<void> _tryAutofillByHuid(int rowIndex) async {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }

    final item = saleItems[rowIndex];
    final query = item.primaryHuidText;
    if (query.isEmpty) {
      return;
    }

    final match = await _stockLookupRepo.findExactByHuid(
      query: query,
      metal: item.metal,
      purityLabel: item.purityCtrl.text,
    );
    if (_isDisposed || match == null) {
      return;
    }

    applyStockSuggestionToRow(
      rowIndex: rowIndex,
      suggestion: match,
    );
  }

  Future<void> _resolvePendingHuidStockSelections() async {
    for (var rowIndex = 0; rowIndex < saleItems.length; rowIndex++) {
      final item = saleItems[rowIndex];
      if (item.hasLinkedStock) {
        continue;
      }

      final query = item.primaryHuidText;
      if (query.isEmpty) {
        continue;
      }

      final match = await _stockLookupRepo.findExactByHuid(
        query: query,
        metal: item.metal,
        purityLabel: item.purityCtrl.text,
      );
      if (_isDisposed || match == null) {
        continue;
      }

      applyStockSuggestionToRow(
        rowIndex: rowIndex,
        suggestion: match,
      );
    }
  }

  void _applyStockSuggestionToRow({
    required int rowIndex,
    required PosStockLookupModel suggestion,
  }) {
    if (rowIndex < 0 || rowIndex >= saleItems.length) {
      return;
    }

    final item = saleItems[rowIndex];
    clearAllStockSuggestions();
    _isApplyingStockSuggestion = true;
    try {
      item.updateMetal(suggestion.metal);
      item.setStoredUnitProfile(_unitProfileForStockSuggestion(suggestion));
      item.setInvoiceUnitLabel(null);
      item.descCtrl.text = suggestion.itemName.trim().isEmpty
          ? suggestion.sku
          : suggestion.itemName;
      item.pcsCtrl.text = item.unitProfile.defaultPieceCount.toString();
      item.purityCtrl.text = _displayPurityForSuggestion(suggestion);
      item.clearMasterRateIfOwned();
      if (billingMode == BillingMode.retail &&
          suggestion.metal == MetalType.silver) {
        item.rateCtrl.clear();
      }
      item.resetMakingForSale(
          isWholesale: billingMode == BillingMode.wholesale);
      final shouldAutofillWeight =
          _shouldAutofillWeightForStockSuggestion(suggestion);
      item.applyStockReferenceSnapshot(
        huids: suggestion.huids.isNotEmpty
            ? suggestion.huids
            : [suggestion.huid?.trim() ?? ''],
        grossWeight: shouldAutofillWeight ? suggestion.grossWeight : 0,
        lessWeight: shouldAutofillWeight ? suggestion.lessWeight : 0,
        stockItemId: suggestion.stockItemId,
        stockUnitId: suggestion.stockUnitId,
        stockUnitCost: suggestion.unitCost,
        sku: suggestion.sku,
        category: suggestion.categoryLabel,
      );
      activeRowIndex = rowIndex;
    } finally {
      _isApplyingStockSuggestion = false;
    }
    clearAllStockSuggestions();
    unawaited(applySaleItemMasterRate(item, force: true));
  }

  bool _shouldAutofillWeightForStockSuggestion(
    PosStockLookupModel suggestion,
  ) {
    final unitLabel = suggestion.quantityUnitLabel.trim().toLowerCase();
    return unitLabel != 'packet' &&
        unitLabel != 'pack' &&
        unitLabel != 'lot' &&
        unitLabel != 'bulk';
  }

  PosItemUnitProfile _unitProfileForStockSuggestion(
    PosStockLookupModel suggestion,
  ) {
    return switch (suggestion.quantityUnitLabel.trim().toLowerCase()) {
      'pair' => PosItemUnitProfile.pair,
      'set' => PosItemUnitProfile.set,
      'packet' || 'pack' => PosItemUnitProfile.packet,
      'lot' || 'bulk' => PosItemUnitProfile.lot,
      _ => PosItemUnitProfile.pieces,
    };
  }

  String _displayPurityForSuggestion(PosStockLookupModel suggestion) {
    if (billingMode == BillingMode.retail &&
        suggestion.metal == MetalType.silver) {
      return '';
    }
    final raw = suggestion.purity.trim().toUpperCase();
    return switch (raw.replaceAll(' ', '')) {
      '75' ||
      '75.0' ||
      '75.00' =>
        suggestion.metal == MetalType.silver ? '750' : '18KT',
      '70' ||
      '70.0' ||
      '70.00' =>
        suggestion.metal == MetalType.silver ? '700' : raw,
      '91.67' || '91.6' || '91.60' => '22KT',
      '99.9' ||
      '99.90' ||
      '999' =>
        suggestion.metal == MetalType.silver ? '999' : '24KT',
      '92.5' || '92.50' => '925',
      '80' || '80.0' || '80.00' => '800',
      _ => raw,
    };
  }
}
