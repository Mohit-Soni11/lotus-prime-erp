part of '../metal_valuation_grade_screen.dart';

class _GradeGrid extends StatelessWidget {
  final String metalLabel;
  final List<MetalValuationGradeRow> grades;
  final List<BatchValuationRow> Function(String gradeLabel) batchesForGrade;

  const _GradeGrid({
    required this.metalLabel,
    required this.grades,
    required this.batchesForGrade,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _GradeTone.forMetal(metalLabel);
    final isSilver = metalLabel.toLowerCase() == 'silver';
    return LayoutBuilder(
      builder: (context, constraints) {
        if (isSilver) {
          return SilverItemMovementGrid(
            items: grades,
            batchesForItem: batchesForGrade,
            onItemTap: (item) => _openGradeDetail(
              context,
              metalLabel,
              item,
              batchesForGrade(item.gradeLabel),
            ),
            onBatchTap: (batch) => _openBatch(context, batch),
          );
        }

        final width = constraints.maxWidth >= 1240
            ? (constraints.maxWidth - 32) / 3
            : constraints.maxWidth >= 760
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final grade in grades)
              SizedBox(
                width: width,
                child: _GradeCard(
                  grade: grade,
                  batches: batchesForGrade(grade.gradeLabel),
                  tone: tone,
                  onBatchTap: (batch) => _openBatch(context, batch),
                  onTap: () => Navigator.of(context).push(
                    PageRouteBuilder<void>(
                      pageBuilder: (_, animation, __) => _GradeDetailScreen(
                        metalLabel: metalLabel,
                        grade: grade,
                        batches: batchesForGrade(grade.gradeLabel),
                      ),
                      transitionsBuilder: (_, animation, __, child) {
                        final curved = CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        );
                        return FadeTransition(
                          opacity: curved,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.025, 0),
                              end: Offset.zero,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _openBatch(BuildContext context, BatchValuationRow batch) {
    final metal = Uri.encodeComponent(batch.metalType);
    final code = Uri.encodeComponent(batch.batchCode);
    context.go(
      '${RoutePaths.settingsMetalCostAnalyser}/metal/$metal/batch/$code',
    );
  }

  void _openGradeDetail(
    BuildContext context,
    String metalLabel,
    MetalValuationGradeRow grade,
    List<BatchValuationRow> batches,
  ) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => _GradeDetailScreen(
          metalLabel: metalLabel,
          grade: grade,
          batches: batches,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.025, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _GradeCard extends StatelessWidget {
  final MetalValuationGradeRow grade;
  final List<BatchValuationRow> batches;
  final _GradeTone tone;
  final ValueChanged<BatchValuationRow>? onBatchTap;
  final VoidCallback? onTap;

  const _GradeCard({
    required this.grade,
    required this.batches,
    required this.tone,
    this.onBatchTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = grade.soldUnits > 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: valuationPanelDecoration(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tone.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      active
                          ? Icons.trending_up_rounded
                          : Icons.inventory_rounded,
                      color: tone.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titleCase(grade.gradeLabel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MetalValuationText.sectionTitle.copyWith(
                        fontSize: 19,
                      ),
                    ),
                  ),
                  _GradeStatusPill(label: grade.statusLabel, active: active),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: tone.accent,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _GradeMetricBand(
                      label: 'Available',
                      value: formatGram(grade.availableNetWeight),
                      helper: '${grade.availableUnits} units',
                      color: MetalValuationColors.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GradeMetricBand(
                      label: 'Sold',
                      value: formatGram(grade.soldNetWeight),
                      helper: '${grade.soldUnits} units',
                      color: active
                          ? MetalValuationColors.red
                          : MetalValuationColors.softInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _GradeFact(
                      label: 'Available Cost',
                      value: formatMoney(grade.availableCost),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GradeFact(
                      label: 'Sold Cost',
                      value: formatMoney(grade.soldCost),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _GradeFact(
                      label: 'Sale Value',
                      value: formatMoney(grade.saleValue),
                      valueColor: tone.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GradeFact(
                      label: 'Profit',
                      value: formatMoney(grade.profit),
                      valueColor: grade.profit >= 0
                          ? MetalValuationColors.green
                          : MetalValuationColors.red,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GradeFact(
                      label: 'Margin',
                      value: formatPercent(grade.marginPercent),
                      valueColor: grade.marginPercent >= 0
                          ? MetalValuationColors.green
                          : MetalValuationColors.red,
                    ),
                  ),
                ],
              ),
              if (batches.isNotEmpty) ...[
                const SizedBox(height: 12),
                _GradeBatchStrip(
                  batches: batches,
                  tone: tone,
                  onBatchTap: onBatchTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
