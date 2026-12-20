part of '../inventory_screen.dart';

typedef _InventoryGradeUnit = InventoryGradeUnit;
typedef _InventoryGradeSummary = InventoryGradeSummary;
typedef _InventoryGradeAvailableInfo = InventoryGradeAvailableInfo;

extension _GradeSummaryDisplay on InventoryGradeSummary {
  bool get isSoldOut =>
      totalDisplayQuantity > 0 && availableDisplayQuantity <= 0.0001;
  bool get isPartiallySold => !isSoldOut && soldDisplayQuantity > 0.0001;

  double get totalDisplayQuantity {
    if (totalDisplayUnits > 0) return totalDisplayUnits;
    if (quantityUnitLabel == 'packet' && totalSets > 0) {
      return totalSets.toDouble();
    }
    return _inventoryGradeDisplayQuantity(totalPieces, quantityUnitLabel);
  }

  double get availableDisplayQuantity {
    if (totalDisplayUnits > 0) return availableDisplayUnits;
    if (quantityUnitLabel == 'packet' && totalSets > 0) {
      return availableSets.clamp(0, totalSets).toDouble();
    }
    return _inventoryGradeDisplayQuantity(availablePieces, quantityUnitLabel);
  }

  double get soldDisplayQuantity {
    if (totalDisplayUnits > 0) return soldDisplayUnits;
    return (totalDisplayQuantity - availableDisplayQuantity)
        .clamp(0.0, totalDisplayQuantity)
        .toDouble();
  }

  String get availableQuantityLabel => _inventoryDisplayQuantityText(
      availableDisplayQuantity, quantityUnitLabel);

  String get soldQuantityLabel =>
      _inventoryDisplayQuantityText(soldDisplayQuantity, quantityUnitLabel);

  String get unitBalanceLabel =>
      '${_quantityNumber(availableDisplayQuantity)}/${_quantityNumber(totalDisplayQuantity)} ${_inventoryQuantityUnitName(quantityUnitLabel, plural: true).toLowerCase()}';

  String get statusLabel {
    if (isSoldOut) return 'Sold Out';
    if (isPartiallySold) return 'Partially Sold';
    return 'Ready Stock';
  }
}

enum _InventoryGroupKind { grade, company, item }

String _inventoryGradeTitle(StockCategory metal, String gradeLabel) {
  final ui = stockMetalUiFor(metal);
  final parts = _inventoryGroupParts(gradeLabel);
  final label = parts.label.trim();
  if (label.isEmpty || label.toLowerCase() == 'custom grade') {
    return 'Custom ${ui.title} Stock';
  }
  if (metal == StockCategory.gold) {
    return '${_inventoryGoldGradeText(parts.label)} Gold Stock';
  }
  if (metal == StockCategory.silver) {
    final unitLabel = _inventoryGroupUnitLabel(gradeLabel);
    final unitText = unitLabel == null
        ? ''
        : ' ${_inventoryQuantityUnitName(unitLabel, plural: false)}';
    return '${_titleCase(label)}$unitText Silver Stock';
  }
  return '$label ${ui.title} Stock';
}

String _inventoryGradeSubtitle(StockCategory metal, String gradeLabel,
    int availableUnits, int totalUnits, int companyCount, int purityGroupCount,
    [String? availableQuantityLabel]) {
  final ui = stockMetalUiFor(metal);
  final parts = _inventoryGroupParts(gradeLabel);
  if (metal == StockCategory.gold) {
    final gradeText = _inventoryGoldGradeText(parts.label);
    return '$gradeText gold - ${availableQuantityLabel ?? '$availableUnits pcs'} available';
  }
  if (metal == StockCategory.silver) {
    final companyText =
        companyCount <= 1 ? '$companyCount company' : '$companyCount companies';
    final gradeText = purityGroupCount <= 1
        ? '$purityGroupCount grade'
        : '$purityGroupCount grades';
    return '${availableQuantityLabel ?? '$availableUnits pcs'} available - $companyText - $gradeText';
  }
  final purity = _inventoryGradePurityPercent(parts.label);
  final purityText = purity == null
      ? parts.label
      : '${_formatInventoryPercent(purity)}% ${ui.title.toLowerCase()} purity';
  return '$purityText - $availableUnits available items';
}

double _inventoryGradeDisplayQuantity(int pieces, String unitLabel) {
  final quantity = pieces.toDouble();
  return switch (unitLabel) {
    'pair' => quantity,
    _ => quantity,
  };
}

({String label, _InventoryGroupKind kind}) _inventoryGroupParts(String value) {
  final parts = value.split('|GROUP|');
  if (parts.length < 2) {
    final label = _inventoryGroupBaseLabel(value);
    return (label: label, kind: _InventoryGroupKind.grade);
  }
  final type = parts.first.trim().toLowerCase();
  final label = _inventoryGroupBaseLabel(parts.sublist(1).join('|GROUP|'));
  return (
    label: label,
    kind: type == 'company'
        ? _InventoryGroupKind.company
        : type == 'item'
            ? _InventoryGroupKind.item
            : _InventoryGroupKind.grade,
  );
}

String _inventoryGroupBaseLabel(String value) {
  return value
      .replaceFirst(RegExp(r'\|UNIT\|[^|]+$', caseSensitive: false), '')
      .trim();
}

String? _inventoryGroupUnitLabel(String value) {
  final match = RegExp(r'\|UNIT\|([^|]+)$', caseSensitive: false)
      .firstMatch(value.trim());
  final label = match?.group(1)?.trim().toLowerCase();
  return label == null || label.isEmpty ? null : label;
}

String _inventoryGoldGradeText(String gradeLabel) {
  final raw = gradeLabel.trim();
  if (raw.isEmpty) return 'Custom Gold Grade';
  if (RegExp(r'\b\d+(?:\.\d+)?\s*KT\b', caseSensitive: false).hasMatch(raw)) {
    return raw.replaceAll(RegExp(r'\s+'), ' ').replaceAllMapped(
          RegExp(r'\bkt\b', caseSensitive: false),
          (_) => 'KT',
        );
  }
  final purity = _inventoryGradePurityPercent(raw);
  if (purity == null) return _titleCase(raw);
  final karat = (purity * 24 / 100).round();
  return '${karat}KT (${_formatInventoryPercent(_standardGoldPurity(karat, purity))}%)';
}

double _standardGoldPurity(int karat, double fallback) {
  switch (karat) {
    case 24:
      return 99.9;
    case 22:
      return 91.6;
    case 18:
      return 75;
    case 14:
      return 58.5;
    case 9:
      return 37.5;
    default:
      return fallback;
  }
}

double? _inventoryGradePurityPercent(String gradeLabel) {
  final raw = gradeLabel.trim();
  final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
  if (match == null) return null;
  final value = double.tryParse(match.group(1) ?? '');
  if (value == null || value <= 0) return null;
  if (value > 100 && value <= 1000) return value / 10;
  return value;
}

String _formatInventoryPercent(double value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 0.001) return rounded.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

String _titleCase(String value) => inventoryTitleCase(value);
