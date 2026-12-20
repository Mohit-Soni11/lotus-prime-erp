class StockActivitySummary {
  final int totalMovements;
  final int stockAdded;
  final int stockSold;
  final int stockRestored;
  final double addedWeight;
  final double soldWeight;

  const StockActivitySummary({
    required this.totalMovements,
    required this.stockAdded,
    required this.stockSold,
    required this.stockRestored,
    required this.addedWeight,
    required this.soldWeight,
  });

  factory StockActivitySummary.empty() {
    return const StockActivitySummary(
      totalMovements: 0,
      stockAdded: 0,
      stockSold: 0,
      stockRestored: 0,
      addedWeight: 0,
      soldWeight: 0,
    );
  }
}

class StockMetalActivitySummary {
  final String metal;
  final int inwardQuantity;
  final int outwardQuantity;
  final int restoredQuantity;
  final double inwardWeight;
  final double outwardWeight;
  final double restoredWeight;

  const StockMetalActivitySummary({
    required this.metal,
    required this.inwardQuantity,
    required this.outwardQuantity,
    required this.restoredQuantity,
    required this.inwardWeight,
    required this.outwardWeight,
    required this.restoredWeight,
  });

  factory StockMetalActivitySummary.empty(String metal) {
    return StockMetalActivitySummary(
      metal: metal,
      inwardQuantity: 0,
      outwardQuantity: 0,
      restoredQuantity: 0,
      inwardWeight: 0,
      outwardWeight: 0,
      restoredWeight: 0,
    );
  }

  int get netOutwardQuantity => outwardQuantity - restoredQuantity;
  double get netOutwardWeight => outwardWeight - restoredWeight;
  bool get hasMovement =>
      inwardQuantity != 0 ||
      outwardQuantity != 0 ||
      restoredQuantity != 0 ||
      inwardWeight != 0 ||
      outwardWeight != 0 ||
      restoredWeight != 0;
}

class StockActivityBreakdownSummary {
  final String metal;
  final String groupLabel;
  final String groupKind;
  final int inwardQuantity;
  final int outwardQuantity;
  final int restoredQuantity;
  final double inwardWeight;
  final double outwardWeight;
  final double restoredWeight;
  final int gradeCount;
  final int itemTypeCount;
  final int companyCount;

  const StockActivityBreakdownSummary({
    required this.metal,
    required this.groupLabel,
    required this.groupKind,
    required this.inwardQuantity,
    required this.outwardQuantity,
    required this.restoredQuantity,
    required this.inwardWeight,
    required this.outwardWeight,
    required this.restoredWeight,
    required this.gradeCount,
    required this.itemTypeCount,
    required this.companyCount,
  });

  int get netOutwardQuantity => outwardQuantity - restoredQuantity;
  double get netOutwardWeight => outwardWeight - restoredWeight;
  int get totalMovementQuantity =>
      inwardQuantity + outwardQuantity + restoredQuantity;
  double get totalMovementWeight =>
      inwardWeight + outwardWeight + restoredWeight;
  bool get hasMovement =>
      inwardQuantity != 0 ||
      outwardQuantity != 0 ||
      restoredQuantity != 0 ||
      inwardWeight != 0 ||
      outwardWeight != 0 ||
      restoredWeight != 0;
}

class StockActivityRecord {
  final int id;
  final int stockItemId;
  final String movementType;
  final String sourceType;
  final String sourceId;
  final String sourceNumber;
  final String sku;
  final String metalType;
  final String itemName;
  final String batchCode;
  final String unitCode;
  final String huid;
  final String supplierName;
  final String taxType;
  final String unitStatus;
  final int quantityDelta;
  final double grossWeightDelta;
  final double netWeightDelta;
  final double fineWeightDelta;
  final String reason;
  final DateTime occurredAt;

  const StockActivityRecord({
    required this.id,
    required this.stockItemId,
    required this.movementType,
    required this.sourceType,
    required this.sourceId,
    required this.sourceNumber,
    required this.sku,
    required this.metalType,
    required this.itemName,
    required this.batchCode,
    required this.unitCode,
    required this.huid,
    required this.supplierName,
    required this.taxType,
    required this.unitStatus,
    required this.quantityDelta,
    required this.grossWeightDelta,
    required this.netWeightDelta,
    required this.fineWeightDelta,
    required this.reason,
    required this.occurredAt,
  });

  bool get isPurchase => movementType.toUpperCase() == 'IN';
  bool get isSale => movementType.toUpperCase() == 'SALE';
  bool get isRestore => movementType.toUpperCase() == 'SALE_RESTORE';

  String get businessTitle {
    if (isPurchase) return 'Stock Added';
    if (movementType.toUpperCase() == 'CUSTOMER_METAL_IN') {
      return 'Customer Metal Intake';
    }
    if (isSale) return 'Sold Through POS';
    if (isRestore) return 'Sale Restored';
    return 'Stock Movement';
  }

  String get sourceLabel {
    if (sourceNumber.trim().isNotEmpty) return sourceNumber.trim();
    if (sourceId.trim().isNotEmpty) return sourceId.trim();
    return 'Not recorded';
  }

  String get trackingLabel {
    if (huid.trim().isNotEmpty) return huid.trim();
    if (unitCode.trim().isNotEmpty) return unitCode.trim();
    if (sku.trim().isNotEmpty) return sku.trim();
    return 'Weight tracked';
  }
}
