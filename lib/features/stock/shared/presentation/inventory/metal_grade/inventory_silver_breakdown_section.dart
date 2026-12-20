part of '../inventory_screen.dart';

class _SilverBreakdownSection extends StatelessWidget {
  final List<_InventoryBatchGroup> batches;
  final StockMetalUiData ui;
  final String Function(double value) weightFormatter;

  const _SilverBreakdownSection({
    required this.batches,
    required this.ui,
    required this.weightFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final companies = _SilverCompanySummary.buildFromBatches(batches);
    if (companies.isEmpty) return const SizedBox.shrink();

    final gradeCount = companies
        .expand((company) => company.grades.map((grade) => grade.gradeLabel))
        .toSet()
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: InvColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ui.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.business_rounded, color: ui.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Company Valuation Profile',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: InvColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Company-wise availability with purity, wastage and valuation detail.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: InvColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _SilverBreakdownPill(
                label: companies.length == 1
                    ? '1 company'
                    : '${companies.length} companies',
                accent: ui.accent,
              ),
              const SizedBox(width: 8),
              _SilverBreakdownPill(
                label: gradeCount == 1 ? '1 profile' : '$gradeCount profiles',
                accent: const Color(0xFF0F766E),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 1080
                  ? (constraints.maxWidth - 24) / 3
                  : constraints.maxWidth >= 720
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final company in companies)
                    SizedBox(
                      width: width,
                      child: _SilverCompanyBreakdownCard(
                        company: company,
                        ui: ui,
                        weightFormatter: weightFormatter,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SilverCompanyBreakdownCard extends StatefulWidget {
  final _SilverCompanySummary company;
  final StockMetalUiData ui;
  final String Function(double value) weightFormatter;

  const _SilverCompanyBreakdownCard({
    required this.company,
    required this.ui,
    required this.weightFormatter,
  });

  @override
  State<_SilverCompanyBreakdownCard> createState() =>
      _SilverCompanyBreakdownCardState();
}

class _SilverCompanyBreakdownCardState
    extends State<_SilverCompanyBreakdownCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final company = widget.company;
    final accent = widget.ui.accent;

    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _expanded ? accent : accent.withValues(alpha: 0.24),
            width: _expanded ? 1.4 : 1,
          ),
          boxShadow: [
            if (_expanded)
              BoxShadow(
                color: accent.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child:
                      Icon(Icons.storefront_rounded, color: accent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: InvColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        company.itemNamePreview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: InvColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: accent,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SilverBreakdownMetric(
                    label:
                        'Available ${_inventoryQuantityUnitName(company.quantityUnitLabel, plural: true)}',
                    value: _inventoryDisplayQuantityText(
                      company.availableDisplayUnits,
                      company.quantityUnitLabel,
                    ),
                    accent: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SilverBreakdownMetric(
                    label: 'Sold',
                    value: _inventoryDisplayQuantityText(
                      company.soldDisplayUnits,
                      company.quantityUnitLabel,
                    ),
                    accent: company.soldPieces > 0
                        ? const Color(0xFFEF4444)
                        : InvColors.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SilverBreakdownMetric(
                    label: 'Total',
                    value: _inventoryDisplayQuantityText(
                      company.totalDisplayUnits,
                      company.quantityUnitLabel,
                    ),
                    accent: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SilverBreakdownMetric(
                    label: 'Available Wt',
                    value:
                        '${widget.weightFormatter(company.availableWeight)} g',
                    accent: const Color(0xFF0F766E),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SilverBreakdownMetric(
                    label: 'Sold Wt',
                    value: '${widget.weightFormatter(company.soldWeight)} g',
                    accent: company.soldWeight > 0
                        ? const Color(0xFFEF4444)
                        : InvColors.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SilverBreakdownMetric(
                    label: 'Total Wt',
                    value: '${widget.weightFormatter(company.totalWeight)} g',
                    accent: accent,
                  ),
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _expanded
                  ? Padding(
                      key: const ValueKey('grades'),
                      padding: const EdgeInsets.only(top: 12),
                      child: _SilverGradeBreakdownList(
                        grades: company.grades,
                        accent: accent,
                        weightFormatter: widget.weightFormatter,
                      ),
                    )
                  : Padding(
                      key: const ValueKey('hint'),
                      padding: const EdgeInsets.only(top: 10),
                      child: _FlipHint(
                        accent: accent,
                        label: 'Click to view valuation profile',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
