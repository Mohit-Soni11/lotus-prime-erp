part of '../inventory_screen.dart';

class _InventoryItemSummaryAccumulator {
  final String itemType;
  final String quantityUnitLabel;
  final Map<String, _InventoryItemNameSummaryAccumulator> variants =
      <String, _InventoryItemNameSummaryAccumulator>{};
  final Set<String> companyNames = <String>{};
  int totalPieces = 0;
  int availablePieces = 0;
  int soldPieces = 0;
  double totalDisplayUnits = 0;
  double availableDisplayUnits = 0;
  double soldDisplayUnits = 0;
  double grossWeight = 0;
  double totalWeight = 0;
  double availableWeight = 0;
  double soldWeight = 0;

  _InventoryItemSummaryAccumulator(this.itemType, this.quantityUnitLabel);

  void add(_InventoryGradeUnit unit) {
    final itemName = unit.itemName.trim().isNotEmpty
        ? _titleCase(unit.itemName)
        : 'Unnamed ${itemType.trim()}';
    final companyName = unit.companyName.trim();
    if (companyName.isNotEmpty) {
      companyNames.add(_titleCase(companyName));
    } else {
      companyNames.add('Unbranded Silver');
    }
    totalDisplayUnits += _inventoryTotalDisplayUnits(unit);
    availableDisplayUnits += _inventoryAvailableDisplayUnits(unit);
    soldDisplayUnits += _inventorySoldDisplayUnits(unit);
    variants
        .putIfAbsent(
          itemName.toLowerCase(),
          () => _InventoryItemNameSummaryAccumulator(itemName),
        )
        .add(unit);
    totalPieces += unit.totalPieces;
    availablePieces += unit.availablePieces;
    soldPieces += unit.soldPieces;
    grossWeight += unit.totalGrossWeight;
    totalWeight += unit.totalNetWeight;
    availableWeight += unit.availableNetWeight;
    soldWeight += unit.soldNetWeight;
  }

  _InventoryItemSummary toSummary() {
    final itemNames = variants.values.map((entry) => entry.toSummary()).toList()
      ..sort((a, b) {
        final status = a.statusRank.compareTo(b.statusRank);
        if (status != 0) return status;
        return a.itemName.compareTo(b.itemName);
      });
    final companies = companyNames.toList()..sort();

    return _InventoryItemSummary(
      itemType: itemType,
      itemNames: itemNames,
      companyNames: companies,
      quantityUnitLabel: quantityUnitLabel,
      totalPieces: totalPieces,
      availablePieces: availablePieces,
      soldPieces: soldPieces,
      totalDisplayUnits: totalDisplayUnits,
      availableDisplayUnits: availableDisplayUnits,
      soldDisplayUnits: soldDisplayUnits,
      grossWeight: grossWeight,
      totalWeight: totalWeight,
      availableWeight: availableWeight,
      soldWeight: soldWeight,
    );
  }
}

class _InventoryItemNameSummaryAccumulator {
  final String itemName;
  int totalPieces = 0;
  int availablePieces = 0;
  int soldPieces = 0;
  double totalWeight = 0;
  double availableWeight = 0;
  double soldWeight = 0;

  _InventoryItemNameSummaryAccumulator(this.itemName);

  void add(_InventoryGradeUnit unit) {
    totalPieces += unit.totalPieces;
    availablePieces += unit.availablePieces;
    soldPieces += unit.soldPieces;
    totalWeight += unit.totalNetWeight;
    availableWeight += unit.availableNetWeight;
    soldWeight += unit.soldNetWeight;
  }

  _InventoryItemNameSummary toSummary() {
    return _InventoryItemNameSummary(
      itemName: itemName,
      totalPieces: totalPieces,
      availablePieces: availablePieces,
      soldPieces: soldPieces,
      totalWeight: totalWeight,
      availableWeight: availableWeight,
      soldWeight: soldWeight,
    );
  }
}

class _InventoryItemSummary {
  final String itemType;
  final List<_InventoryItemNameSummary> itemNames;
  final List<String> companyNames;
  final String quantityUnitLabel;
  final int totalPieces;
  final int availablePieces;
  final int soldPieces;
  final double totalDisplayUnits;
  final double availableDisplayUnits;
  final double soldDisplayUnits;
  final double grossWeight;
  final double totalWeight;
  final double availableWeight;
  final double soldWeight;

  const _InventoryItemSummary({
    required this.itemType,
    required this.itemNames,
    required this.companyNames,
    required this.quantityUnitLabel,
    required this.totalPieces,
    required this.availablePieces,
    required this.soldPieces,
    required this.totalDisplayUnits,
    required this.availableDisplayUnits,
    required this.soldDisplayUnits,
    required this.grossWeight,
    required this.totalWeight,
    required this.availableWeight,
    required this.soldWeight,
  });

  bool get isSoldOut => totalPieces > 0 && availablePieces <= 0;
  bool get isPartiallySold => availablePieces > 0 && soldPieces > 0;
  int get itemNameCount => itemNames.length;
  int get companyCount => companyNames.length;

  String get itemNamePreview {
    if (itemNames.isEmpty) return 'No item names recorded';
    final preview = itemNames.map((item) => item.itemName).take(3).join(', ');
    if (itemNames.length <= 3) return preview;
    return '$preview +${itemNames.length - 3} more';
  }

  String get companyPreview {
    if (companyNames.isEmpty) return 'No company tagged';
    final preview = companyNames.take(3).join(', ');
    if (companyNames.length <= 3) return preview;
    return '$preview +${companyNames.length - 3} more';
  }

  String get statusLabel {
    if (isSoldOut) return 'Sold Out';
    if (isPartiallySold) return 'Partially Sold';
    return 'Ready Stock';
  }

  int get statusRank {
    if (availablePieces > 0) return 0;
    if (isSoldOut) return 2;
    return 1;
  }
}

class _InventoryItemNameSummary {
  final String itemName;
  final int totalPieces;
  final int availablePieces;
  final int soldPieces;
  final double totalWeight;
  final double availableWeight;
  final double soldWeight;

  const _InventoryItemNameSummary({
    required this.itemName,
    required this.totalPieces,
    required this.availablePieces,
    required this.soldPieces,
    required this.totalWeight,
    required this.availableWeight,
    required this.soldWeight,
  });

  bool get isSoldOut => totalPieces > 0 && availablePieces <= 0;
  int get statusRank {
    if (availablePieces > 0) return 0;
    if (isSoldOut) return 2;
    return 1;
  }
}
