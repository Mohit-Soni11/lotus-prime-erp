part of 'low_stock_smart_card.dart';

class _CardVisual extends StatelessWidget {
  final StockMetalUiData ui;
  final LowStockStockCard card;

  const _CardVisual({required this.ui, required this.card});

  @override
  Widget build(BuildContext context) {
    final icon = switch (card.level) {
      LowStockCardLevel.metal => ui.icon,
      LowStockCardLevel.grade => Icons.auto_awesome_mosaic_rounded,
      LowStockCardLevel.itemGroup => Icons.category_rounded,
      _ => Icons.inventory_2_outlined,
    };
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        gradient: ui.gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: ui.accent.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: card.level == LowStockCardLevel.metal && ui.logoAsset != null
          ? Image.asset(
              ui.logoAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(
                icon,
                color: ui.textOnGradient,
                size: 28,
              ),
            )
          : Icon(icon, color: ui.textOnGradient, size: 28),
    );
  }
}

class _MetalSummaryMetrics extends StatelessWidget {
  final LowStockStockCard card;

  const _MetalSummaryMetrics({required this.card});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final children = [
          _MetalMetricTile(
            icon: Icons.inventory_2_rounded,
            label: 'Total ${_unitName(card.unitLabel, plural: true)}',
            value: _quantityValue(
              card.totalUnits,
              _unitName(card.unitLabel, plural: false),
            ),
            accent: InvColors.brandGold,
            surface: InvColors.brandGoldLight,
          ),
          _MetalMetricTile(
            icon: Icons.check_circle_rounded,
            label: 'Available ${_unitName(card.unitLabel, plural: true)}',
            value: _quantityValue(
              card.availableUnits,
              _unitName(card.unitLabel, plural: false),
            ),
            accent: InvColors.success,
            surface: InvColors.successBg,
          ),
          _MetalMetricTile(
            icon: Icons.point_of_sale_rounded,
            label: 'Sold ${_unitName(card.unitLabel, plural: true)}',
            value: _quantityValue(
              card.soldUnits,
              _unitName(card.unitLabel, plural: false),
            ),
            accent: InvColors.danger,
            surface: InvColors.dangerBg,
          ),
          _MetalMetricTile(
            icon: Icons.scale_rounded,
            label: 'Current Weight',
            value: lowStockWeight(card.availableNetWeight),
            accent: InvColors.textMuted,
            surface: InvColors.bodyBg,
          ),
        ];
        if (compact) {
          return Column(
            children: [
              for (final child in children) ...[
                child,
                if (child != children.last) const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: children[0]),
                const SizedBox(width: 10),
                Expanded(child: children[1]),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: children[2]),
                const SizedBox(width: 10),
                Expanded(child: children[3]),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StockDetailMetrics extends StatelessWidget {
  final LowStockStockCard card;
  final Color accent;
  final Color softTint;

  const _StockDetailMetrics({
    required this.card,
    required this.accent,
    required this.softTint,
  });

  @override
  Widget build(BuildContext context) {
    final unit = _unitName(card.unitLabel, plural: false);
    final units = _unitName(card.unitLabel, plural: true);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Total $units',
                value: _quantityValue(card.totalUnits, unit),
                accent: accent,
                surface: softTint,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'Available $units',
                value: _quantityValue(card.availableUnits, unit),
                accent: InvColors.success,
                surface: InvColors.successBg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Sold $units',
                value: _quantityValue(card.soldUnits, unit),
                accent: InvColors.danger,
                surface: InvColors.dangerBg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'Current Weight',
                value: lowStockWeight(card.availableNetWeight),
                accent: accent,
                surface: softTint,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _quantityValue(int value, String unit) => '$value $unit';

String _unitName(String raw, {required bool plural}) {
  final unit = raw.trim().toLowerCase();
  switch (unit) {
    case 'pair':
      return plural ? 'pairs' : 'pair';
    case 'set':
      return plural ? 'sets' : 'set';
    case 'packet':
      return plural ? 'packets' : 'packet';
    case 'bulk':
      return 'bulk';
    case 'item':
      return plural ? 'items' : 'item';
    default:
      return 'pcs';
  }
}

class _MetalMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final Color surface;

  const _MetalMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 10),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: InvColors.textDark,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: InvColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final Color surface;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: InvColors.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: InvColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
