part of '../inventory_screen.dart';

extension _InventoryMetalGradeHeader on _InventoryMetalGradeScreenState {
  Widget _buildHeader(
    StockMetalUiData ui,
    List<_InventoryGradeSummary> grades,
  ) {
    final quantityMetricValue = _availableQuantityMixText(grades);
    final availableWeight = grades.fold<double>(
      0,
      (sum, grade) => sum + grade.netWeight,
    );
    final totalWeight = grades.fold<double>(
      0,
      (sum, grade) => sum + grade.netWeight + grade.soldWeight,
    );

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: ui.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ui.accent.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.42),
              ),
            ),
            child: Icon(ui.icon, color: ui.textOnGradient, size: 28),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.metal == StockCategory.silver
                      ? '${ui.title} Inventory Items'
                      : '${ui.title} Inventory Grades',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: ui.textOnGradient,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.metal == StockCategory.silver
                      ? 'Select an item to review available stock, company split, purity groups and batch movement.'
                      : widget.metal == StockCategory.gold
                          ? 'Select a gold purity grade to review item-wise stock, HUID status and batch movement.'
                          : 'Select a grade to review available stock, HUID status, fine weight and movement readiness.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ui.textOnGradient.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          _HeaderMetric(
            label: 'Available Quantity',
            value: quantityMetricValue,
            textColor: ui.textOnGradient,
          ),
          const SizedBox(width: 12),
          _HeaderMetric(
            label: 'Available Weight',
            value: _weightWithAdaptiveUnit(availableWeight),
            textColor: ui.textOnGradient,
          ),
          const SizedBox(width: 12),
          _HeaderMetric(
            label: 'Total Weight',
            value: _weightWithAdaptiveUnit(totalWeight),
            textColor: ui.textOnGradient,
          ),
        ],
      ),
    );
  }

  String _availableQuantityMixText(List<_InventoryGradeSummary> grades) {
    final totalsByUnit = <String, double>{};
    for (final grade in grades) {
      if (grade.isSoldOut || grade.availableDisplayQuantity <= 0.0001) {
        continue;
      }
      final unitLabel = grade.quantityUnitLabel.trim().isEmpty
          ? 'pcs'
          : grade.quantityUnitLabel.trim().toLowerCase();
      totalsByUnit.update(
        unitLabel,
        (value) => value + grade.availableDisplayQuantity,
        ifAbsent: () => grade.availableDisplayQuantity,
      );
    }

    if (totalsByUnit.isEmpty) return '0 pcs';

    final entries = totalsByUnit.entries.toList()
      ..sort((a, b) {
        final order = {
          'packet': 0,
          'packets': 0,
          'pair': 1,
          'pairs': 1,
          'pcs': 2,
          'piece': 2,
          'pieces': 2,
          'set': 3,
          'sets': 3,
        };
        final left = order[a.key] ?? 99;
        final right = order[b.key] ?? 99;
        if (left != right) return left.compareTo(right);
        return a.key.compareTo(b.key);
      });

    final visible = entries
        .take(3)
        .map((entry) => _inventoryDisplayQuantityText(entry.value, entry.key))
        .toList();
    if (entries.length > 3) {
      visible.add('+${entries.length - 3} more');
    }
    return visible.join(' / ');
  }
}
