part of 'silver_item_movement_grid.dart';

class _SilverLinkedBatchStrip extends StatelessWidget {
  final List<BatchValuationRow> batches;
  final ValueChanged<BatchValuationRow> onBatchTap;

  const _SilverLinkedBatchStrip({
    required this.batches,
    required this.onBatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final visibleBatches = batches.take(2).toList(growable: false);
    final hiddenCount = batches.length - visibleBatches.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MetalValuationColors.slate.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: MetalValuationColors.slate.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Linked Batches',
                  style: MetalValuationText.label.copyWith(
                    color: MetalValuationColors.ink,
                  ),
                ),
              ),
              Text(
                '${batches.length} ${batches.length == 1 ? 'batch' : 'batches'}',
                style: MetalValuationText.label.copyWith(
                  color: MetalValuationColors.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final batch in visibleBatches) ...[
            _SilverBatchMiniRow(
              batch: batch,
              onTap: () => onBatchTap(batch),
            ),
            if (batch != visibleBatches.last) const SizedBox(height: 6),
          ],
          if (hiddenCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              '+$hiddenCount more in item detail',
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

class _SilverBatchMiniRow extends StatelessWidget {
  final BatchValuationRow batch;
  final VoidCallback onTap;

  const _SilverBatchMiniRow({
    required this.batch,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.82),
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
                  const SizedBox(height: 3),
                  Text(
                    '${batch.availableQuantityLabel} available | ${batch.soldQuantityLabel} sold',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MetalValuationText.label.copyWith(
                      color: MetalValuationColors.softInk,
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
                  color: MetalValuationColors.slate,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_rounded,
              color: MetalValuationColors.slate,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _SilverMetricBand extends StatelessWidget {
  final String label;
  final String value;
  final String helper;
  final Color color;

  const _SilverMetricBand({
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

class _SilverFact extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SilverFact({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: MetalValuationColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: MetalValuationColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: MetalValuationText.label.copyWith(fontSize: 11)),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.body.copyWith(
              color: valueColor ?? MetalValuationColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SilverStatusPill extends StatelessWidget {
  final String label;
  final bool active;

  const _SilverStatusPill({
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        active ? MetalValuationColors.slate : MetalValuationColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: MetalValuationText.label.copyWith(color: color),
      ),
    );
  }
}
