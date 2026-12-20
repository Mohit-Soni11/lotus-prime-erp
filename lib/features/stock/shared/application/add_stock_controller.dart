import 'package:flutter/material.dart';
import 'package:lotus_erp/core/domain/units/jewellery_unit_resolver.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_models.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_purity_utils.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_row_validator.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_save_guard.dart';
import 'package:lotus_erp/features/stock/shared/data/repositories/direct_stock_intake_repository.dart';
import 'package:lotus_erp/models/setting/metal_rate/metal_rate_model.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_model.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';
import 'package:lotus_erp/repositories/setting/metal_rate/metal_rate_repository.dart';
import 'package:lotus_erp/repositories/supplier/supplier_repository.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_theme.dart';

export 'package:lotus_erp/features/stock/shared/application/add_stock_models.dart';
part 'stock_entry/batch_defaults.dart';
part 'stock_entry/batch_supplier.dart';
part 'stock_entry/row_actions.dart';
part 'stock_entry/batch_validation.dart';
part 'stock_entry/batch_save.dart';
part 'stock_entry/metal_defaults.dart';

class AddStockController extends ChangeNotifier {
  void _notifyStockChanged() => notifyListeners();
  final AppDatabase _db = AppDatabase();
  late final SupplierRepository _supplierRepo;
  late final PurchaseEntryRepository _purchaseRepo;

  AddStockController({required StockCategory initialMetal}) {
    _supplierRepo = SupplierRepository(_db);
    _purchaseRepo = PurchaseEntryRepository(db: _db);
    _selectedMetal = initialMetal;
    _rows.add(_buildEmptyRow());
    _loadSuppliers();
    _loadPurityStockSummary();
    if (_selectedMetal == StockCategory.gold) {
      _loadGoldRateSnapshot();
    }
  }

  AddStockStep _step = AddStockStep.purity;
  AddStockStep get step => _step;

  late final StockCategory _selectedMetal;
  StockCategory get selectedMetal => _selectedMetal;

  String _purityDisplay = '';
  String get purityDisplay => _purityDisplay;

  bool _isCustomPurity = false;
  bool get isCustomPurity => _isCustomPurity;

  bool get canProceedFromPurity => _purityDisplay.trim().isNotEmpty;

  List<String> get purityOptions => _selectedMetal._purityOptions;
  String get defaultHsnCode => _selectedMetal._defaultHsnCode;
  String get batchCode {
    final now = DateTime.now();
    final prefix = _selectedMetal.label.length >= 3
        ? _selectedMetal.label.substring(0, 3).toUpperCase()
        : _selectedMetal.label.toUpperCase();
    return '$prefix-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  }

  final List<StockRowEntry> _rows = [];
  List<StockRowEntry> get rows => List.unmodifiable(_rows);
  List<StockRowEntry> get enteredRows =>
      _rows.where((row) => row.hasAnyInput).toList(growable: false);
  int get rowCount => _rows.length;
  int get enteredRowCount => enteredRows.length;

  List<SupplierListItemModel> _suppliers = [];
  List<SupplierListItemModel> get suppliers => _suppliers;

  int? _sessionSupplierId;
  String _sessionSupplierName = '';
  bool _sameForAll = true;
  SupplierModel? _linkedSupplier;
  bool _isApplyingSupplierProfile = false;

  final TextEditingController supplierMobileCtrl = TextEditingController();
  final TextEditingController supplierNameCtrl = TextEditingController();
  final TextEditingController supplierRegionCtrl = TextEditingController();
  final TextEditingController supplierPanCtrl = TextEditingController();
  final TextEditingController supplierGstCtrl = TextEditingController();
  final TextEditingController gold24kManualCtrl = TextEditingController();

  String get sessionSupplierName => _sessionSupplierName;
  int? get sessionSupplierId => _sessionSupplierId;
  bool get sameForAll => _sameForAll;
  SupplierModel? get linkedSupplier => _linkedSupplier;
  bool get hasLinkedSupplier => _sessionSupplierId != null;
  bool get isApplyingSupplierProfile => _isApplyingSupplierProfile;
  String get supplierDisplayName =>
      _linkedSupplier?.businessName.isNotEmpty == true
          ? _linkedSupplier!.businessName
          : _sessionSupplierName;

  bool _gstEnabled = false;
  bool get gstEnabled => _gstEnabled;
  double gstRate = 3.0;

  double _gold24kRatePer10g = 0.0;
  double _gold22kRatePer10g = 0.0;
  double _gold18kRatePer10g = 0.0;
  double _gold14kRatePer10g = 0.0;
  double _gold9kRatePer10g = 0.0;
  double? _manualGold24kRatePer10g;
  DateTime? _goldRateDate;
  bool _isLoadingGoldRates = false;
  Map<String, double> _goldRateByPurityPer10g = {};

  bool get isLoadingGoldRates => _isLoadingGoldRates;
  DateTime? get goldRateDate => _goldRateDate;
  double get gold24kRatePer10g => _gold24kRatePer10g;
  double get gold22kRatePer10g => _gold22kRatePer10g;
  double get gold18kRatePer10g => _gold18kRatePer10g;
  double get gold14kRatePer10g => _gold14kRatePer10g;
  double get gold9kRatePer10g => _gold9kRatePer10g;

  String get selectedPurityShortLabel =>
      AddStockPurityUtils.shortPurityLabel(_purityDisplay);

  double get selectedPurityBasePercent =>
      AddStockPurityUtils.resolvePurityPercent(_purityDisplay);

  double get effectiveGold24kRatePer10g {
    if (_selectedMetal != StockCategory.gold) {
      return 0.0;
    }

    if (_manualGold24kRatePer10g != null && _manualGold24kRatePer10g! > 0) {
      return _manualGold24kRatePer10g!;
    }

    return _gold24kRatePer10g;
  }

  double get selectedPurityRatePer10g {
    if (_selectedMetal != StockCategory.gold) {
      return 0.0;
    }

    final masterRate = _goldRateByPurityPer10g[selectedPurityShortLabel] ?? 0.0;
    if (masterRate > 0) {
      return masterRate;
    }

    final basePercent = selectedPurityBasePercent;
    final pureRate = effectiveGold24kRatePer10g;
    if (basePercent <= 0 || pureRate <= 0) {
      return 0.0;
    }

    return pureRate * (basePercent / 100.0);
  }

  double get pureGoldRatePerGram =>
      effectiveGold24kRatePer10g > 0 ? effectiveGold24kRatePer10g / 10.0 : 0.0;

  double get selectedPurityRatePerGram =>
      selectedPurityRatePer10g > 0 ? selectedPurityRatePer10g / 10.0 : 0.0;

  bool get hasActiveRateSnapshot => selectedPurityRatePer10g > 0;

  String? _pendingFocusRowId;
  String? _activeRowId;

  int get totalQuantity =>
      enteredRows.fold<int>(0, (sum, row) => sum + row.quantity);

  double get totalGrossWeight => enteredRows.fold<double>(
        0,
        (sum, row) => sum + (row.grossWeight * row.quantity),
      );

  double get totalNetWeight => enteredRows.fold<double>(
        0,
        (sum, row) => sum + (row.netWeight * row.quantity),
      );

  double get totalEstimatedCost =>
      enteredRows.fold<double>(0, (sum, row) => sum + row.totalCostValue);

  double get totalEstimatedSelling =>
      enteredRows.fold<double>(0, (sum, row) => sum + row.totalSellingValue);

  double get totalFineGold =>
      enteredRows.fold<double>(0, (sum, row) => sum + fineWeightOf(row));

  double get totalTaxableAmount =>
      enteredRows.fold<double>(0, (sum, row) => sum + rowSubtotal(row));

  double get totalGstAmount => _gstEnabled
      ? enteredRows.fold<double>(0, (sum, row) => sum + rowGstAmount(row))
      : 0.0;

  double get cgstAmount => totalGstAmount / 2.0;
  double get sgstAmount => totalGstAmount / 2.0;
  double get totalBatchAmount => totalTaxableAmount + totalGstAmount;

  int get rowsWithErrorsCount =>
      enteredRows.where((row) => validateRow(row) != null).length;

  bool get hasAnyInput {
    return _purityDisplay.trim().isNotEmpty ||
        _sessionSupplierName.trim().isNotEmpty ||
        supplierMobileCtrl.text.trim().isNotEmpty ||
        enteredRows.isNotEmpty;
  }

  bool get isValid =>
      canProceedFromPurity &&
      enteredRows.isNotEmpty &&
      enteredRows.every((row) => validateRow(row) == null);

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _successMessage;
  String? get successMessage => _successMessage;

  Map<String, double> _purityStockSummary = {};
  Map<String, double> get purityStockSummary =>
      Map.unmodifiable(_purityStockSummary);

  bool _isLoadingStockSummary = false;
  bool get isLoadingStockSummary => _isLoadingStockSummary;

  Future<void> _loadSuppliers() async {
    await reloadSuppliers();
  }

  Future<void> reloadSuppliers() => _reloadSuppliers();

  void nextStep() {
    if (!canProceedFromPurity) {
      _errorMessage = AddStockStrings.errPurityRequired;
      notifyListeners();
      return;
    }
    if (_step == AddStockStep.purity) {
      _step = AddStockStep.items;
      _emitChange(clearMessages: false);
    }
  }

  void prevStep() {
    if (_step == AddStockStep.items) {
      _step = AddStockStep.purity;
      _emitChange(clearMessages: false);
    }
  }

  void setPurity(String option) {
    final previousBase = selectedPurityBasePercent;
    _isCustomPurity = option == 'Custom';
    _purityDisplay = _isCustomPurity ? '' : option;
    _syncGoldRowDefaults(previousBase);
    _emitChange();
  }

  void setCustomPurity(String value) {
    final previousBase = selectedPurityBasePercent;
    _purityDisplay = value.trim();
    _syncGoldRowDefaults(previousBase);
    _emitChange();
  }

  void _syncGoldRowDefaults(double previousBaseTouch) {
    if (_selectedMetal != StockCategory.gold) {
      return;
    }

    final newBaseTouch = selectedPurityBasePercent;
    for (final row in _rows) {
      if (!row.hasAnyInput ||
          row.touchPercent == 0 ||
          AddStockPurityUtils.near(row.touchPercent, previousBaseTouch)) {
        row.touchPercent = newBaseTouch;
      }
      row.gstRate = _gstEnabled ? gstRate : 0.0;
    }
  }

  void setSessionSupplier(SupplierListItemModel? supplier) =>
      _setSessionSupplier(supplier);

  void setSessionSupplierText(String value) => _setSessionSupplierText(value);

  void updateSupplierMobileText(String value) =>
      _updateSupplierMobileText(value);

  void clearSessionSupplier({bool clearFields = true}) =>
      _clearSessionSupplier(clearFields: clearFields);

  void setSameForAll(bool value) => _setSameForAll(value);

  void setRowSupplier(String rowId, SupplierListItemModel? supplier) =>
      _setRowSupplier(rowId, supplier);

  void setRowSupplierText(String rowId, String value) =>
      _setRowSupplierText(rowId, value);

  void toggleGst(bool value) {
    _gstEnabled = value;
    for (final row in _rows) {
      row.gstRate = value ? gstRate : 0.0;
    }
    _emitChange(clearMessages: false);
  }

  void addRow({bool requestFocus = false}) =>
      _addRow(requestFocus: requestFocus);

  void completeRowAndAdvance(String rowId) => _completeRowAndAdvance(rowId);

  bool shouldRequestFocus(String rowId) => _pendingFocusRowId == rowId;

  void clearFocusRequest(String rowId) => _clearFocusRequest(rowId);

  void setManual24kRate(String value) => _setManual24kRate(value);

  void setActiveRow(String rowId) {
    _activeRowId = rowId;
  }

  void removeActiveRow() => _removeActiveRow();

  void removeRow(String rowId) => _removeRow(rowId);

  void updateItemName(String rowId, String value) =>
      _updateItemName(rowId, value);

  void updateDescription(String rowId, String value) =>
      _updateDescription(rowId, value);

  void updateSubCategory(String rowId, StockSubCategory value) =>
      _updateSubCategory(rowId, value);

  void updateQuantityUnit(String rowId, JewelleryUnit unit) =>
      _updateQuantityUnit(rowId, unit);

  void updatePiecesPerPacket(String rowId, String value) =>
      _updatePiecesPerPacket(rowId, value);

  void updateHuid(String rowId, String value) => _updateHuid(rowId, value);

  void updateGrossWeight(String rowId, String value) =>
      _updateGrossWeight(rowId, value);

  void updateStoneWeight(String rowId, String value) =>
      _updateStoneWeight(rowId, value);

  void updateLessWeight(String rowId, String value) {
    updateStoneWeight(rowId, value);
  }

  void updateTouchPercent(String rowId, String value) =>
      _updateTouchPercent(rowId, value);

  void updateStoneValue(String rowId, String value) =>
      _updateStoneValue(rowId, value);

  void updateStoneType(String rowId, StoneType value) =>
      _updateStoneType(rowId, value);

  void updateStoneCarats(String rowId, String value) =>
      _updateStoneCarats(rowId, value);

  void updateStonePieces(String rowId, String value) =>
      _updateStonePieces(rowId, value);

  void updatePurchaseRate(String rowId, String value) =>
      _updatePurchaseRate(rowId, value);

  void updateMakingCharges(String rowId, String value) =>
      _updateMakingCharges(rowId, value);

  void updateMakingType(String rowId, MakingChargesType value) =>
      _updateMakingType(rowId, value);

  void updateMrp(String rowId, String value) => _updateMrp(rowId, value);

  void updateGstRate(String rowId, String value) =>
      _updateGstRate(rowId, value);

  void updateQuantity(String rowId, String value) =>
      _updateQuantity(rowId, value);

  void updateLocation(String rowId, String value) =>
      _updateLocation(rowId, value);

  void updateHsnCode(String rowId, String value) =>
      _updateHsnCode(rowId, value);

  void applyPresetHsn(String rowId, JewelleryHsn? hsn) =>
      _applyPresetHsn(rowId, hsn);

  double touchOf(StockRowEntry row) =>
      row.resolveTouch(selectedPurityBasePercent);

  double fineWeightOf(StockRowEntry row) =>
      row.fineWeight(selectedPurityBasePercent);

  double metalAmount(StockRowEntry row) => _metalAmount(row);

  double labourAmount(StockRowEntry row) => _labourAmount(row);

  double rowSubtotal(StockRowEntry row) => metalAmount(row) + labourAmount(row);

  double rowGstAmount(StockRowEntry row) => _rowGstAmount(row);

  double rowTotalAmount(StockRowEntry row) =>
      rowSubtotal(row) + rowGstAmount(row);

  double effectiveRatePerGram(StockRowEntry row) => _effectiveRatePerGram(row);

  String composedPurityLabel(StockRowEntry row) => _composedPurityLabel(row);

  String resolvedPurityStorageLabel(StockRowEntry row) =>
      _resolvedPurityStorageLabel(row);

  String? validateRow(StockRowEntry row) => _validateRow(row);

  @protected
  Future<String?> validateCustomBatch(List<StockRowEntry> rowsToSave) async {
    return null;
  }

  @protected
  Future<int> getNextPurchaseSequence() => _purchaseRepo.getNextSequence();

  @protected
  Future<PurchaseVoucherDraft?> buildPurchaseVoucherDraft(
    List<StockRowEntry> rowsToSave,
  ) async {
    return null;
  }

  @protected
  String buildPurchaseSuccessMessage(
    PurchaseSaveResult result,
    List<StockRowEntry> rowsToSave,
  ) {
    return '${rowsToSave.length} ${_selectedMetal.label} item${rowsToSave.length > 1 ? 's' : ''} saved under voucher ${result.voucherNo}.';
  }

  Future<bool> saveAll() => _saveAll();

  void resetAllRows() => _resetAllRows();

  void resetForNewBatch() => _resetForNewBatch();

  @override
  void dispose() {
    supplierMobileCtrl.dispose();
    supplierNameCtrl.dispose();
    supplierRegionCtrl.dispose();
    supplierPanCtrl.dispose();
    supplierGstCtrl.dispose();
    gold24kManualCtrl.dispose();
    super.dispose();
  }
}
