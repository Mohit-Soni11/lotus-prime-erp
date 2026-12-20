import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lotus_erp/features/stock/shared/domain/models/low_stock_alert/low_stock_alert_models.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/features/stock/shared/presentation/add_stock/stock_metal_ui.dart';
import 'package:lotus_erp/features/stock/shared/presentation/low_stock_alert/widgets/low_stock_alert_widgets.dart';
import 'package:lotus_erp/theme/stock/inventory/inventory_theme.dart';
part 'low_stock_smart_card_summary.dart';

class LowStockSmartCard extends StatefulWidget {
  final LowStockStockCard card;
  final String actionLabel;
  final String? titleOverride;
  final String? subtitleOverride;
  final bool selected;
  final bool alertMode;
  final VoidCallback? onTap;

  const LowStockSmartCard({
    super.key,
    required this.card,
    required this.actionLabel,
    this.titleOverride,
    this.subtitleOverride,
    this.selected = false,
    this.alertMode = false,
    this.onTap,
  });

  @override
  State<LowStockSmartCard> createState() => _LowStockSmartCardState();
}

class _LowStockSmartCardState extends State<LowStockSmartCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ui = stockMetalUiFor(StockCategory.fromLabel(widget.card.metalType));
    final riskColor = lowStockRiskColor(widget.card.riskLevel);
    final activeAlert = widget.alertMode && widget.card.requiresAction;
    final borderColor = widget.selected || _hovered
        ? ui.accent.withValues(alpha: 0.58)
        : activeAlert
            ? riskColor.withValues(alpha: 0.28)
            : ui.accent.withValues(alpha: 0.20);
    final shadowOpacity = widget.selected || _hovered ? 0.13 : 0.055;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.012 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(24),
            splashColor: ui.accent.withValues(alpha: 0.08),
            highlightColor: ui.accent.withValues(alpha: 0.04),
            child: Ink(
              decoration: BoxDecoration(
                color: activeAlert ? Colors.white : ui.softSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderColor, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: (activeAlert ? Colors.black : ui.accent)
                        .withValues(alpha: shadowOpacity),
                    blurRadius: activeAlert ? 16 : 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _CardVisual(ui: ui, card: widget.card),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.titleOverride ?? widget.card.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  color: InvColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.subtitleOverride ?? widget.card.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w700,
                                  color: InvColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        LowStockStatusPill(
                          label:
                              '${lowStockRiskLabel(widget.card.riskLevel)} | ${widget.card.ruleMode.toUpperCase()}',
                          color: riskColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (activeAlert)
                      _AlertStockMetrics(card: widget.card)
                    else if (widget.card.level == LowStockCardLevel.metal)
                      _MetalSummaryMetrics(card: widget.card)
                    else
                      _StockDetailMetrics(
                        card: widget.card,
                        accent: ui.accent,
                        softTint: ui.softTint,
                      ),
                    const SizedBox(height: 18),
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: widget.selected
                            ? ui.accent
                            : activeAlert
                                ? riskColor.withValues(alpha: 0.06)
                                : ui.accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: (activeAlert ? riskColor : ui.accent)
                              .withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.actionLabel,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: widget.selected
                                  ? Colors.white
                                  : activeAlert
                                      ? riskColor
                                      : ui.accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: widget.selected
                                ? Colors.white
                                : activeAlert
                                    ? riskColor
                                    : ui.accent,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertStockMetrics extends StatelessWidget {
  final LowStockStockCard card;

  const _AlertStockMetrics({required this.card});

  @override
  Widget build(BuildContext context) {
    final unit = _unitName(card.unitLabel, plural: false);
    final units = _unitName(card.unitLabel, plural: true);
    final metrics = [
      _AlertMetric(
        label: 'Total $units',
        value: _quantityValue(card.totalUnits, unit),
        icon: Icons.inventory_2_rounded,
        color: InvColors.brandGold,
      ),
      _AlertMetric(
        label: 'Available $units',
        value: _quantityValue(card.availableUnits, unit),
        icon: Icons.check_circle_rounded,
        color: InvColors.success,
      ),
      _AlertMetric(
        label: 'Sold $units',
        value: _quantityValue(card.soldUnits, unit),
        icon: Icons.point_of_sale_rounded,
        color: InvColors.danger,
      ),
      _AlertMetric(
        label: 'Current Weight',
        value: lowStockWeight(card.availableNetWeight),
        icon: Icons.scale_rounded,
        color: InvColors.textMuted,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        if (compact) {
          return Column(
            children: [
              for (final metric in metrics) ...[
                _AlertMetricTile(metric: metric),
                if (metric != metrics.last) const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _AlertMetricTile(metric: metrics[0])),
                const SizedBox(width: 10),
                Expanded(child: _AlertMetricTile(metric: metrics[1])),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _AlertMetricTile(metric: metrics[2])),
                const SizedBox(width: 10),
                Expanded(child: _AlertMetricTile(metric: metrics[3])),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AlertMetricTile extends StatelessWidget {
  final _AlertMetric metric;

  const _AlertMetricTile({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: metric.color.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(metric.icon, color: metric.color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metric.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: InvColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    metric.value,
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

class _AlertMetric {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _AlertMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}
