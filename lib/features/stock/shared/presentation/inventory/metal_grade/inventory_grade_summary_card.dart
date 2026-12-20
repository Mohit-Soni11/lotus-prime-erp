part of '../inventory_screen.dart';

class _InventoryGradeSummaryCard extends StatefulWidget {
  final _InventoryGradeSummary grade;
  final StockMetalUiData ui;
  final bool selected;
  final VoidCallback onTap;

  const _InventoryGradeSummaryCard({
    required this.grade,
    required this.ui,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_InventoryGradeSummaryCard> createState() =>
      _InventoryGradeSummaryCardState();
}

class _InventoryGradeSummaryCardState
    extends State<_InventoryGradeSummaryCard> {
  bool _hovered = false;
  bool _showInformation = false;

  @override
  Widget build(BuildContext context) {
    final title = _inventoryGradeTitle(
      widget.ui.category,
      widget.grade.gradeLabel,
    );
    final subtitle = _inventoryGradeSubtitle(
      widget.ui.category,
      widget.grade.gradeLabel,
      widget.grade.availablePieces,
      widget.grade.totalPieces,
      widget.grade.companyCount,
      widget.grade.purityGroupCount,
      widget.grade.availableQuantityLabel,
    );
    final borderColor = widget.selected
        ? widget.ui.accent
        : _hovered
            ? widget.ui.accent.withValues(alpha: 0.55)
            : InvColors.cardBorder;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.012 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(24),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: borderColor, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: widget.ui.accent.withValues(
                    alpha: widget.selected ? 0.16 : 0.08,
                  ),
                  blurRadius: widget.selected ? 24 : 16,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: widget.ui.gradient,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: widget.ui.accent.withValues(alpha: 0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.ui.icon,
                        color: widget.ui.textOnGradient,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: InvColors.textDark,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: InvColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: widget.selected
                            ? widget.ui.accent
                            : widget.ui.softTint.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.selected
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        color:
                            widget.selected ? Colors.white : widget.ui.accent,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _GradeMetricTile(
                        label: 'Gross Weight',
                        value: '${_weight(widget.grade.grossWeight)} g',
                        icon: Icons.monitor_weight_outlined,
                        accent: widget.ui.accent,
                        surface: widget.ui.softSurface,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GradeMetricTile(
                        label: 'Available Weight',
                        value: '${_weight(widget.grade.netWeight)} g',
                        icon: Icons.scale_rounded,
                        accent: const Color(0xFF0F766E),
                        surface: const Color(0xFFEFFCF8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _GradeMetricTile(
                        label: 'Total Weight',
                        value:
                            '${_weight(widget.grade.netWeight + widget.grade.soldWeight)} g',
                        icon: Icons.inventory_2_rounded,
                        accent: widget.ui.accent,
                        surface: widget.ui.softSurface,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GradeMetricTile(
                        label: 'Sold Weight',
                        value: '${_weight(widget.grade.soldWeight)} g',
                        icon: Icons.point_of_sale_rounded,
                        accent: InvColors.danger,
                        surface: InvColors.dangerBg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _GradeAvailabilityStrip(
                  availablePieces: widget.grade.availablePieces,
                  soldPieces: widget.grade.soldPieces,
                  totalSets: widget.grade.totalSets,
                  availableSets: widget.grade.availableSets,
                  unitLabel: widget.grade.quantityUnitLabel,
                  availableQuantityLabel: widget.grade.availableQuantityLabel,
                  soldQuantityLabel: widget.grade.soldQuantityLabel,
                  unitBalanceLabel: widget.grade.unitBalanceLabel,
                  statusText: widget.grade.statusLabel,
                  accent: widget.ui.accent,
                ),
                const SizedBox(height: 12),
                _GradeInformationToggle(
                  expanded: _showInformation,
                  accent: widget.ui.accent,
                  onTap: () =>
                      setState(() => _showInformation = !_showInformation),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _showInformation
                      ? Padding(
                          key: const ValueKey('grade_information'),
                          padding: const EdgeInsets.only(top: 12),
                          child: _GradeAvailableInformationPanel(
                            grade: widget.grade,
                            accent: widget.ui.accent,
                            weightFormatter: _weight,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _weight(double value) {
    return NumberFormat('##,##0.000', 'en_IN').format(value);
  }
}
