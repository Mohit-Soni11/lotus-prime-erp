part 'metal_valuation_valuation_rows.dart';

enum MetalValuationFilter {
  all('ALL', 'All Metals'),
  gold('GOLD', 'Gold'),
  silver('SILVER', 'Silver'),
  platinum('PLATINUM', 'Platinum'),
  diamond('DIAMOND', 'Diamond');

  const MetalValuationFilter(this.databaseValue, this.label);

  final String databaseValue;
  final String label;

  bool get isAll => this == MetalValuationFilter.all;

  static MetalValuationFilter fromMetalType(String value) {
    final normalized = value.trim().toUpperCase();
    return MetalValuationFilter.values.firstWhere(
      (filter) => filter.databaseValue == normalized,
      orElse: () => MetalValuationFilter.all,
    );
  }
}

class MetalValuationSnapshot {
  final MetalValuationSummary summary;
  final List<MetalValuationBreakdown> breakdown;
  final List<BatchValuationRow> batchSummaries;
  final List<AvailableValuationRow> availableStock;
  final List<SoldValuationRow> soldStock;

  const MetalValuationSnapshot({
    required this.summary,
    required this.breakdown,
    required this.batchSummaries,
    required this.availableStock,
    required this.soldStock,
  });

  static const empty = MetalValuationSnapshot(
    summary: MetalValuationSummary.empty,
    breakdown: [],
    batchSummaries: [],
    availableStock: [],
    soldStock: [],
  );
}

class MetalValuationSummary {
  final int availableUnits;
  final int soldUnits;
  final double availableCost;
  final double soldCost;
  final double saleValue;
  final double profit;
  final double availableNetWeight;
  final double availableActualFine;
  final double availableValuationFine;
  final double availablePurityPercentValue;
  final double availableWastagePercent;
  final double soldNetWeight;
  final double soldFineWeight;

  const MetalValuationSummary({
    required this.availableUnits,
    required this.soldUnits,
    required this.availableCost,
    required this.soldCost,
    required this.saleValue,
    required this.profit,
    required this.availableNetWeight,
    required this.availableActualFine,
    required this.availableValuationFine,
    required this.availablePurityPercentValue,
    required this.availableWastagePercent,
    required this.soldNetWeight,
    required this.soldFineWeight,
  });

  static const empty = MetalValuationSummary(
    availableUnits: 0,
    soldUnits: 0,
    availableCost: 0,
    soldCost: 0,
    saleValue: 0,
    profit: 0,
    availableNetWeight: 0,
    availableActualFine: 0,
    availableValuationFine: 0,
    availablePurityPercentValue: 0,
    availableWastagePercent: 0,
    soldNetWeight: 0,
    soldFineWeight: 0,
  );

  double get marginPercent {
    if (saleValue == 0) return 0;
    return profit / saleValue * 100;
  }

  double get availableValuationPurityPercent {
    if (availablePurityPercentValue > 0 || availableWastagePercent > 0) {
      return availablePurityPercent + availableWastagePercent;
    }
    if (availableNetWeight == 0) return 0;
    return availableValuationFine / availableNetWeight * 100;
  }

  double get availablePurityPercent {
    if (availablePurityPercentValue > 0) return availablePurityPercentValue;
    if (availableNetWeight == 0) return 0;
    return availableActualFine / availableNetWeight * 100;
  }
}

class MetalValuationBreakdown {
  final String metalType;
  final int availableUnits;
  final int soldUnits;
  final double availableQuantity;
  final double soldQuantity;
  final String quantityUnitLabel;
  final String? soldUnitLabel;
  final double availableCost;
  final double soldCost;
  final double saleValue;
  final double profit;
  final double availableNetWeight;
  final double availableFineWeight;
  final double availableValuationFineWeight;
  final double availablePurityPercentValue;
  final double availableWastagePercent;
  final double soldNetWeight;
  final double soldFineWeight;

  MetalValuationBreakdown({
    required this.metalType,
    required this.availableUnits,
    required this.soldUnits,
    double? availableQuantity,
    double? soldQuantity,
    this.quantityUnitLabel = 'pcs',
    this.soldUnitLabel,
    required this.availableCost,
    required this.soldCost,
    required this.saleValue,
    required this.profit,
    required this.availableNetWeight,
    required this.availableFineWeight,
    required this.availableValuationFineWeight,
    required this.availablePurityPercentValue,
    required this.availableWastagePercent,
    required this.soldNetWeight,
    required this.soldFineWeight,
  })  : availableQuantity = availableQuantity ??
            (availableUnits <= 0 ? 0.0 : availableUnits.toDouble()),
        soldQuantity =
            soldQuantity ?? (soldUnits <= 0 ? 0.0 : soldUnits.toDouble());

  double get marginPercent {
    if (saleValue == 0) return 0;
    return profit / saleValue * 100;
  }

  String get availableQuantityLabel =>
      valuationDisplayQuantityText(availableQuantity, quantityUnitLabel);

  String get soldQuantityLabel => valuationDisplayQuantityText(
      soldQuantity, soldUnitLabel ?? quantityUnitLabel);

  double get availableValuationPurityPercent {
    if (availablePurityPercentValue > 0 || availableWastagePercent > 0) {
      return availablePurityPercent + availableWastagePercent;
    }
    if (availableNetWeight == 0) return 0;
    return availableValuationFineWeight / availableNetWeight * 100;
  }

  double get availablePurityPercent {
    if (availablePurityPercentValue > 0) return availablePurityPercentValue;
    if (availableNetWeight == 0) return 0;
    return availableFineWeight / availableNetWeight * 100;
  }
}
