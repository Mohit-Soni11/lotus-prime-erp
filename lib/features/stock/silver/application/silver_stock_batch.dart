part of 'silver_stock_controller.dart';

extension _SilverStockBatch on SilverStockController {
  void _addSilverModel({bool requestFocus = false}) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final model = SilverItemModel(
      id: id,
      initialWastagePercent: 0.0,
      initialPurchaseRate: silverRatePerGram,
      initialPieces: 1,
    );
    model.setFineRoundOffEnabled(_roundOffInvoiceFine, notify: false);
    model.addListener(_publishChange);
    _silverRows.add(model);
    if (requestFocus) {
      _pendingSilverFocusId = id;
    }
    _publishChange();
  }

  void _runClearSilverFocusRequest(String id) {
    if (_pendingSilverFocusId == id) {
      _pendingSilverFocusId = null;
    }
  }

  void _runCompleteRowAndAdvanceSilver(String rowId) {
    final index = _silverRows.indexWhere((row) => row.id == rowId);
    if (index == -1) {
      return;
    }

    for (var i = index + 1; i < _silverRows.length; i++) {
      if (!_silverRows[i].hasAnyInput) {
        _pendingSilverFocusId = _silverRows[i].id;
        _publishChange();
        return;
      }
    }

    _addSilverModel(requestFocus: true);
  }

  void _runRoundOffInvoiceFine() {
    if (!canRoundOffInvoiceFine) {
      return;
    }

    _roundOffInvoiceFine = true;
    for (final row in enteredSilverRows) {
      if (row.hasAnyInput) {
        row.roundFineWeightToNearestGram();
      }
    }
    _publishChange();
  }

  void _startNewBatchIdentity({bool notify = true}) {
    _silverBatchCreatedAt = DateTime.now();
    _silverBatchCode = SilverBatchCodeGenerator.previewCode(
      _silverBatchCreatedAt,
    );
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
        _silverBatchCreatedAt,
      );
      if (nextCode.trim().isNotEmpty) {
        _silverBatchCode = nextCode;
      }
    } finally {
      _isLoadingBatchCode = false;
      _publishChange();
    }
  }

  Future<void> _ensureCurrentBatchCodeIsAvailable() async {
    final nextCode = await _batchCodeGenerator.nextAvailableCodeFor(
      _silverBatchCreatedAt,
      _silverBatchCode,
    );
    if (_silverBatchCode == nextCode) {
      return;
    }
    _silverBatchCode = nextCode;
    _publishChange();
  }

  void _clearSilverRows() {
    for (final row in _silverRows) {
      row.removeListener(_publishChange);
      row.disposeAll();
    }
    _silverRows.clear();
    _pendingSilverFocusId = null;
    _activeSilverRowId = null;
  }
}
