part of 'gold_stock_controller.dart';

extension _GoldStockBatch on GoldStockController {
  void _addGoldModel({bool requestFocus = false}) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final model = GoldItemModel(
      id: id,
      initialPurityLabel: '',
      initialWastagePercent: 0.0,
      initialPurchaseRate: _activeInvoiceRatePerGram,
      initialPieces: 1,
    );
    model.addListener(_publishChange);
    _goldRows.add(model);
    if (requestFocus) {
      _pendingGoldFocusId = id;
    }
    _publishChange();
  }

  void _runClearGoldFocusRequest(String id) {
    if (_pendingGoldFocusId == id) {
      _pendingGoldFocusId = null;
    }
  }

  void _handleValuationChanged() {
    _syncGstRateToRows();
    if (!_syncGoldRowRatesWithValuation()) {
      _publishChange();
    }
  }

  void _syncGstRateToRows() {
    final nextRate = valuation.configuredGstPercent;
    if (gstRate == nextRate) return;
    gstRate = nextRate;
  }

  bool _syncGoldRowRatesWithValuation() {
    final ratePerGram = valuation.ratePerGram;
    if (ratePerGram <= 0) {
      return false;
    }

    var changed = false;
    for (final row in _goldRows) {
      changed =
          row.applyPurchaseRate(ratePerGram, onlyIfEmpty: false) || changed;
    }
    return changed;
  }

  void _runCompleteRowAndAdvanceGold(String rowId) {
    final index = _goldRows.indexWhere((row) => row.id == rowId);
    if (index == -1) {
      return;
    }

    for (var i = index + 1; i < _goldRows.length; i++) {
      if (!_goldRows[i].hasAnyInput) {
        _pendingGoldFocusId = _goldRows[i].id;
        _publishChange();
        return;
      }
    }

    _addGoldModel(requestFocus: true);
  }

  void _runPrepareAdditionalItemsAfterSave() {
    _currentBatchPosted = false;
    _startNewBatchIdentity(notify: false);
    supplierInvoiceNumberCtrl.clear();
    _billPhotoPath = null;
    valuation.reset();
    _clearGoldRows();
    _addGoldModel(requestFocus: true);
    _loadGoldRateSnapshot();
    _publishChange();
  }

  void _startNewBatchIdentity({bool notify = true}) {
    _goldBatchCreatedAt = DateTime.now();
    _goldBatchCode = GoldBatchCodeGenerator.previewCode(_goldBatchCreatedAt);
    _refreshBatchCode();
    if (notify) {
      _publishChange();
    }
  }

  Future<void> _refreshBatchCode() async {
    _isLoadingBatchCode = true;
    _publishChange();
    try {
      final nextCode = await _batchCodeGenerator.nextCodeFor(
        _goldBatchCreatedAt,
      );
      if (nextCode.trim().isNotEmpty) {
        _goldBatchCode = nextCode;
      }
    } finally {
      _isLoadingBatchCode = false;
      _publishChange();
    }
  }

  Future<void> _ensureCurrentBatchCodeIsAvailable() async {
    final nextCode = await _batchCodeGenerator.nextAvailableCodeFor(
      _goldBatchCreatedAt,
      _goldBatchCode,
    );
    if (_goldBatchCode == nextCode) {
      return;
    }
    _goldBatchCode = nextCode;
    _publishChange();
  }

  void _clearGoldRows() {
    for (final row in _goldRows) {
      row.removeListener(_publishChange);
      row.disposeAll();
    }
    _goldRows.clear();
    _pendingGoldFocusId = null;
    _activeGoldRowId = null;
  }
}
