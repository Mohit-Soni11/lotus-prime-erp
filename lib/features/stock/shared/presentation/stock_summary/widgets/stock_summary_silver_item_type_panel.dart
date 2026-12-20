part of '../stock_summary_screen.dart';

class _SilverItemTypeSummaryPanel extends StatelessWidget {
  final List<StockSummaryItem> items;
  final VoidCallback? onBack;
  final ValueChanged<String> onOpen;

  const _SilverItemTypeSummaryPanel({
    required this.items,
    this.onBack,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final summaries = _SilverItemTypeSummary.buildFromItems(items)
        .where((summary) => summary.hasStock)
        .toList(growable: false);

    return _SummaryPanel(
      title: 'Silver Item Type Summary',
      subtitle: 'Available, sold and total stock arranged by silver item type.',
      icon: Icons.category_rounded,
      action: onBack == null
          ? null
          : _PanelActionButton(
              label: 'Back to Metals',
              icon: Icons.arrow_back_rounded,
              onTap: onBack!,
            ),
      child: summaries.isEmpty
          ? const _SummaryEmptyState(
              message: 'No silver item type stock found yet.')
          : LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth >= 960
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final summary in summaries)
                      SizedBox(
                        width: cardWidth,
                        child: _SilverItemTypeSummaryCard(
                          summary: summary,
                          onTap: () => onOpen(summary.itemType),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _SilverItemTypeSummaryCard extends StatelessWidget {
  final _SilverItemTypeSummary summary;
  final VoidCallback onTap;

  const _SilverItemTypeSummaryCard({
    required this.summary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ui = stockMetalUiFor(StockCategory.silver);

    return InventoryMetalSummaryCard(
      title: '${summary.itemType} Silver Stock',
      subtitle:
          '${summary.gradeCount} grades | ${summary.companyGroupCount} company groups | ${summary.itemNameCount} item names',
      primaryLabel: 'Closing Stock',
      primaryValue:
          '${summary.availablePieces} pcs | ${_summaryWeight(summary.availableWeight)} g',
      weightLabel: 'Total Stock',
      weightValue:
          '${summary.totalPieces} pcs | ${_summaryWeight(summary.totalWeight)} g',
      actionLabel: 'Open ${summary.itemType} Summary',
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

class _SilverItemTypeDetailPanel extends StatelessWidget {
  final String itemType;
  final List<StockSummaryItem> items;
  final VoidCallback onBack;

  const _SilverItemTypeDetailPanel({
    required this.itemType,
    required this.items,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final summaries = _SilverItemTypeGradeSummary.buildFromItems(items)
        .where((summary) => summary.hasStock)
        .toList(growable: false);

    return _SummaryPanel(
      title: '$itemType Silver Details',
      subtitle: 'Grade, company and movement status for this silver item type.',
      icon: Icons.account_tree_rounded,
      action: _PanelActionButton(
        label: 'Back to Item Types',
        icon: Icons.arrow_back_rounded,
        onTap: onBack,
      ),
      child: summaries.isEmpty
          ? const _SummaryEmptyState(
              message: 'No stock found for this silver item type.')
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1480
                    ? 3
                    : constraints.maxWidth >= 980
                        ? 2
                        : 1;
                const spacing = 14.0;
                final width =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final summary in summaries)
                      SizedBox(
                        width: width,
                        child: _SilverItemTypeGradeCard(summary: summary),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _SilverItemTypeGradeCard extends StatelessWidget {
  final _SilverItemTypeGradeSummary summary;

  const _SilverItemTypeGradeCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF64748B);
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
              const _SummaryIconBox(
                icon: Icons.verified_rounded,
                accent: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${summary.gradeLabel} Silver',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _summaryStrongStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.subtitle,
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
                    label: 'Available',
                    value:
                        '${summary.availablePieces} pcs | ${_summaryWeight(summary.availableWeight)} g',
                    icon: Icons.inventory_2_rounded,
                    accent: InvColors.success,
                    background: InvColors.successBg,
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Sold',
                    value:
                        '${summary.soldPieces} pcs | ${_summaryWeight(summary.soldWeight)} g',
                    icon: Icons.point_of_sale_rounded,
                    accent: InvColors.danger,
                    background: InvColors.dangerBg,
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Total Stock',
                    value:
                        '${summary.totalPieces} pcs | ${_summaryWeight(summary.totalWeight)} g',
                    icon: Icons.scale_rounded,
                    accent: accent,
                    background: const Color(0xFFEFF3F8),
                  ),
                  _BlockMetric(
                    width: width,
                    label: 'Actual Fine',
                    value: '${_summaryWeight(summary.actualFine)} g',
                    icon: Icons.workspace_premium_rounded,
                    accent: InvColors.brandGold,
                    background: InvColors.brandGoldLight,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _SilverCompanyStrip(companies: summary.companyNames),
        ],
      ),
    );
  }
}
