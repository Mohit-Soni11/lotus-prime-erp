part of '../purchase_entry_repository.dart';

extension _StockIntake on PurchaseEntryRepository {
  Future<void> _insertStockMovement({
    required int stockItemId,
    required String movementType,
    required String sourceType,
    required String sourceId,
    required int? sourceLineNo,
    required String? sourceNumber,
    required String skuSnapshot,
    required String metalTypeSnapshot,
    required String itemNameSnapshot,
    required int quantityDelta,
    required double grossWeightDelta,
    required double netWeightDelta,
    required double fineWeightDelta,
    required String reason,
    required DateTime occurredAt,
  }) {
    return _db.customStatement(
      '''
      INSERT INTO stock_movements (
        stock_item_id,
        movement_type,
        source_type,
        source_id,
        source_line_no,
        source_number,
        sku_snapshot,
        metal_type_snapshot,
        item_name_snapshot,
        quantity_delta,
        gross_weight_delta,
        net_weight_delta,
        fine_weight_delta,
        reason,
        occurred_at,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        stockItemId,
        movementType,
        sourceType,
        sourceId,
        sourceLineNo,
        sourceNumber,
        skuSnapshot,
        metalTypeSnapshot,
        itemNameSnapshot,
        quantityDelta,
        grossWeightDelta,
        netWeightDelta,
        fineWeightDelta,
        reason,
        occurredAt.millisecondsSinceEpoch,
        occurredAt.millisecondsSinceEpoch,
        occurredAt.millisecondsSinceEpoch,
      ],
    );
  }

  Future<int> _lastInsertRowId() async {
    final row =
        await _db.customSelect('SELECT last_insert_rowid() AS id').getSingle();
    return row.read<int>('id');
  }

  String? _primaryHuid(PurchaseVoucherItemDraft item) {
    final values = _normalizedHuids(item);
    if (values.isNotEmpty) {
      return values.first;
    }
    final fallback = item.huid?.trim().toUpperCase();
    return fallback == null || fallback.isEmpty ? null : fallback;
  }

  List<String> _normalizedHuids(PurchaseVoucherItemDraft item) {
    final values = <String>[
      ...item.huids,
      if ((item.huid ?? '').trim().isNotEmpty) item.huid!,
      ...item.unitLines
          .map((unit) => unit.huid ?? '')
          .where((value) => value.trim().isNotEmpty),
    ];
    final seen = <String>{};
    return values
        .map((value) => value.trim().toUpperCase())
        .where((value) => value.isNotEmpty && seen.add(value))
        .toList(growable: false);
  }

  List<String> _draftHuids(PurchaseVoucherDraft draft) {
    final seen = <String>{};
    return draft.items
        .expand(_normalizedHuids)
        .where((huid) => seen.add(huid))
        .toList(growable: false);
  }

  Future<void> _insertPurchaseItemHuids({
    required int voucherId,
    required int purchaseVoucherItemId,
    required int stockItemId,
    required int lineNo,
    required PurchaseVoucherItemDraft item,
    required int createdAtMs,
  }) async {
    final huids = _normalizedHuids(item);
    if (huids.isEmpty) {
      return;
    }

    for (var index = 0; index < huids.length; index++) {
      await _db.customStatement(
        '''
        INSERT INTO purchase_item_huids (
          purchase_voucher_id,
          purchase_voucher_item_id,
          stock_item_id,
          line_no,
          piece_no,
          huid,
          created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          voucherId,
          purchaseVoucherItemId,
          stockItemId,
          lineNo,
          index + 1,
          huids[index],
          createdAtMs,
        ],
      );
    }
  }

  Future<void> _insertStockItemUnits({
    required int voucherId,
    required String voucherNo,
    required int purchaseVoucherItemId,
    required int stockItemId,
    required int lineNo,
    required String sku,
    required PurchaseVoucherItemDraft item,
    required int? supplierId,
    required String? supplierName,
    required String stockStatus,
    required int createdAtMs,
  }) async {
    final quantity = item.quantity > 0 ? item.quantity : 1;
    final huids = _normalizedHuids(item);
    if (item.stockTrackingMode == PurchaseStockTrackingMode.lot &&
        huids.isEmpty) {
      await _insertStockLotUnit(
        voucherId: voucherId,
        voucherNo: voucherNo,
        purchaseVoucherItemId: purchaseVoucherItemId,
        stockItemId: stockItemId,
        lineNo: lineNo,
        sku: sku,
        item: item,
        supplierId: supplierId,
        supplierName: supplierName,
        stockStatus: stockStatus,
        createdAtMs: createdAtMs,
      );
      return;
    }
    final unitLines = item.unitLines.length == quantity
        ? item.unitLines
        : const <PurchaseVoucherUnitDraft>[];
    final defaultUnitCost = item.lineAmount / quantity;
    final defaultUnitMaking = item.labourType == MakingChargesType.flat
        ? item.labourCharge / quantity
        : item.labourCharge;
    final valuationFine = item.valuationFineWeight > 0
        ? item.valuationFineWeight
        : item.fineWeight + item.wastageFineWeight;
    final defaultUnitGrossWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(item.grossWeight, quantity)
        : item.grossWeight;
    final defaultUnitLessWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(item.lessWeight, quantity)
        : item.lessWeight;
    final defaultUnitNetWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(item.netWeight, quantity)
        : item.netWeight;
    final defaultUnitFineWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(item.fineWeight, quantity)
        : item.fineWeight;
    final defaultUnitWastageFineWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(item.wastageFineWeight, quantity)
        : item.wastageFineWeight;
    final defaultUnitValuationFineWeight = item.weightsAreLineTotals
        ? _divideForStockUnit(valuationFine, quantity)
        : valuationFine;

    for (var index = 0; index < quantity; index++) {
      final unitLine = index < unitLines.length ? unitLines[index] : null;
      final unitHuid = unitLine?.huid?.trim().toUpperCase();
      final huid = unitHuid != null && unitHuid.isNotEmpty
          ? unitHuid
          : index < huids.length
              ? huids[index]
              : null;
      final unitGrossWeight = unitLine?.grossWeight ?? defaultUnitGrossWeight;
      final unitLessWeight = unitLine?.lessWeight ?? defaultUnitLessWeight;
      final unitNetWeight = unitLine?.netWeight ?? defaultUnitNetWeight;
      final unitFineWeight = unitLine?.fineWeight ?? defaultUnitFineWeight;
      final unitWastageFineWeight =
          unitLine?.wastageFineWeight ?? defaultUnitWastageFineWeight;
      final unitValuationFineWeight =
          unitLine?.valuationFineWeight ?? defaultUnitValuationFineWeight;
      final unitCost = unitLine?.lineAmount ?? defaultUnitCost;
      final unitMaking = unitLine?.labourCharge ?? defaultUnitMaking;
      await _db.customStatement(
        '''
        INSERT INTO stock_item_units (
          stock_item_id,
          purchase_voucher_id,
          purchase_voucher_item_id,
          batch_code,
          unit_code,
          piece_no,
          metal_type,
          item_type,
          company_name,
          segment,
          item_name,
          huid,
          gross_weight,
          less_weight,
          net_weight,
          purity_percent,
          actual_fine_weight,
          wastage_percent,
          wastage_fine_weight,
          valuation_fine_weight,
          rate_per_gram,
          making_amount,
          unit_cost,
          supplier_id,
          supplier_name,
          status,
          created_at,
          updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          stockItemId,
          voucherId,
          purchaseVoucherItemId,
          voucherNo,
          '$sku-U${(index + 1).toString().padLeft(3, '0')}',
          index + 1,
          item.metal.displayName,
          item.subCategory,
          item.companyLabel.trim(),
          item.segmentLabel.trim(),
          item.description.isNotEmpty
              ? item.description
              : '${item.subCategory} Purchase Item',
          huid,
          unitGrossWeight,
          unitLessWeight,
          unitNetWeight,
          item.purity,
          unitFineWeight,
          item.wastagePercent,
          unitWastageFineWeight,
          unitValuationFineWeight,
          item.effectiveRatePerGram > 0 ? item.effectiveRatePerGram : item.rate,
          unitMaking,
          unitCost,
          supplierId,
          supplierName,
          stockStatus,
          createdAtMs,
          createdAtMs,
        ],
      );
    }
  }
}
