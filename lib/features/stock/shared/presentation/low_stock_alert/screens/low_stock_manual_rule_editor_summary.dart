part of 'low_stock_manual_rule_editor_screen.dart';

class _EditorHero extends StatelessWidget {
  final String metalType;
  final LowStockStockCard? stockCard;
  final bool isManual;

  const _EditorHero({
    required this.metalType,
    required this.stockCard,
    required this.isManual,
  });

  @override
  Widget build(BuildContext context) {
    final ui = stockMetalUiFor(StockCategory.fromLabel(metalType));
    final title = isManual ? 'Manual Alert Override' : 'Set Alert Rule';
    final subtitle = stockCard == null
        ? 'Create a custom low-stock rule for a metal, grade or item.'
        : 'Define red, yellow and green levels for ${stockCard!.title}.';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ui.softTint.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ui.accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: ui.gradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: ui.accent.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(ui.icon, color: ui.textOnGradient, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: InvColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: InvColors.textBody,
                  ),
                ),
              ],
            ),
          ),
          LowStockStatusPill(
            label: isManual ? 'MANUAL' : 'LIVE STOCK',
            color: isManual ? InvColors.brandGold : InvColors.success,
          ),
        ],
      ),
    );
  }
}

class _SelectedStockSummary extends StatelessWidget {
  final LowStockStockCard card;

  const _SelectedStockSummary({required this.card});

  @override
  Widget build(BuildContext context) {
    final unit = _unitName(card.unitLabel, plural: false);
    final units = _unitName(card.unitLabel, plural: true);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        final tiles = [
          _SummaryTile(
            label: 'Total $units',
            value: _quantity(card.totalUnits, unit),
            icon: Icons.inventory_2_rounded,
            color: InvColors.brandGold,
          ),
          _SummaryTile(
            label: 'Available $units',
            value: _quantity(card.availableUnits, unit),
            icon: Icons.check_circle_rounded,
            color: InvColors.success,
          ),
          _SummaryTile(
            label: 'Sold $units',
            value: _quantity(card.soldUnits, unit),
            icon: Icons.point_of_sale_rounded,
            color: InvColors.danger,
          ),
          _SummaryTile(
            label: 'Current Weight',
            value: lowStockWeight(card.availableNetWeight),
            icon: Icons.scale_rounded,
            color: InvColors.textMuted,
          ),
        ];
        if (compact) {
          return Column(
            children: [
              for (final tile in tiles) ...[
                tile,
                if (tile != tiles.last) const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Row(
          children: [
            for (final tile in tiles) ...[
              Expanded(child: tile),
              if (tile != tiles.last) const SizedBox(width: 10),
            ],
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: InvStyles.cardLabel),
                const SizedBox(height: 4),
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
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: InvColors.textDark,
        ),
      ),
    );
  }
}

class _TargetNote extends StatelessWidget {
  final String totalPcs;
  final String yellowPcs;
  final String redPcs;
  final String unitLabel;

  const _TargetNote({
    required this.totalPcs,
    required this.yellowPcs,
    required this.redPcs,
    required this.unitLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FFFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: InvColors.success.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_rounded, color: InvColors.success),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Green target $totalPcs $unitLabel is the full stock level to maintain. '
              'Yellow starts at $yellowPcs $unitLabel, Red starts at $redPcs $unitLabel.',
              style: GoogleFonts.inter(
                color: InvColors.textDark,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _quantity(int value, String unit) => '$value $unit';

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
