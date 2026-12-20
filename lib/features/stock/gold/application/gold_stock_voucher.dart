part of 'gold_stock_controller.dart';

extension _GoldStockVoucher on GoldStockController {
  PurchaseVoucherDraft _draftForRows(List<StockRowEntry> rowsToSave,
      StockIntakeValuationSnapshot snapshot, int sequenceNo) {
    final invoiceCategory = _supplierInvoicePolicy.categoryFor(
      gstEnabled: gstEnabled,
    );
    final creditStatus = _supplierInvoicePolicy.creditStatusFor(
      gstEnabled: gstEnabled,
    );
    final supplierName = supplierDisplayName.trim().isNotEmpty
        ? supplierDisplayName.trim()
        : supplierNameCtrl.text.trim();

    return PurchaseVoucherDraft(
      sequenceNo: sequenceNo,
      voucherNo: batchCode,
      supplierInvoiceNo: supplierInvoiceNumberCtrl.text.trim().isEmpty
          ? null
          : supplierInvoiceNumberCtrl.text.trim(),
      source: PurchaseSource.fromSupplier,
      entryOrigin: PurchaseVoucherOrigin.addStock,
      taxType: gstEnabled ? PurchaseTaxType.gst : PurchaseTaxType.normal,
      discountType: PurchaseDiscountType.flatAmount,
      discountValue: 0,
      discountAmount: 0,
      grossAmount: invoiceSummary.itemSnapshotAmount,
      taxableAmount: snapshot.subtotalAmount,
      gstAmount: snapshot.gstAmount,
      cgstAmount: gstEnabled ? snapshot.gstAmount / 2 : 0,
      sgstAmount: gstEnabled ? snapshot.gstAmount / 2 : 0,
      grandTotal: snapshot.totalAmount,
      cashPaid: 0,
      bankPaid: 0,
      cardPaid: 0,
      totalPaid: 0,
      balanceDue: 0,
      ratePerKg: snapshot.ratePerBase,
      paymentMeta: jsonEncode({
        'stockIntakeOnly': true,
        'purchaseCategory': invoiceCategory.storageValue,
        'purchaseCategoryLabel': invoiceCategory.label,
        'inputCreditStatus': creditStatus.storageValue,
        'inputCreditStatusLabel': creditStatus.label,
        'supplierInvoiceNo': supplierInvoiceNumberCtrl.text.trim(),
        'supplierBillAttachmentPath': _billPhotoPath,
        'supplierBillAttachmentRequired': gstEnabled,
        'gstRatePercent': snapshot.gstPercent,
      }),
      party: PurchaseVoucherPartyDraft(
        supplierId: linkedSupplier?.id ?? sessionSupplierId,
        name: supplierName.isEmpty ? 'Walk-in Supplier' : supplierName,
        mobile: supplierMobileCtrl.text.trim().isEmpty
            ? null
            : supplierMobileCtrl.text.trim(),
        city: supplierRegionCtrl.text.trim().isEmpty
            ? null
            : supplierRegionCtrl.text.trim(),
        panNumber: supplierPanCtrl.text.trim().isEmpty
            ? null
            : supplierPanCtrl.text.trim(),
        gstNumber: supplierGstCtrl.text.trim().isEmpty
            ? null
            : supplierGstCtrl.text.trim(),
        contactName: linkedSupplier?.contactPersonName,
      ),
      items: rowsToSave
          .map(
            (row) => PurchaseVoucherItemDraft(
              metal: PurchaseMetalType.gold,
              description: row.itemName.trim(),
              segmentLabel: row.segmentLabel.trim(),
              quantity: row.quantity,
              grossWeight: row.grossWeight,
              lessWeight: row.lessWeight,
              netWeight: row.netWeight,
              purity: row.resolveTouch(selectedPurityBasePercent),
              fineWeight: _roundGoldWeight(
                row.fineWeight(selectedPurityBasePercent),
              ),
              wastagePercent: row.wastagePercent,
              wastageFineWeight: _roundGoldWeight(
                row.wastageFineWeight,
              ),
              valuationFineWeight: _roundGoldWeight(
                row.valuationFine(selectedPurityBasePercent),
              ),
              rate: snapshot.ratePerGram > 0
                  ? snapshot.ratePerGram
                  : row.purchaseRate,
              makingTotal: row.labourAmount(
                    metalAmount: row.netWeight * row.purchaseRate,
                    fallbackTouch: selectedPurityBasePercent,
                  ) *
                  row.quantity,
              lineAmount: row.totalCostValue,
              subCategory: row.subCategoryLabel.trim().isEmpty
                  ? row.subCategory.label
                  : row.subCategoryLabel.trim(),
              huid: row.huid.trim().isEmpty
                  ? null
                  : row.huid.trim().toUpperCase(),
              huids: row.huids
                  .map((value) => value.trim().toUpperCase())
                  .where((value) => value.isNotEmpty)
                  .toList(growable: false),
              hsnCode: row.hsnCode.trim().isEmpty
                  ? defaultHsnCode
                  : row.hsnCode.trim(),
              labourCharge: row.makingCharges,
              labourType: row.makingChargesType,
              purityLabel: resolvedPurityStorageLabel(row),
              effectiveRatePerGram: snapshot.ratePerGram > 0
                  ? snapshot.ratePerGram
                  : row.purchaseRate,
              gstRate: snapshot.gstPercent,
              quantityMode: row.quantityMode,
              packetCount: row.packetCount,
              piecesPerPacket: row.piecesPerPacket,
              weightsAreLineTotals: true,
              stockTrackingMode: row.huids.isEmpty
                  ? PurchaseStockTrackingMode.lot
                  : PurchaseStockTrackingMode.unit,
            ),
          )
          .toList(growable: false),
    );
  }

  String? _runValidateGoldRow(GoldItemModel row) {
    if (!row.hasAnyInput) {
      return null;
    }
    if (row.categoryLabel.isEmpty) {
      return 'Category is required';
    }
    if (row.itemName.isEmpty) {
      return 'Item name is required';
    }
    if (row.itemName.length < 2) {
      return 'Item name must be at least 2 characters';
    }
    if (row.enteredQuantity < 1) {
      return '${row.quantityUnitLabel} quantity must be at least 1';
    }
    if (row.quantityUnit == GoldQuantityUnit.packet &&
        row.piecesPerPacket < 1) {
      return 'Pieces per packet must be at least 1';
    }
    if (row.grossWeight <= 0) {
      return 'Gross weight must be greater than 0';
    }
    if (row.lessWeight < 0) {
      return 'Less weight cannot be negative';
    }
    if (row.lessWeight > row.grossWeight) {
      return 'Less weight cannot exceed gross weight';
    }
    if (row.purityLabel.isEmpty) {
      return 'Base purity is required';
    }
    if (row.basePurityPercent <= 0 || row.basePurityPercent > 100) {
      return 'Actual purity must be between 0 and 100';
    }
    if (row.wastagePercent < 0) {
      return 'Wastage cannot be negative';
    }
    if (row.purchaseRate <= 0) {
      return 'Gold daily rate is missing. Update Gold jewellery rate first.';
    }
    if (row.makingValue < 0) {
      return 'Making charge cannot be negative';
    }
    if (row.huidTrackingEnabled && row.stockPieces > 12) {
      return 'For HUID stock, keep one item row up to 12 pieces. Use separate rows for large HUID lots.';
    }
    final huids = row.huidValues;
    if (row.huidTrackingEnabled && huids.length != row.stockPieces) {
      return 'Enter one HUID for each physical piece or switch this row to Bulk stock';
    }
    final invalidHuid = huids.any((value) => value.length != 6);
    if (invalidHuid) {
      return 'HUID must be exactly 6 characters';
    }
    if (huids.length > row.stockPieces) {
      return 'HUID count cannot exceed pieces';
    }
    if (huids.toSet().length != huids.length) {
      return 'Duplicate HUID found in the same item row';
    }
    return null;
  }

  Future<bool> _isCurrentBatchAlreadyPosted() async {
    return StockBatchPostingGuard.isVoucherPosted(
      db: _rateDb,
      batchCode: batchCode,
    );
  }
}
