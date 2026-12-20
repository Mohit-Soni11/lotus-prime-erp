part of '../new_girvi_screen.dart';

class _MetalWeightSummary {
  const _MetalWeightSummary({
    required this.metal,
    required this.pieces,
    required this.gross,
    required this.less,
    required this.net,
  });

  final MetalType metal;
  final int pieces;
  final double gross;
  final double less;
  final double net;
}

class _PledgedLedgerBottomBar extends StatelessWidget {
  const _PledgedLedgerBottomBar({
    required this.totalItems,
    required this.totalPieces,
    required this.summaries,
    required this.onAdd,
  });

  final int totalItems;
  final int totalPieces;
  final List<_MetalWeightSummary> summaries;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: GirviColors.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 860;
          final addButton = _LedgerAddButton(onTap: onAdd);
          final totals = _PledgedLedgerMetric(
            label: 'ITEMS / PCS',
            value: '$totalItems / $totalPieces',
            color: GirviColors.success,
          );
          final summaryChips = summaries
              .map((summary) => _MetalWeightSummaryChip(summary: summary))
              .toList();

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    addButton,
                    const SizedBox(width: 10),
                    Expanded(child: totals),
                  ],
                ),
                if (summaryChips.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: summaryChips,
                  ),
                ],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              addButton,
              const SizedBox(width: 10),
              SizedBox(width: 208, child: totals),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: summaryChips,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PledgedLedgerMetric extends StatelessWidget {
  const _PledgedLedgerMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: color,
                  size: 13,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.manrope(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _WeightMiniText(
                  label: 'Items',
                  value: value.split('/').first.trim(),
                ),
              ),
              Expanded(
                child: _WeightMiniText(
                  label: 'Pieces',
                  value: value.split('/').last.trim(),
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetalWeightSummaryChip extends StatelessWidget {
  const _MetalWeightSummaryChip({required this.summary});

  final _MetalWeightSummary summary;

  @override
  Widget build(BuildContext context) {
    final accent = _pledgedMetalAccent(summary.metal);
    return Container(
      width: 208,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  GirviIcons.itemDetails,
                  color: accent,
                  size: 13,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${summary.metal.displayName.toUpperCase()} TOTAL',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                summary.pieces == 1 ? '1 piece' : '${summary.pieces} pieces',
                style: GoogleFonts.manrope(
                  color: accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _WeightMiniText(
                  label: 'Gross',
                  value: _formatSmartWeight(summary.gross),
                ),
              ),
              Expanded(
                child: _WeightMiniText(
                  label: 'Less',
                  value: _formatSmartWeight(summary.less),
                ),
              ),
              Expanded(
                child: _WeightMiniText(
                  label: 'Net',
                  value: _formatSmartWeight(summary.net),
                  color: GirviColors.brandGold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightMiniText extends StatelessWidget {
  const _WeightMiniText({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GirviStyles.caption.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: color ?? GirviColors.textDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
