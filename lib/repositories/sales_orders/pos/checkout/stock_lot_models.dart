part of '../pos_checkout_repository.dart';

class _StockLotDelta {
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double fineWeight;
  final double wastageFineWeight;
  final double valuationFineWeight;
  final double unitCost;
  final double makingAmount;

  const _StockLotDelta({
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.fineWeight,
    required this.wastageFineWeight,
    required this.valuationFineWeight,
    required this.unitCost,
    required this.makingAmount,
  });

  const _StockLotDelta.zero()
      : grossWeight = 0,
        lessWeight = 0,
        netWeight = 0,
        fineWeight = 0,
        wastageFineWeight = 0,
        valuationFineWeight = 0,
        unitCost = 0,
        makingAmount = 0;
}

class _LotPurchaseRestoreSnapshot {
  final double wastageFineWeight;
  final double valuationFineWeight;

  const _LotPurchaseRestoreSnapshot({
    required this.wastageFineWeight,
    required this.valuationFineWeight,
  });

  const _LotPurchaseRestoreSnapshot.zero()
      : wastageFineWeight = 0,
        valuationFineWeight = 0;
}

class _StockLotBalance {
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double fineWeight;
  final double wastageFineWeight;
  final double valuationFineWeight;
  final double unitCost;
  final double makingAmount;

  const _StockLotBalance({
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.fineWeight,
    required this.wastageFineWeight,
    required this.valuationFineWeight,
    required this.unitCost,
    required this.makingAmount,
  });
}
