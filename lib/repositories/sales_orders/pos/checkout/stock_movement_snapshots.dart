part of '../pos_checkout_repository.dart';

extension _StockMovementSnapshots on _CheckoutStock {
  _StockLotDelta _lotDelta({
    required StockItem stockRow,
    required QueryRow unitRow,
    required int quantity,
    required int sign,
  }) {
    final safeQuantity = stockRow.quantity < 1 ? quantity : stockRow.quantity;
    final factor = safeQuantity <= 0 ? 1.0 : quantity / safeQuantity;
    return _StockLotDelta(
      grossWeight: unitRow.read<double>('gross_weight') * factor * sign,
      lessWeight: unitRow.read<double>('less_weight') * factor * sign,
      netWeight: unitRow.read<double>('net_weight') * factor * sign,
      fineWeight: unitRow.read<double>('actual_fine_weight') * factor * sign,
      wastageFineWeight:
          unitRow.read<double>('wastage_fine_weight') * factor * sign,
      valuationFineWeight:
          unitRow.read<double>('valuation_fine_weight') * factor * sign,
      unitCost: unitRow.read<double>('unit_cost') * factor * sign,
      makingAmount: unitRow.read<double>('making_amount') * factor * sign,
    );
  }

  _StockLotDelta _lotSaleDelta({
    required StockItem stockRow,
    required QueryRow unitRow,
    required int quantity,
    required double saleGrossWeight,
    required double saleLessWeight,
    required double saleNetWeight,
    required double saleFineWeight,
    required double saleLineAmount,
    required double saleMakingAmount,
  }) {
    final currentGross = unitRow.read<double>('gross_weight');
    final currentLess = unitRow.read<double>('less_weight');
    final currentNet = unitRow.read<double>('net_weight');
    final currentFine = unitRow.read<double>('actual_fine_weight');
    if (saleGrossWeight <= 0 && saleNetWeight <= 0) {
      return _lotDelta(
        stockRow: stockRow,
        unitRow: unitRow,
        quantity: quantity,
        sign: -1,
      );
    }

    final gross = saleGrossWeight > 0 ? saleGrossWeight : saleNetWeight;
    final less = saleLessWeight > 0 ? saleLessWeight : (gross - saleNetWeight);
    final net = saleNetWeight > 0 ? saleNetWeight : gross - less;
    final safeGross = gross.clamp(0.0, currentGross).toDouble();
    final safeLess = less.clamp(0.0, currentLess).toDouble();
    final safeNet = net.clamp(0.0, currentNet).toDouble();
    final netFactor = currentNet <= 0 ? 0.0 : safeNet / currentNet;
    final fine = saleFineWeight > 0 ? saleFineWeight : currentFine * netFactor;
    final safeFine = fine.clamp(0.0, currentFine).toDouble();

    return _StockLotDelta(
      grossWeight: -safeGross,
      lessWeight: -safeLess,
      netWeight: -safeNet,
      fineWeight: -safeFine,
      wastageFineWeight:
          -(unitRow.read<double>('wastage_fine_weight') * netFactor),
      valuationFineWeight:
          -(unitRow.read<double>('valuation_fine_weight') * netFactor),
      unitCost: -(unitRow.read<double>('unit_cost') * netFactor),
      makingAmount: -(saleMakingAmount > 0
          ? saleMakingAmount
          : unitRow.read<double>('making_amount') * netFactor),
    );
  }

  _StockLotDelta _deltaFromRows(
    List<QueryRow> rows,
    int quantity,
    int sign,
  ) {
    if (rows.isEmpty) {
      return const _StockLotDelta.zero();
    }
    final selectedRows = rows.take(quantity).toList(growable: false);
    return _StockLotDelta(
      grossWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('gross_weight'),
          ) *
          sign,
      lessWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('less_weight'),
          ) *
          sign,
      netWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('net_weight'),
          ) *
          sign,
      fineWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('actual_fine_weight'),
          ) *
          sign,
      wastageFineWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('wastage_fine_weight'),
          ) *
          sign,
      valuationFineWeight: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('valuation_fine_weight'),
          ) *
          sign,
      unitCost: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('unit_cost'),
          ) *
          sign,
      makingAmount: selectedRows.fold(
            0.0,
            (sum, row) => sum + row.read<double>('making_amount'),
          ) *
          sign,
    );
  }

  double _nonNegative(double value) {
    if (value.abs() < 0.000001) {
      return 0;
    }
    return value < 0 ? 0 : value;
  }

  String? _stockUnitWhereClause({
    required int? stockUnitId,
    required String? stockUnitCode,
  }) {
    if (stockUnitId != null) {
      return 'stock_item_id = ? AND id = ?';
    }
    final normalized = stockUnitCode?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      return 'stock_item_id = ? AND unit_code = ?';
    }
    return null;
  }

  List<Variable<Object>> _stockUnitWhereVariables({
    required int stockItemId,
    required int? stockUnitId,
    required String? stockUnitCode,
  }) {
    if (stockUnitId != null) {
      return [Variable<int>(stockItemId), Variable<int>(stockUnitId)];
    }
    return [
      Variable<int>(stockItemId),
      Variable<String>(stockUnitCode!.trim())
    ];
  }

  Future<void> _insertStockMovement({
    required StockItem stockRow,
    required String movementType,
    required String sourceType,
    required String sourceId,
    required String sourceNumber,
    required int sourceLineNo,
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
        stockRow.id,
        movementType,
        sourceType,
        sourceId,
        sourceLineNo,
        sourceNumber,
        stockRow.sku,
        stockRow.metalType,
        stockRow.itemName,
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
}
