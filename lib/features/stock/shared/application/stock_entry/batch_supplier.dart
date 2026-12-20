part of '../add_stock_controller.dart';

extension _BatchSupplier on AddStockController {
  void _setSessionSupplier(SupplierListItemModel? supplier) {
    _sessionSupplierId = supplier?.id;
    _sessionSupplierName = supplier?.displayName ?? '';
    _isApplyingSupplierProfile = true;
    supplierNameCtrl.text = _sessionSupplierName;
    supplierMobileCtrl.text = supplier?.mobile ?? '';
    supplierGstCtrl.text = supplier?.gstNumber ?? '';
    _isApplyingSupplierProfile = false;

    if (_sameForAll) {
      for (final row in _rows) {
        row.supplierId = _sessionSupplierId;
        row.supplierName = _sessionSupplierName;
      }
    }

    if (supplier == null) {
      _linkedSupplier = null;
      supplierRegionCtrl.clear();
      supplierPanCtrl.clear();
      _emitChange();
      return;
    }

    _emitChange();
    _hydrateSelectedSupplier(supplier.id);
  }

  Future<void> _hydrateSelectedSupplier(int supplierId) async {
    final fullSupplier = await _supplierRepo.getById(supplierId);
    if (_sessionSupplierId != supplierId) {
      return;
    }

    _linkedSupplier = fullSupplier;
    if (fullSupplier != null) {
      _isApplyingSupplierProfile = true;
      supplierNameCtrl.text = fullSupplier.businessName;
      supplierMobileCtrl.text = fullSupplier.mobile;
      supplierRegionCtrl.text = fullSupplier.state ?? '';
      supplierPanCtrl.text = fullSupplier.panNumber ?? '';
      supplierGstCtrl.text = fullSupplier.gstNumber ?? '';
      _isApplyingSupplierProfile = false;
      _sessionSupplierName = fullSupplier.businessName;
      _applyBatchSupplierToRows();
    }
    _notifyStockChanged();
  }

  void _setSessionSupplierText(String value) {
    _sessionSupplierId = null;
    _sessionSupplierName = value.trimLeft();
    if (supplierNameCtrl.text != value) {
      supplierNameCtrl.text = value;
    }
    _linkedSupplier = null;
    supplierRegionCtrl.clear();
    supplierPanCtrl.clear();
    supplierGstCtrl.clear();
    _applyBatchSupplierToRows();
    _emitChange();
  }

  void _updateSupplierMobileText(String value) {
    if (_linkedSupplier != null && value.trim() != _linkedSupplier!.mobile) {
      _sessionSupplierId = null;
      _linkedSupplier = null;
      supplierRegionCtrl.clear();
      supplierPanCtrl.clear();
      supplierGstCtrl.clear();
      _applyBatchSupplierToRows();
    }
    _emitChange();
  }

  void _clearSessionSupplier({bool clearFields = true}) {
    _sessionSupplierId = null;
    _sessionSupplierName = '';
    _linkedSupplier = null;
    if (clearFields) {
      supplierMobileCtrl.clear();
      supplierNameCtrl.clear();
      supplierRegionCtrl.clear();
      supplierPanCtrl.clear();
      supplierGstCtrl.clear();
    }
    _applyBatchSupplierToRows();
    _emitChange();
  }

  void _applyBatchSupplierToRows() {
    if (!_sameForAll) {
      return;
    }
    for (final row in _rows) {
      row.supplierId = _sessionSupplierId;
      row.supplierName = _sessionSupplierName;
    }
  }

  void _setSameForAll(bool value) {
    _sameForAll = value;
    if (value) {
      _applyBatchSupplierToRows();
    }
    _emitChange();
  }

  void _setRowSupplier(String rowId, SupplierListItemModel? supplier) {
    final row = _rows.firstWhere((entry) => entry.id == rowId);
    row.supplierId = supplier?.id;
    row.supplierName = supplier?.displayName ?? '';
    _emitChange();
  }

  void _setRowSupplierText(String rowId, String value) {
    final row = _rows.firstWhere((entry) => entry.id == rowId);
    row.supplierId = null;
    row.supplierName = value.trimLeft();
    _emitChange();
  }
}
