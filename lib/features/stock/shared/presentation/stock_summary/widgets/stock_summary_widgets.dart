part of '../stock_summary_screen.dart';

final _summaryWeightFormat = NumberFormat('##,##0.000', 'en_IN');
final _summaryDateFormat = DateFormat('dd MMM yyyy, hh:mm a');

class _StockSummaryHero extends StatelessWidget {
  final StockSummaryOverview overview;

  const _StockSummaryHero({required this.overview});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFF2B8), Color(0xFFD8B12E)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: InvColors.brandGold.withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
            ),
            child: const Icon(
              Icons.dashboard_customize_rounded,
              color: Color(0xFF7A5400),
              size: 30,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stock Summary',
                  style: GoogleFonts.manrope(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF2B1F05),
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Opening, inward, outward and closing stock in one owner-level inventory dashboard.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF4C3A12),
                  ),
                ),
              ],
            ),
          ),
          _HeroSummaryTile(
            label: 'Closing Stock',
            value: '${overview.closingUnits} pcs',
          ),
          const SizedBox(width: 12),
          _HeroSummaryTile(
            label: 'Total Weight',
            value: '${_summaryWeight(overview.totalWeight)} g',
          ),
          const SizedBox(width: 12),
          _HeroSummaryTile(
            label: 'Actual Fine',
            value: '${_summaryWeight(overview.closingFine)} g',
          ),
        ],
      ),
    );
  }
}

class _StockSummaryMetricGrid extends StatelessWidget {
  final StockSummaryOverview overview;

  const _StockSummaryMetricGrid({required this.overview});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        _SummaryMetricCard(
          title: 'Opening Stock',
          value: '${overview.openingUnits} pcs',
          subtitle: '${_summaryWeight(overview.openingWeight)} g',
          icon: Icons.lock_open_rounded,
          accent: const Color(0xFF64748B),
          background: const Color(0xFFEFF3F8),
        ),
        _SummaryMetricCard(
          title: 'Stock Added Today',
          value: '${overview.inwardUnits} pcs',
          subtitle: '${_summaryWeight(overview.inwardWeight)} g inward',
          icon: Icons.add_business_rounded,
          accent: InvColors.success,
          background: InvColors.successBg,
        ),
        _SummaryMetricCard(
          title: 'Stock Sold Today',
          value: '${overview.outwardUnits} pcs',
          subtitle: '${_summaryWeight(overview.outwardWeight)} g outward',
          icon: Icons.point_of_sale_rounded,
          accent: InvColors.danger,
          background: InvColors.dangerBg,
        ),
        _SummaryMetricCard(
          title: 'Stock Restored Today',
          value: '${overview.restoredUnits} pcs',
          subtitle: '${_summaryWeight(overview.restoredWeight)} g restored',
          icon: Icons.restore_rounded,
          accent: const Color(0xFF2563EB),
          background: const Color(0x142563EB),
        ),
        _SummaryMetricCard(
          title: 'Closing Stock',
          value: '${overview.closingUnits} pcs',
          subtitle: '${_summaryWeight(overview.closingWeight)} g available',
          icon: Icons.inventory_2_rounded,
          accent: InvColors.brandGold,
          background: InvColors.brandGoldLight,
        ),
        _SummaryMetricCard(
          title: 'Sold Inventory',
          value: '${overview.soldUnits} pcs',
          subtitle: '${_summaryWeight(overview.soldWeight)} g sold',
          icon: Icons.receipt_long_rounded,
          accent: const Color(0xFFF59E0B),
          background: const Color(0xFFFFF7E6),
        ),
      ],
    );
  }
}

class _ItemSummaryPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<StockSummaryItem> items;
  final VoidCallback? onBack;

  const _ItemSummaryPanel({
    this.title = 'Item-wise Stock Summary',
    this.subtitle =
        'Available stock, sold movement and weight status grouped by item.',
    required this.items,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return _SummaryPanel(
      title: title,
      subtitle: subtitle,
      icon: Icons.inventory_2_rounded,
      action: onBack == null
          ? null
          : _PanelActionButton(
              label: 'Back to Grades',
              icon: Icons.arrow_back_rounded,
              onTap: onBack!,
            ),
      child: items.isEmpty
          ? const _SummaryEmptyState(message: 'No item stock found yet.')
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
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: _ItemSummaryCard(item: item),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _MetalSummaryPanel extends StatelessWidget {
  final List<StockSummaryMetal> metals;
  final ValueChanged<String>? onOpen;

  const _MetalSummaryPanel({required this.metals, this.onOpen});

  @override
  Widget build(BuildContext context) {
    final smartMetals = metals.where(_hasMetalInventory).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (smartMetals.isEmpty) {
          return const _SummaryPanel(
            title: 'Metal-wise Stock Summary',
            subtitle: 'Stock summary will appear once inventory is available.',
            icon: Icons.category_rounded,
            child: _SummaryEmptyState(message: 'No metal stock found yet.'),
          );
        }

        final cardWidth = constraints.maxWidth >= 960
            ? (constraints.maxWidth - 16) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final metal in smartMetals)
              SizedBox(
                width: cardWidth,
                child: _StockSummaryMetalCard(
                  metal: metal,
                  onTap: () => onOpen?.call(metal.metal),
                ),
              ),
          ],
        );
      },
    );
  }
}
