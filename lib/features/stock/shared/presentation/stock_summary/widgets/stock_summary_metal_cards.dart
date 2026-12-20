part of '../stock_summary_screen.dart';

class _StockSummaryMetalCard extends StatelessWidget {
  final StockSummaryMetal metal;
  final VoidCallback onTap;

  const _StockSummaryMetalCard({
    required this.metal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final category = _stockCategoryFromMetal(metal.metal);
    final ui = stockMetalUiFor(category);

    return InventoryMetalSummaryCard(
      title: '${ui.title} Stock Summary',
      subtitle: _metalSummarySubtitle(category),
      primaryLabel: 'Opening Stock',
      primaryValue:
          '${metal.openingUnits} pcs | ${_summaryWeight(metal.openingWeight)} g',
      weightLabel: 'Closing Stock',
      weightValue:
          '${metal.closingUnits} pcs | ${_summaryWeight(metal.closingWeight)} g',
      actionLabel: 'Open ${ui.title} Summary',
      icon: ui.icon,
      logoAsset: ui.logoAsset,
      accent: ui.accent,
      surface: ui.softSurface,
      tint: ui.softTint,
      gradient: ui.gradient,
      textOnGradient: ui.textOnGradient,
      selected: false,
      onTap: onTap,
    );
  }
}

bool _hasMetalInventory(StockSummaryMetal metal) {
  return metal.openingUnits > 0 ||
      metal.inwardUnits > 0 ||
      metal.outwardUnits > 0 ||
      metal.restoredUnits > 0 ||
      metal.closingUnits > 0 ||
      metal.totalWeight > 0 ||
      metal.soldWeight > 0;
}

String _metalSummarySubtitle(StockCategory category) {
  switch (category) {
    case StockCategory.gold:
      return 'Opening, inward, outward and closing stock by gold purity grade.';
    case StockCategory.silver:
      return 'Opening, inward, outward and closing stock by silver item and grade.';
    case StockCategory.diamond:
      return 'Diamond inventory summary with item movement and closing stock.';
    case StockCategory.platinum:
      return 'Platinum stock summary with premium item movement and closing stock.';
    case StockCategory.antique:
    case StockCategory.other:
      return 'Custom stock summary with item movement and closing stock.';
  }
}

class _GradeSummaryPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<StockSummaryGrade> grades;
  final VoidCallback? onBack;
  final ValueChanged<String>? onOpen;

  const _GradeSummaryPanel({
    this.title = 'Purity Breakdown',
    this.subtitle = 'Purity-wise available stock snapshot.',
    required this.grades,
    this.onBack,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final visibleGrades = grades.where(_hasGradeInventory).toList();
    return _SummaryPanel(
      title: title,
      subtitle: subtitle,
      icon: Icons.verified_rounded,
      action: onBack == null
          ? null
          : _PanelActionButton(
              label: 'Back to Metals',
              icon: Icons.arrow_back_rounded,
              onTap: onBack!,
            ),
      child: visibleGrades.isEmpty
          ? const _SummaryEmptyState(message: 'No purity stock found yet.')
          : LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth >= 960
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final grade in visibleGrades)
                      SizedBox(
                        width: cardWidth,
                        child: _StockSummaryGradeCard(
                          grade: grade,
                          onTap: () => onOpen?.call(grade.gradeLabel),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _StockSummaryGradeCard extends StatelessWidget {
  final StockSummaryGrade grade;
  final VoidCallback onTap;

  const _StockSummaryGradeCard({required this.grade, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final category = _stockCategoryFromMetal(grade.metal);
    final ui = stockMetalUiFor(category);

    return InventoryMetalSummaryCard(
      title: '${grade.gradeLabel} ${ui.title} Stock',
      subtitle:
          '${grade.closingUnits} available pcs | ${grade.soldUnits} sold pcs | grade-wise summary',
      primaryLabel: 'Opening Stock',
      primaryValue:
          '${grade.openingUnits} pcs | ${_summaryWeight(grade.openingWeight)} g',
      weightLabel: 'Closing Stock',
      weightValue:
          '${grade.closingUnits} pcs | ${_summaryWeight(grade.closingWeight)} g',
      actionLabel: 'Open Item Summary',
      icon: Icons.verified_rounded,
      logoAsset: ui.logoAsset,
      accent: ui.accent,
      surface: ui.softSurface,
      tint: ui.softTint,
      gradient: ui.gradient,
      textOnGradient: ui.textOnGradient,
      selected: false,
      onTap: onTap,
    );
  }
}

bool _hasGradeInventory(StockSummaryGrade grade) {
  return grade.openingUnits > 0 ||
      grade.inwardUnits > 0 ||
      grade.outwardUnits > 0 ||
      grade.restoredUnits > 0 ||
      grade.closingUnits > 0 ||
      grade.totalWeight > 0 ||
      grade.soldWeight > 0;
}

class _ItemSummaryCard extends StatelessWidget {
  final StockSummaryItem item;

  const _ItemSummaryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final accent = _metalAccent(item.metal);
    final statusAccent = item.stockStatus == 'Sold Out'
        ? InvColors.danger
        : item.stockStatus == 'Partially Sold'
            ? const Color(0xFFF59E0B)
            : InvColors.success;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SummaryIconBox(icon: _metalIcon(item.metal), accent: accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _titleCase(item.stockTitle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _summaryStrongStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _itemSubtitle(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _summaryMutedStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _BlockMetric(
                    width: width,
                    label: 'Available Weight',
                    value: '${_summaryWeight(item.availableWeight)} g',
                    icon: Icons.scale_rounded,
                    accent: InvColors.success,
                    background: InvColors.successBg,
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Sold Weight',
                    value: '${_summaryWeight(item.soldWeight)} g',
                    icon: Icons.point_of_sale_rounded,
                    accent: InvColors.danger,
                    background: InvColors.dangerBg,
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Total Weight',
                    value: '${_summaryWeight(item.totalWeight)} g',
                    icon: Icons.inventory_rounded,
                    accent: const Color(0xFF64748B),
                    background: const Color(0xFFEFF3F8),
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Actual Fine',
                    value: '${_summaryWeight(item.actualFine)} g',
                    icon: Icons.verified_rounded,
                    accent: InvColors.success,
                    background: InvColors.successBg,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFCF7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEADCC5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _FooterMetric(
                    label: 'Total Pcs',
                    value: '${item.totalPieces} pcs',
                  ),
                ),
                const _MetricDivider(),
                Expanded(
                  child: _FooterMetric(
                    label: 'Available',
                    value: '${item.availablePieces} pcs',
                    accent: InvColors.success,
                  ),
                ),
                const _MetricDivider(),
                Expanded(
                  child: _FooterMetric(
                    label: 'Sold',
                    value: '${item.soldPieces} pcs',
                    accent: item.soldPieces > 0
                        ? InvColors.danger
                        : InvColors.textDark,
                  ),
                ),
                const _MetricDivider(),
                Expanded(
                  child: _FooterMetric(
                    label: 'Status',
                    value: item.stockStatus,
                    accent: statusAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _metalAccent(String metal) {
  switch (metal.toLowerCase()) {
    case 'silver':
      return const Color(0xFF64748B);
    case 'diamond':
      return const Color(0xFF0EA5E9);
    case 'platinum':
      return const Color(0xFF475569);
    case 'gold':
      return InvColors.brandGold;
    default:
      return const Color(0xFF64748B);
  }
}

IconData _metalIcon(String metal) {
  switch (metal.toLowerCase()) {
    case 'silver':
      return Icons.circle_outlined;
    case 'diamond':
      return Icons.diamond_rounded;
    case 'platinum':
      return Icons.radio_button_checked_rounded;
    case 'gold':
      return Icons.workspace_premium_rounded;
    default:
      return Icons.inventory_2_rounded;
  }
}
