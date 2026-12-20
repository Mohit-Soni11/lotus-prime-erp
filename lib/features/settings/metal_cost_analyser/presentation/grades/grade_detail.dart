part of '../metal_valuation_grade_screen.dart';

class _GradeDetailScreen extends StatelessWidget {
  final String metalLabel;
  final MetalValuationGradeRow grade;
  final List<BatchValuationRow> batches;

  const _GradeDetailScreen({
    required this.metalLabel,
    required this.grade,
    required this.batches,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _GradeTone.forMetal(metalLabel);
    final isSilver = metalLabel.toLowerCase() == 'silver';
    return Scaffold(
      backgroundColor: MetalValuationColors.canvas,
      appBar: MetalValuationAppBar(
        title: isSilver
            ? '${titleCase(grade.gradeLabel).toUpperCase()} ITEM MOVEMENT'
            : '${titleCase(grade.gradeLabel).toUpperCase()} MOVEMENT',
        onBack: () => Navigator.maybePop(context),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: tone.gradient,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  MetalValuationMetalImage(
                    metalType: metalLabel,
                    borderColor: Colors.white,
                    fallbackColor: tone.accent,
                    size: 56,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titleCase(grade.gradeLabel),
                          style: MetalValuationText.sectionTitle.copyWith(
                            color: tone.text,
                            fontSize: 26,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isSilver
                              ? '$metalLabel item movement grouped by exact purchase batches.'
                              : '$metalLabel grade movement grouped by exact purchase batches.',
                          style: MetalValuationText.body.copyWith(
                            color: tone.text.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _GradeStatusPill(
                    label: grade.statusLabel,
                    active: grade.soldUnits > 0,
                    emphasized: true,
                  ),
                ],
              ),
            ),
            if (batches.isNotEmpty) ...[
              const SizedBox(height: 16),
              BatchValuationSummaryPanel(
                rows: batches,
                onBatchSelected: (batch) {
                  final metal = Uri.encodeComponent(batch.metalType);
                  final code = Uri.encodeComponent(batch.batchCode);
                  context.go(
                    '${RoutePaths.settingsMetalCostAnalyser}/metal/$metal/batch/$code',
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GradeBatchStrip extends StatelessWidget {
  final List<BatchValuationRow> batches;
  final _GradeTone tone;
  final ValueChanged<BatchValuationRow>? onBatchTap;

  const _GradeBatchStrip({
    required this.batches,
    required this.tone,
    this.onBatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final visibleBatches = batches.take(3).toList(growable: false);
    final hiddenCount = batches.length - visibleBatches.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Batch Valuation',
                  style: MetalValuationText.label.copyWith(
                    color: MetalValuationColors.ink,
                  ),
                ),
              ),
              Text(
                '${batches.length} ${batches.length == 1 ? 'batch' : 'batches'}',
                style: MetalValuationText.label.copyWith(color: tone.accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final batch in visibleBatches) ...[
            _GradeBatchMiniRow(
              batch: batch,
              tone: tone,
              onTap: onBatchTap == null ? null : () => onBatchTap!(batch),
            ),
            if (batch != visibleBatches.last) const SizedBox(height: 6),
          ],
          if (hiddenCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              '+$hiddenCount more in detail',
              style: MetalValuationText.label.copyWith(
                color: MetalValuationColors.mutedInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GradeBatchMiniRow extends StatelessWidget {
  final BatchValuationRow batch;
  final _GradeTone tone;
  final VoidCallback? onTap;

  const _GradeBatchMiniRow({
    required this.batch,
    required this.tone,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: MetalValuationColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    batch.batchCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MetalValuationText.label.copyWith(
                      color: MetalValuationColors.ink,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDate(batch.createdAt)}  |  ${batch.supplierName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MetalValuationText.label.copyWith(
                      color: MetalValuationColors.mutedInk,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                formatGram(batch.totalNetWeight),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: MetalValuationText.label.copyWith(
                  color: MetalValuationColors.green,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                formatMoney(batch.totalCost),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: MetalValuationText.label.copyWith(
                  color: tone.accent,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_forward_rounded,
              color: tone.accent,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeMetricBand extends StatelessWidget {
  final String label;
  final String value;
  final String helper;
  final Color color;

  const _GradeMetricBand({
    required this.label,
    required this.value,
    required this.helper,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: MetalValuationText.label),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.value.copyWith(
              color: color,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            helper,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.label.copyWith(
              color: MetalValuationColors.mutedInk,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
