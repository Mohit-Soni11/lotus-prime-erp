part of '../add_stock_controller.dart';

extension _RowActions on AddStockController {
  void _addRow({bool requestFocus = false}) {
    final newRow = _buildEmptyRow();
    _rows.add(newRow);
    if (requestFocus) {
      _pendingFocusRowId = newRow.id;
    }
    _emitChange();
  }

  void _completeRowAndAdvance(String rowId) {
    final currentIndex = _rows.indexWhere((row) => row.id == rowId);
    if (currentIndex == -1) {
      return;
    }

    for (var index = currentIndex + 1; index < _rows.length; index++) {
      if (!_rows[index].hasAnyInput) {
        _pendingFocusRowId = _rows[index].id;
        _emitChange(clearMessages: false);
        return;
      }
    }

    final newRow = _buildEmptyRow();
    _rows.insert(currentIndex + 1, newRow);
    _pendingFocusRowId = newRow.id;
    _emitChange();
  }

  void _clearFocusRequest(String rowId) {
    if (_pendingFocusRowId == rowId) {
      _pendingFocusRowId = null;
    }
  }

  void _setManual24kRate(String value) {
    final normalized = value.replaceAll(',', '').trim();

    if (normalized.isEmpty) {
      _manualGold24kRatePer10g = null;
      _emitChange(clearMessages: false);
      return;
    }

    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed <= 0) {
      _manualGold24kRatePer10g = null;
      _emitChange(clearMessages: false);
      return;
    }

    _manualGold24kRatePer10g = parsed;
    _emitChange(clearMessages: false);
  }

  void _removeActiveRow() {
    if (_rows.length <= 1) {
      return;
    }

    final targetRowId =
        _activeRowId != null && _rows.any((row) => row.id == _activeRowId)
            ? _activeRowId!
            : _rows.last.id;

    removeRow(targetRowId);
  }

  void _removeRow(String rowId) {
    if (_rows.length <= 1) {
      return;
    }
    _rows.removeWhere((row) => row.id == rowId);
    if (_rows.isEmpty) {
      final fallbackRow = _buildEmptyRow();
      _rows.add(fallbackRow);
      _activeRowId = fallbackRow.id;
    } else if (_activeRowId == rowId) {
      _activeRowId = _rows.last.id;
    }
    if (_pendingFocusRowId == rowId) {
      _pendingFocusRowId = null;
    }
    _emitChange();
  }

  void _updateItemName(String rowId, String value) {
    final row = _rows.firstWhere((row) => row.id == rowId);
    row.itemName = value;
    _inferRowUnit(row);
    _emitChange();
  }

  void _updateDescription(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).description = value;
    _emitChange();
  }

  void _updateSubCategory(String rowId, StockSubCategory value) {
    final row = _rows.firstWhere((row) => row.id == rowId);
    row.subCategory = value;
    _inferRowUnit(row);
    _emitChange();
  }

  void _updateQuantityUnit(String rowId, JewelleryUnit unit) {
    final row = _rows.firstWhere((row) => row.id == rowId);
    if (row.unit == unit && row.quantityModeManuallySet) return;
    if (row.unit == unit) {
      row.quantityModeManuallySet = true;
      _emitChange();
      return;
    }
    row.quantityMode = unit.storageCode;
    row.quantityModeManuallySet = true;
    row.packetCount = unit == JewelleryUnit.packet ? row.quantity : 0;
    row.piecesPerPacket = unit == JewelleryUnit.pair
        ? 2
        : unit == JewelleryUnit.packet
            ? 0
            : 1;
    _emitChange();
  }

  void _updatePiecesPerPacket(String rowId, String value) {
    final row = _rows.firstWhere((row) => row.id == rowId);
    row.piecesPerPacket = int.tryParse(value) ?? 0;
    _emitChange();
  }

  void _inferRowUnit(StockRowEntry row) {
    if (row.quantityModeManuallySet) return;
    final unit = JewelleryUnitResolver.infer(
      itemName: row.itemName,
      category: row.subCategory.label,
    );
    if (unit == row.unit) return;
    row.quantityMode = unit.storageCode;
    row.packetCount = unit == JewelleryUnit.packet ? row.quantity : 0;
    row.piecesPerPacket = unit == JewelleryUnit.pair
        ? 2
        : unit == JewelleryUnit.packet
            ? 0
            : 1;
  }

  void _updateHuid(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).huid =
        value.trim().toUpperCase();
    _emitChange();
  }

  void _updateGrossWeight(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).grossWeight =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateStoneWeight(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).stoneWeight =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateTouchPercent(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).touchPercent =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateStoneValue(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).stoneValue =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateStoneType(String rowId, StoneType value) {
    _rows.firstWhere((row) => row.id == rowId).stoneType = value;
    _emitChange();
  }

  void _updateStoneCarats(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).stoneCarats =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateStonePieces(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).stonePieces =
        int.tryParse(value) ?? 0;
    _emitChange();
  }

  void _updatePurchaseRate(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).purchaseRate =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateMakingCharges(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).makingCharges =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateMakingType(String rowId, MakingChargesType value) {
    _rows.firstWhere((row) => row.id == rowId).makingChargesType = value;
    _emitChange();
  }

  void _updateMrp(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).mrp =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateGstRate(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).gstRate =
        double.tryParse(value) ?? 0.0;
    _emitChange();
  }

  void _updateQuantity(String rowId, String value) {
    final row = _rows.firstWhere((row) => row.id == rowId);
    row.quantity = int.tryParse(value) ?? 0;
    row.packetCount = row.unit == JewelleryUnit.packet ? row.quantity : 0;
    _emitChange();
  }

  void _updateLocation(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).location = value;
    _emitChange();
  }

  void _updateHsnCode(String rowId, String value) {
    _rows.firstWhere((row) => row.id == rowId).hsnCode = value.trim();
    _emitChange();
  }

  void _applyPresetHsn(String rowId, JewelleryHsn? hsn) {
    if (hsn == null) {
      return;
    }
    _rows.firstWhere((row) => row.id == rowId).hsnCode = hsn.code;
    _emitChange();
  }
}
