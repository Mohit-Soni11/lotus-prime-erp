part of '../inventory_screen.dart';

class _SilverGradeBreakdownList extends StatelessWidget {
  final List<_SilverGradeSummary> grades;
  final Color accent;
  final String Function(double value) weightFormatter;

  const _SilverGradeBreakdownList({
    required this.grades,
    required this.accent,
    required this.weightFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final grade in grades) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.14)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        grade.gradeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: InvColors.textDark,
                        ),
                      ),
                    ),
                    Text(
                      '${_inventoryDisplayQuantityText(grade.soldDisplayUnits, grade.quantityUnitLabel)} sold',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: grade.soldPieces > 0
                            ? const Color(0xFFEF4444)
                            : InvColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  grade.itemNamePreview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: InvColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _SilverBreakdownMetric(
                        label: 'Base Purity',
                        value:
                            '${_formatInventoryPercent(grade.purityPercent)}%',
                        accent: const Color(0xFF0F766E),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SilverBreakdownMetric(
                        label: 'Wastage',
                        value:
                            '${_formatInventoryPercent(grade.wastagePercent)}%',
                        accent: const Color(0xFFB45309),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SilverBreakdownMetric(
                        label: 'Valuation Purity',
                        value:
                            '${_formatInventoryPercent(grade.valuationPurityPercent)}%',
                        accent: accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (grade != grades.last) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _SilverBreakdownPill extends StatelessWidget {
  final String label;
  final Color accent;

  const _SilverBreakdownPill({
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: accent,
        ),
      ),
    );
  }
}

class _SilverBreakdownMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _SilverBreakdownMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: InvColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _SilverCompanySummary {
  final String companyName;
  final List<_SilverGradeSummary> grades;
  final String quantityUnitLabel;
  final int totalPieces;
  final int availablePieces;
  final double totalDisplayUnits;
  final double availableDisplayUnits;
  final double soldDisplayUnits;
  final double totalWeight;
  final double availableWeight;
  final Set<String> itemNames;

  const _SilverCompanySummary({
    required this.companyName,
    required this.grades,
    required this.quantityUnitLabel,
    required this.totalPieces,
    required this.availablePieces,
    required this.totalDisplayUnits,
    required this.availableDisplayUnits,
    required this.soldDisplayUnits,
    required this.totalWeight,
    required this.availableWeight,
    required this.itemNames,
  });

  String get itemNamePreview {
    if (itemNames.isEmpty) return 'No item names recorded';
    final preview = itemNames.take(3).join(', ');
    if (itemNames.length <= 3) return preview;
    return '$preview +${itemNames.length - 3} more';
  }

  int get soldPieces => (totalPieces - availablePieces).clamp(0, totalPieces);

  double get soldWeight =>
      (totalWeight - availableWeight).clamp(0.0, totalWeight);

  static List<_SilverCompanySummary> buildFromBatches(
    List<_InventoryBatchGroup> batches,
  ) {
    final accumulators = <String, _SilverCompanyAccumulator>{};
    for (final batch in batches) {
      for (final unit in batch.units) {
        final companyName = _silverCompanyName(unit);
        final key = companyName.toLowerCase();
        accumulators
            .putIfAbsent(key, () => _SilverCompanyAccumulator(companyName))
            .add(unit);
      }
    }

    final companies =
        accumulators.values.map((entry) => entry.toSummary()).toList()
          ..sort((a, b) {
            final available = b.availablePieces.compareTo(a.availablePieces);
            if (available != 0) return available;
            return a.companyName.compareTo(b.companyName);
          });
    return companies;
  }
}

class _SilverCompanyAccumulator {
  final String companyName;
  final Map<String, _SilverGradeAccumulator> grades =
      <String, _SilverGradeAccumulator>{};
  final Set<String> itemNames = <String>{};
  int totalPieces = 0;
  int availablePieces = 0;
  double totalDisplayUnits = 0;
  double availableDisplayUnits = 0;
  double soldDisplayUnits = 0;
  double totalWeight = 0;
  double availableWeight = 0;
  final Set<String> unitLabels = <String>{};

  _SilverCompanyAccumulator(this.companyName);

  void add(_InventoryGradeUnit unit) {
    final gradeLabel = _silverGradeLabel(unit);
    grades
        .putIfAbsent(
          gradeLabel.toLowerCase(),
          () => _SilverGradeAccumulator(gradeLabel),
        )
        .add(unit);

    final itemName = unit.itemName.trim();
    if (itemName.isNotEmpty) itemNames.add(_titleCase(itemName));
    final unitLabel = _inventoryQuantityUnitLabel(unit);
    unitLabels.add(unitLabel);
    totalPieces += unit.totalPieces;
    availablePieces += unit.availablePieces;
    totalDisplayUnits += _inventoryTotalDisplayUnits(unit);
    availableDisplayUnits += _inventoryAvailableDisplayUnits(unit);
    soldDisplayUnits += _inventorySoldDisplayUnits(unit);
    totalWeight += unit.totalNetWeight;
    availableWeight += unit.availableNetWeight;
  }

  _SilverCompanySummary toSummary() {
    final gradeList = grades.values.map((entry) => entry.toSummary()).toList()
      ..sort((a, b) {
        final available = b.availablePieces.compareTo(a.availablePieces);
        if (available != 0) return available;
        return a.gradeLabel.compareTo(b.gradeLabel);
      });
    return _SilverCompanySummary(
      companyName: companyName,
      grades: gradeList,
      quantityUnitLabel: _inventoryAggregateUnitLabel(unitLabels),
      totalPieces: totalPieces,
      availablePieces: availablePieces,
      totalDisplayUnits: totalDisplayUnits,
      availableDisplayUnits: availableDisplayUnits,
      soldDisplayUnits: soldDisplayUnits,
      totalWeight: totalWeight,
      availableWeight: availableWeight,
      itemNames: itemNames,
    );
  }
}

class _SilverGradeSummary {
  final String gradeLabel;
  final String quantityUnitLabel;
  final int totalPieces;
  final int availablePieces;
  final double totalDisplayUnits;
  final double availableDisplayUnits;
  final double soldDisplayUnits;
  final double totalWeight;
  final double availableWeight;
  final double purityPercent;
  final double wastagePercent;
  final Set<String> itemNames;

  const _SilverGradeSummary({
    required this.gradeLabel,
    required this.quantityUnitLabel,
    required this.totalPieces,
    required this.availablePieces,
    required this.totalDisplayUnits,
    required this.availableDisplayUnits,
    required this.soldDisplayUnits,
    required this.totalWeight,
    required this.availableWeight,
    required this.purityPercent,
    required this.wastagePercent,
    required this.itemNames,
  });

  String get itemNamePreview {
    if (itemNames.isEmpty) return 'No item names recorded';
    final preview = itemNames.take(3).join(', ');
    if (itemNames.length <= 3) return preview;
    return '$preview +${itemNames.length - 3} more';
  }

  int get soldPieces => (totalPieces - availablePieces).clamp(0, totalPieces);

  double get soldWeight =>
      (totalWeight - availableWeight).clamp(0.0, totalWeight);

  double get valuationPurityPercent => purityPercent + wastagePercent;
}

class _SilverGradeAccumulator {
  final String gradeLabel;
  final Set<String> itemNames = <String>{};
  int totalPieces = 0;
  int availablePieces = 0;
  double totalDisplayUnits = 0;
  double availableDisplayUnits = 0;
  double soldDisplayUnits = 0;
  double totalWeight = 0;
  double availableWeight = 0;
  final Set<String> unitLabels = <String>{};
  double valuationWeight = 0;
  double weightedPurityPercent = 0;
  double weightedWastagePercent = 0;

  _SilverGradeAccumulator(this.gradeLabel);

  void add(_InventoryGradeUnit unit) {
    final itemName = unit.itemName.trim();
    if (itemName.isNotEmpty) itemNames.add(_titleCase(itemName));
    final unitLabel = _inventoryQuantityUnitLabel(unit);
    unitLabels.add(unitLabel);
    totalPieces += unit.totalPieces;
    availablePieces += unit.availablePieces;
    totalDisplayUnits += _inventoryTotalDisplayUnits(unit);
    availableDisplayUnits += _inventoryAvailableDisplayUnits(unit);
    soldDisplayUnits += _inventorySoldDisplayUnits(unit);
    totalWeight += unit.totalNetWeight;
    availableWeight += unit.availableNetWeight;
    final profileWeight = unit.totalNetWeight > 0 ? unit.totalNetWeight : 1.0;
    valuationWeight += profileWeight;
    weightedPurityPercent += unit.purityPercent * profileWeight;
    weightedWastagePercent += unit.wastagePercent * profileWeight;
  }

  _SilverGradeSummary toSummary() {
    final divisor = valuationWeight <= 0 ? 1.0 : valuationWeight;
    return _SilverGradeSummary(
      gradeLabel: gradeLabel,
      quantityUnitLabel: _inventoryAggregateUnitLabel(unitLabels),
      totalPieces: totalPieces,
      availablePieces: availablePieces,
      totalDisplayUnits: totalDisplayUnits,
      availableDisplayUnits: availableDisplayUnits,
      soldDisplayUnits: soldDisplayUnits,
      totalWeight: totalWeight,
      availableWeight: availableWeight,
      purityPercent: weightedPurityPercent / divisor,
      wastagePercent: weightedWastagePercent / divisor,
      itemNames: itemNames,
    );
  }
}

String _silverCompanyName(_InventoryGradeUnit unit) {
  final companyName = unit.companyName.trim();
  if (companyName.isNotEmpty) return _titleCase(companyName);
  return 'Unbranded Silver';
}

String _silverGradeLabel(_InventoryGradeUnit unit) {
  if (unit.purityPercent > 0) {
    return '${_formatInventoryPercent(unit.purityPercent)}%';
  }
  return 'Custom Grade';
}
