part of 'metal_costing_hub_screen.dart';

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// METAL CARD (animated hover â€” exact BillingSetup HubCard pattern)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _MetalCard extends StatefulWidget {
  final _MetalMeta meta;
  final MetalSummary? summary;
  final String Function(double) fmtAmount;
  final VoidCallback onTap;

  const _MetalCard({
    required this.meta,
    required this.summary,
    required this.fmtAmount,
    required this.onTap,
  });

  @override
  State<_MetalCard> createState() => _MetalCardState();
}

class _MetalCardState extends State<_MetalCard>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _arrow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.025)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _arrow = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onEnter(_) {
    setState(() => _hovered = true);
    _ctrl.forward();
  }

  void _onExit(_) {
    setState(() => _hovered = false);
    _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.meta.accent;
    final summary = widget.summary;
    final total = summary?.totalProfit1 ?? 0.0;
    final pCount = summary?.purities.length ?? 0;
    final iCount = summary?.allItems.length ?? 0;

    return MouseRegion(
      onEnter: _onEnter,
      onExit: _onExit,
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(18),
            decoration: MetalCostingStyles.metalCard(
              accent: color,
              hovered: _hovered,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // â”€â”€ Top: icon + purity count badge â”€â”€
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: _hovered ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color:
                                color.withValues(alpha: _hovered ? 0.4 : 0.2)),
                      ),
                      child: Icon(widget.meta.icon, size: 22, color: color),
                    ),
                    if (pCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: color.withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          '$pCount purity',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // â”€â”€ Bottom: name + profit + analyse arrow â”€â”€
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 150),
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _hovered ? color : MetalCostingColors.textDark,
                      ),
                      child: Text(widget.meta.label),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      iCount > 0
                          ? '$iCount items Â· ${widget.fmtAmount(total)} profit'
                          : 'No items in stock',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: MetalCostingColors.textMuted,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    AnimatedBuilder(
                      animation: _arrow,
                      builder: (_, __) => Row(
                        children: [
                          Opacity(
                            opacity: 0.4 + (_arrow.value * 0.6),
                            child: Text(
                              MetalCostingStrings.configure,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Transform.translate(
                            offset: Offset((-1 + _arrow.value) * 4, 0),
                            child: Icon(
                              MetalCostingIcons.navArrow,
                              size: 11,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ValuationActionCard extends StatefulWidget {
  final VoidCallback onTap;

  const _ValuationActionCard({required this.onTap});

  @override
  State<_ValuationActionCard> createState() => _ValuationActionCardState();
}

class _ValuationActionCardState extends State<_ValuationActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    const accent = MetalCostingColors.goldBrand;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(18),
          decoration: MetalCostingStyles.metalCard(
            accent: accent,
            hovered: _hovered,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: _hovered ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: _hovered ? 0.45 : 0.22),
                  ),
                ),
                child: const Icon(
                  Icons.price_check_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stock Cost Audit',
                      style: MetalCostingStyles.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Available stock cost, valuation fine and sold profit audit.',
                      style: MetalCostingStyles.cardSubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: _hovered ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      MetalCostingIcons.navArrow,
                      color: accent,
                      size: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Export _MetalMeta so purity screen can use it
typedef MetalCardMeta = _MetalMeta;
