import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_batch_code_generator.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_controller.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_invoice_summary_logic.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_intake_valuation_controller.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_supplier_invoice_policy.dart';
import 'package:lotus_erp/features/stock/shared/application/stock_batch_posting_guard.dart';
import 'package:lotus_erp/features/stock/shared/application/supplier_bill_attachment_service.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/models/purchase/purchase_voucher_origin.dart';
import 'package:lotus_erp/models/setting/metal_rate/metal_rate_model.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';
import 'package:lotus_erp/repositories/setting/metal_rate/metal_rate_repository.dart';

import 'package:lotus_erp/features/stock/gold/domain/models/gold_item_model.dart';
import 'package:lotus_erp/features/stock/gold/domain/models/gold_quantity_unit.dart';
part 'gold_stock_voucher.dart';
part 'gold_stock_batch.dart';
part 'gold_stock_rates.dart';

class GoldStockController extends AddStockController {
  void _publishChange() => notifyListeners();

  String _goldBatchCode = '';
  DateTime _goldBatchCreatedAt = DateTime.now();
  final AppDatabase _rateDb = AppDatabase();
  late final GoldBatchCodeGenerator _batchCodeGenerator =
      GoldBatchCodeGenerator(_rateDb);
  late final GoldSupplierInvoicePolicy _supplierInvoicePolicy =
      GoldSupplierInvoicePolicy(_rateDb);

  final StockIntakeValuationController valuation =
      StockIntakeValuationController(gramsPerRate: 10);

  final TextEditingController supplierInvoiceNumberCtrl =
      TextEditingController();

  final List<GoldItemModel> _goldRows = [];

  String? _pendingGoldFocusId;
  String? _activeGoldRowId;
  String? _billPhotoPath;
  bool _isPickingBillPhoto = false;
  double _goldRatePer10g = 0.0;
  DateTime? _goldRateDate;
  bool _isLoadingGoldRate = false;
  bool _isLoadingBatchCode = false;
  bool _currentBatchPosted = false;

  GoldStockController() : super(initialMetal: StockCategory.gold) {
    _startNewBatchIdentity(notify: false);
    valuation.addListener(_handleValuationChanged);
    _loadGoldRateSnapshot();
  }

  @override
  String get batchCode => _goldBatchCode;

  DateTime get batchCreatedAt => _goldBatchCreatedAt;
  bool get isLoadingBatchCode => _isLoadingBatchCode;

  List<GoldItemModel> get goldRows => List.unmodifiable(_goldRows);
  bool get isCurrentBatchPosted => _currentBatchPosted;

  List<GoldItemModel> get enteredGoldRows =>
      _goldRows.where((row) => row.hasAnyInput).toList(growable: false);

  String? get billPhotoPath => _billPhotoPath;
  String get billPhotoName =>
      SupplierBillAttachmentService.fileName(_billPhotoPath);
  bool get hasBillPhoto => _billPhotoPath != null && _billPhotoPath!.isNotEmpty;
  bool get isPickingBillPhoto => _isPickingBillPhoto;

  bool get isLoadingGoldRate => _isLoadingGoldRate;
  @override
  DateTime? get goldRateDate => _goldRateDate;
  double get goldRatePer10g => _goldRatePer10g;
  double get goldRatePerGram =>
      _goldRatePer10g > 0 ? _goldRatePer10g / 10.0 : 0.0;
  double get _activeInvoiceRatePerGram {
    final valuationRate = valuation.ratePerGram;
    return valuationRate > 0 ? valuationRate : goldRatePerGram;
  }

  bool get hasGoldRateSnapshot => goldRatePerGram > 0;
  double get totalFineWeight => _roundGoldWeight(
        enteredGoldRows.fold(0.0, (sum, row) => sum + row.fineWeight),
      );
  double get totalActualFineWeight => totalFineWeight;
  double get totalWastageFineWeight => _roundGoldWeight(
        enteredGoldRows.fold(0.0, (sum, row) => sum + row.wastageFineWeight),
      );
  double get totalValuationFineWeight => _roundGoldWeight(
        enteredGoldRows.fold(0.0, (sum, row) => sum + row.valuationFineWeight),
      );
  double get totalMakingAmount =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.makingAmount);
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
    super.setPurity(option);
    _loadGoldRateSnapshot();
  }

  @override
  void setCustomPurity(String value) {
    super.setCustomPurity(value);
    _loadGoldRateSnapshot();
  }

  GoldInvoiceSummaryData get invoiceSummary =>
      GoldInvoiceSummaryData.fromController(this);

  @override
  int get totalQuantity =>
      enteredGoldRows.fold(0, (sum, row) => sum + row.pieces);

  String get goldRateDisplay {
    if (_isLoadingGoldRate) {
      return 'Loading rate...';
    }
    if (!hasGoldRateSnapshot) {
      return 'Rate missing';
    }
    return 'Rs ${goldRatePerGram.toStringAsFixed(2)}/g';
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
        mode: SupplierBillAttachmentMode.imageOrPdf,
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

    return enteredGoldRows.map((rowModel) {
      final stockUnits =
          rowModel.enteredQuantity > 0 ? rowModel.enteredQuantity : 1;
      final lotDivisor = stockUnits;
      final huids =
          rowModel.huidTrackingEnabled ? rowModel.huidValues : <String>[];
      final row = StockRowEntry(id: rowModel.id, hsnCode: defaultHsnCode);
      row.itemName = rowModel.itemName;
      row.description = rowModel.categoryLabel;
      row.subCategory = _mapGoldSubCategory(rowModel.categoryLabel);
      row.subCategoryLabel = rowModel.categoryLabel;
      row.segmentLabel = rowModel.segmentLabel;
      row.huids = huids;
      row.huid = huids.isEmpty ? '' : huids.first;
      row.grossWeight = rowModel.grossWeight;
      row.stoneWeight = rowModel.lessWeight;
      row.touchPercent = rowModel.basePurityPercent;
      row.wastagePercent = rowModel.wastagePercent;
      row.wastageFineWeight = rowModel.wastageFineWeight;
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
  int get enteredRowCount => enteredGoldRows.length;

  @override
  int get rowCount => _goldRows.length;

  @override
  double get totalGrossWeight =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.grossWeight);

  @override
  double get totalNetWeight =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.netWeight);

  @override
  double get totalEstimatedCost =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.totalAmount);

  @override
  double get totalEstimatedSelling =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.totalAmount);

  @override
  double get totalTaxableAmount =>
      enteredGoldRows.fold(0.0, (sum, row) => sum + row.totalAmount);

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
  double get totalFineGold => totalFineWeight;

  @override
  int get rowsWithErrorsCount =>
      enteredGoldRows.where((row) => validateGoldRow(row) != null).length;

  @override
  bool get hasAnyInput => super.hasAnyInput || enteredGoldRows.isNotEmpty;

  String? validateGoldRow(GoldItemModel row) => _runValidateGoldRow(row);

  @override
  Future<String?> validateCustomBatch(List<StockRowEntry> rowsToSave) async {
    if (rowsToSave.isEmpty) {
      return null;
    }
    if (_currentBatchPosted || await _isCurrentBatchAlreadyPosted()) {
      return 'This gold batch has already been saved. Use Add More Items or Start New Batch before saving again.';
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
      return 'Enter the Gold invoice rate before saving this batch.';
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
    return '${rowsToSave.length} Gold row${rowsToSave.length == 1 ? '' : 's'} saved under voucher ${result.voucherNo}. Stock valuation has been saved with this batch.';
  }

  @override
  void addRow({bool requestFocus = false}) {
    _addGoldModel(requestFocus: requestFocus);
  }

  @override
  void removeRow(String rowId) {
    final index = _goldRows.indexWhere((row) => row.id == rowId);
    if (index == -1) {
      return;
    }

    final model = _goldRows[index];
    model.removeListener(_publishChange);
    _goldRows.removeAt(index);

    if (_activeGoldRowId == rowId) {
      _activeGoldRowId = _goldRows.isNotEmpty ? _goldRows.last.id : null;
    }
    if (_pendingGoldFocusId == rowId) {
      _pendingGoldFocusId = null;
    }

    model.disposeAll();
    notifyListeners();
  }

  @override
  void removeActiveRow() {
    if (_goldRows.isEmpty) {
      return;
    }
    final targetId = _activeGoldRowId != null &&
            _goldRows.any((row) => row.id == _activeGoldRowId)
        ? _activeGoldRowId!
        : _goldRows.last.id;
    removeRow(targetId);
  }

  void setGoldActiveRow(String id) => _activeGoldRowId = id;

  bool shouldRequestGoldFocus(String id) => _pendingGoldFocusId == id;

  void clearGoldFocusRequest(String id) => _runClearGoldFocusRequest(id);

  void completeRowAndAdvanceGold(String rowId) =>
      _runCompleteRowAndAdvanceGold(rowId);

  @override
  void resetAllRows() {
    _clearGoldRows();
    notifyListeners();
  }

  void prepareAdditionalItemsAfterSave() =>
      _runPrepareAdditionalItemsAfterSave();

  @override
  void resetForNewBatch() {
    _currentBatchPosted = false;
    _startNewBatchIdentity(notify: false);
    supplierInvoiceNumberCtrl.clear();
    _billPhotoPath = null;
    valuation.reset();
    _clearGoldRows();
    super.resetForNewBatch();
    _loadGoldRateSnapshot();
  }

  @override
  void dispose() {
    supplierInvoiceNumberCtrl.dispose();
    valuation.removeListener(_handleValuationChanged);
    valuation.dispose();
    for (final row in _goldRows) {
      row.removeListener(_publishChange);
      row.disposeAll();
    }
    _goldRows.clear();
    super.dispose();
  }
}
