import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_batch_code_generator.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_controller.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_invoice_summary_logic.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_intake_valuation_controller.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_supplier_invoice_policy.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_batch_posting_guard.dart';
import 'package:lotus_erp/features/stock/shared/application/supplier_bill_attachment_service.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/models/purchase/purchase_voucher_origin.dart';
import 'package:lotus_erp/models/setting/metal_rate/metal_rate_model.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';
import 'package:lotus_erp/repositories/setting/metal_rate/metal_rate_repository.dart';

import 'package:lotus_erp/features/stock/silver/domain/models/silver_item_model.dart';
part 'silver_stock_voucher.dart';
part 'silver_stock_batch.dart';
part 'silver_stock_rates.dart';

enum SilverIntakeMode { singleGrade, mixedInvoice }

class SilverStockController extends AddStockController {
  void _publishChange() => notifyListeners();

  String _silverBatchCode = '';
  DateTime _silverBatchCreatedAt = DateTime.now();
  final AppDatabase _rateDb = AppDatabase();
  late final SilverBatchCodeGenerator _batchCodeGenerator =
      SilverBatchCodeGenerator(_rateDb);
  late final SilverSupplierInvoicePolicy _supplierInvoicePolicy =
      SilverSupplierInvoicePolicy(_rateDb);

  final StockIntakeValuationController valuation =
      StockIntakeValuationController(gramsPerRate: 1000);

  final TextEditingController supplierInvoiceNumberCtrl =
      TextEditingController();

  final List<SilverItemModel> _silverRows = [];

  String? _pendingSilverFocusId;
  String? _activeSilverRowId;
  String? _billPhotoPath;
  bool _isPickingBillPhoto = false;
  double _silverRatePerKg = 0.0;
  DateTime? _silverRateDate;
  bool _isLoadingSilverRate = false;
  bool _roundOffInvoiceFine = false;
  bool _isLoadingBatchCode = false;
  bool _currentBatchPosted = false;
  SilverIntakeMode _intakeMode = SilverIntakeMode.singleGrade;

  SilverStockController() : super(initialMetal: StockCategory.silver) {
    valuation.addListener(_syncPurchaseValuationRateToRows);
    _startNewBatchIdentity(notify: false);
    _loadSilverRateSnapshot();
  }

  @override
  String get batchCode => _silverBatchCode;

  DateTime get batchCreatedAt => _silverBatchCreatedAt;
  bool get isLoadingBatchCode => _isLoadingBatchCode;
  bool get isCurrentBatchPosted => _currentBatchPosted;
  SilverIntakeMode get intakeMode => _intakeMode;
  bool get isMixedInvoiceMode => _intakeMode == SilverIntakeMode.mixedInvoice;
  String get intakeModeTitle =>
      isMixedInvoiceMode ? 'Mixed Silver Supplier Invoice' : purityDisplay;

  List<SilverItemModel> get silverRows => List.unmodifiable(_silverRows);

  List<SilverItemModel> get enteredSilverRows =>
      _silverRows.where((row) => row.hasAnyInput).toList(growable: false);

  String? get billPhotoPath => _billPhotoPath;
  String get billPhotoName =>
      SupplierBillAttachmentService.fileName(_billPhotoPath);
  bool get hasBillPhoto => _billPhotoPath != null && _billPhotoPath!.isNotEmpty;
  bool get isPickingBillPhoto => _isPickingBillPhoto;

  bool get isLoadingSilverRate => _isLoadingSilverRate;
  DateTime? get silverRateDate => _silverRateDate;
  double get silverRatePerKg => _silverRatePerKg;
  double get silverRatePerGram =>
      _silverRatePerKg > 0 ? _silverRatePerKg / 1000.0 : 0.0;
  bool get hasSilverRateSnapshot => silverRatePerGram > 0;
  double get totalFineWeight =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.fineWeight);

  double get totalActualFineWeight =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.actualFineWeight);

  double get totalValuationFineWeight =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.valuationFineWeight);
  double get totalMakingAmount =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.makingAmount);
  bool get canRoundOffInvoiceFine =>
      enteredSilverRows.any((row) => row.hasFractionalFineWeight);

  StockIntakeValuationSnapshot get valuationSnapshot {
    valuation.updateTotals(
      fineWeight: totalValuationFineWeight,
      makingAmount: totalMakingAmount,
      notify: false,
    );
    valuation.setGstEnabled(gstEnabled, notify: false);
    return StockIntakeValuationSnapshot.fromController(valuation);
  }

  @override
  void setPurity(String option) {
    _intakeMode = SilverIntakeMode.singleGrade;
    super.setPurity(option);
    _loadSilverRateSnapshot();
  }

  @override
  void setCustomPurity(String value) {
    _intakeMode = SilverIntakeMode.singleGrade;
    super.setCustomPurity(value);
    _loadSilverRateSnapshot();
  }

  void startMixedSupplierInvoice() {
    _intakeMode = SilverIntakeMode.mixedInvoice;
    super.setCustomPurity('Mixed Silver Supplier Invoice');
    _loadSilverRateSnapshot();
  }

  SilverInvoiceSummaryData get invoiceSummary =>
      SilverInvoiceSummaryData.fromController(this);

  @override
  int get totalQuantity =>
      enteredSilverRows.fold(0, (sum, row) => sum + row.pieces);

  String get silverRateDisplay {
    if (_isLoadingSilverRate) {
      return 'Loading rate...';
    }
    if (!hasSilverRateSnapshot) {
      return 'Rate missing';
    }
    return 'Rs ${silverRatePerGram.toStringAsFixed(2)}/g';
  }

  Future<void> pickBillPhoto() async {
    if (_isPickingBillPhoto) {
      return;
    }

    _isPickingBillPhoto = true;
    notifyListeners();

    try {
      final copiedPath = await SupplierBillAttachmentService.pickAndCopy(
        batchCode: batchCode,
        mode: SupplierBillAttachmentMode.imageOnly,
      );
      if (copiedPath != null) {
        _billPhotoPath = copiedPath;
      }
    } finally {
      _isPickingBillPhoto = false;
      notifyListeners();
    }
  }

  void clearBillPhoto() {
    _billPhotoPath = null;
    notifyListeners();
  }

  @override
  List<StockRowEntry> get enteredRows {
    final supplierId = linkedSupplier?.id;
    final supplierName = supplierDisplayName;

    return enteredSilverRows.map((rowModel) {
      final stockUnits =
          rowModel.enteredQuantity > 0 ? rowModel.enteredQuantity : 1;
      final lotDivisor = stockUnits;
      final huids =
          rowModel.huidTrackingEnabled ? rowModel.huidValues : <String>[];
      final row = StockRowEntry(id: rowModel.id, hsnCode: defaultHsnCode);
      row.itemName = rowModel.itemName;
      row.description = rowModel.categoryLabel;
      row.companyLabel = rowModel.companyLabel.isEmpty
          ? 'Local / Unbranded'
          : rowModel.companyLabel;
      row.segmentLabel = rowModel.segmentLabel;
      row.subCategory = _mapSilverSubCategory(rowModel.categoryLabel);
      row.subCategoryLabel = rowModel.categoryLabel;
      row.huids = huids;
      row.huid = huids.isEmpty ? '' : huids.first;
      row.grossWeight = rowModel.grossWeight;
      row.stoneWeight = rowModel.lessWeight;
      row.touchPercent = rowModel.basePurityPercent;
      row.wastagePercent = rowModel.wastagePercent;
      row.wastageFineWeight =
          rowModel.valuationFineWeight - rowModel.actualFineWeight;
      row.valuationFineWeight = rowModel.valuationFineWeight;
      row.purityLabel = rowModel.purityLabel;
      row.purchaseRate = rowModel.purchaseRate;
      row.purchasePriceOverride = rowModel.totalAmount / lotDivisor;
      row.makingCharges = switch (rowModel.makingChargesType) {
        MakingChargesType.flat => rowModel.makingValue / lotDivisor,
        MakingChargesType.perGram ||
        MakingChargesType.percent =>
          rowModel.makingValue,
      };
      row.makingChargesType = rowModel.makingChargesType;
      row.gstRate = gstEnabled ? gstRate : 0.0;
      row.supplierId = supplierId;
      row.supplierName = supplierName;
      row.quantity = stockUnits;
      row.quantityMode = rowModel.quantityModeCode;
      row.packetCount = rowModel.packetCount;
      row.piecesPerPacket = rowModel.piecesPerPacket;
      return row;
    }).toList(growable: false);
  }

  @override
  int get enteredRowCount => enteredSilverRows.length;

  @override
  int get rowCount => _silverRows.length;

  @override
  double get totalGrossWeight =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.grossWeight);

  @override
  double get totalNetWeight =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.netWeight);

  @override
  double get totalEstimatedCost =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.totalAmount);

  @override
  double get totalEstimatedSelling =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.totalAmount);

  @override
  double get totalTaxableAmount =>
      enteredSilverRows.fold(0.0, (sum, row) => sum + row.totalAmount);

  @override
  double get totalGstAmount =>
      gstEnabled ? totalTaxableAmount * (gstRate / 100.0) : 0.0;

  @override
  double get cgstAmount => totalGstAmount / 2.0;

  @override
  double get sgstAmount => totalGstAmount / 2.0;

  @override
  double get totalBatchAmount => totalTaxableAmount + totalGstAmount;

  @override
  double get totalFineGold => 0.0;

  @override
  int get rowsWithErrorsCount =>
      enteredSilverRows.where((row) => validateSilverRow(row) != null).length;

  @override
  bool get hasAnyInput => super.hasAnyInput || enteredSilverRows.isNotEmpty;

  String? validateSilverRow(SilverItemModel row) => _runValidateSilverRow(row);

  @override
  Future<String?> validateCustomBatch(List<StockRowEntry> rowsToSave) async {
    if (rowsToSave.isEmpty) {
      return null;
    }
    if (_currentBatchPosted || await _isCurrentBatchAlreadyPosted()) {
      return 'This silver batch has already been saved. Start a new batch before saving again.';
    }
    final supplierValidation = await _supplierInvoicePolicy.validate(
      supplierId: linkedSupplier?.id ?? sessionSupplierId,
      gstEnabled: gstEnabled,
      supplierGstin: supplierGstCtrl.text,
      supplierInvoiceNo: supplierInvoiceNumberCtrl.text,
      hasBillAttachment: hasBillPhoto,
      currentBatchCode: batchCode,
    );
    if (supplierValidation != null) {
      return supplierValidation;
    }
    if (valuation.ratePerBase <= 0) {
      return 'Enter the silver invoice rate before saving this batch.';
    }
    return null;
  }

  @override
  Future<bool> saveAll() async {
    final saved = await super.saveAll();
    if (saved) {
      _currentBatchPosted = true;
    }
    return saved;
  }

  @override
  Future<PurchaseVoucherDraft?> buildPurchaseVoucherDraft(
    List<StockRowEntry> rowsToSave,
  ) async {
    if (rowsToSave.isEmpty) {
      return null;
    }

    final snapshot = valuationSnapshot;
    final sequenceNo = await getNextPurchaseSequence();
    await _ensureCurrentBatchCodeIsAvailable();
    return _draftForRows(rowsToSave, snapshot, sequenceNo);
  }

  @override
  String buildPurchaseSuccessMessage(
    PurchaseSaveResult result,
    List<StockRowEntry> rowsToSave,
  ) {
    return '${rowsToSave.length} silver row${rowsToSave.length == 1 ? '' : 's'} saved under voucher ${result.voucherNo}. Stock valuation has been saved with this batch.';
  }

  @override
  void addRow({bool requestFocus = false}) {
    _addSilverModel(requestFocus: requestFocus);
  }

  @override
  void removeRow(String rowId) {
    final index = _silverRows.indexWhere((row) => row.id == rowId);
    if (index == -1) {
      return;
    }

    final model = _silverRows[index];
    model.removeListener(_publishChange);
    _silverRows.removeAt(index);

    if (_activeSilverRowId == rowId) {
      _activeSilverRowId = _silverRows.isNotEmpty ? _silverRows.last.id : null;
    }
    if (_pendingSilverFocusId == rowId) {
      _pendingSilverFocusId = null;
    }

    model.disposeAll();
    notifyListeners();
  }

  @override
  void removeActiveRow() {
    if (_silverRows.isEmpty) {
      return;
    }
    final targetId = _activeSilverRowId != null &&
            _silverRows.any((row) => row.id == _activeSilverRowId)
        ? _activeSilverRowId!
        : _silverRows.last.id;
    removeRow(targetId);
  }

  void setSilverActiveRow(String id) => _activeSilverRowId = id;

  bool shouldRequestSilverFocus(String id) => _pendingSilverFocusId == id;

  void clearSilverFocusRequest(String id) => _runClearSilverFocusRequest(id);

  void completeRowAndAdvanceSilver(String rowId) =>
      _runCompleteRowAndAdvanceSilver(rowId);

  void roundOffInvoiceFine() => _runRoundOffInvoiceFine();

  @override
  void resetAllRows() {
    _roundOffInvoiceFine = false;
    _intakeMode = SilverIntakeMode.singleGrade;
    _clearSilverRows();
    notifyListeners();
  }

  @override
  void resetForNewBatch() {
    _startNewBatchIdentity(notify: false);
    supplierInvoiceNumberCtrl.clear();
    _billPhotoPath = null;
    _roundOffInvoiceFine = false;
    _intakeMode = SilverIntakeMode.singleGrade;
    _currentBatchPosted = false;
    valuation.reset();
    _clearSilverRows();
    super.resetForNewBatch();
    _loadSilverRateSnapshot();
  }

  @override
  void dispose() {
    supplierInvoiceNumberCtrl.dispose();
    valuation.removeListener(_syncPurchaseValuationRateToRows);
    valuation.dispose();
    for (final row in _silverRows) {
      row.removeListener(_publishChange);
      row.disposeAll();
    }
    _silverRows.clear();
    super.dispose();
  }
}
