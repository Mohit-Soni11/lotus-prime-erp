class StockUnitHistoryEvent {
  final String movementType;
  final String title;
  final String sourceNumber;
  final String partyName;
  final int quantityDelta;
  final double grossWeightDelta;
  final double netWeightDelta;
  final double fineWeightDelta;
  final DateTime? occurredAt;
  final String note;

  const StockUnitHistoryEvent({
    required this.movementType,
    required this.title,
    required this.sourceNumber,
    required this.partyName,
    required this.quantityDelta,
    required this.grossWeightDelta,
    required this.netWeightDelta,
    required this.fineWeightDelta,
    required this.occurredAt,
    required this.note,
  });

  bool get isInbound => movementType.toUpperCase() == 'IN';
  bool get isSale => movementType.toUpperCase() == 'SALE';
  bool get isRestore => movementType.toUpperCase() == 'SALE_RESTORE';

  String get businessStatus {
    if (isInbound) return 'Stock Added';
    if (isSale) return 'Sold';
    if (isRestore) return 'Restored';
    return title.trim().isEmpty ? 'Stock Movement' : title.trim();
  }

  String get sourceLabel {
    if (sourceNumber.trim().isNotEmpty) return sourceNumber.trim();
    return 'Not recorded';
  }

  String get partyLabel {
    if (partyName.trim().isNotEmpty) return partyName.trim();
    return 'Not recorded';
  }
}
