part of 'return_reversal_invoice_summary_panel.dart';

class _SelectedReturnCard extends StatelessWidget {
  final bool isBookingCancellation;
  final int selectedCount;
  final List<_ReturnCartMetalBreakdown> breakdowns;

  const _SelectedReturnCard({
    required this.isBookingCancellation,
    required this.selectedCount,
    required this.breakdowns,
  });

  @override
  Widget build(BuildContext context) {
    final totalReturnValue = breakdowns.fold<double>(
      0,
      (total, breakdown) => total + breakdown.returnValue,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SalesPosColors.bodyBorder, width: 1.5),
      ),
      child: Column(
        children: [
          _SubtleRow(
            label: isBookingCancellation ? 'Cancellation Lines' : 'Cart Items',
            value: selectedCount.toString(),
          ),
          if (breakdowns.isEmpty) ...[
            const SizedBox(height: 10),
            _EmptySummaryText(
              isBookingCancellation
                  ? 'No booking selected for cancellation.'
                  : 'No return items added to cart.',
            ),
          ] else ...[
            const SizedBox(height: 12),
            ...breakdowns.map(
              (breakdown) => _ReturnCartMetalTile(
                breakdown,
                isBookingCancellation: isBookingCancellation,
              ),
            ),
          ],
          const SizedBox(height: 12),
          _PillarRow(
            label: isBookingCancellation ? 'Refund Value' : 'Return Value',
            value: _formatCurrency(totalReturnValue),
          ),
        ],
      ),
    );
  }
}

class _ReturnCartMetalTile extends StatelessWidget {
  final _ReturnCartMetalBreakdown breakdown;
  final bool isBookingCancellation;

  const _ReturnCartMetalTile(
    this.breakdown, {
    required this.isBookingCancellation,
  });

  Color get _accentColor {
    return breakdown.metal.contains('GOLD')
        ? SalesPosColors.brandGold
        : SalesPosColors.brandSilver;
  }

  @override
  Widget build(BuildContext context) {
    final metalTitle = _formatMetalName(breakdown.metal);
    final suffix = breakdown.itemCount == 1 ? 'item' : 'items';

    if (isBookingCancellation) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SalesPosColors.bodyPanelBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _accentColor.withValues(alpha: 0.28)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$metalTitle Advance',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SalesPosStyles.bodyStrong.copyWith(
                      color: _accentColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${breakdown.itemCount} $suffix',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SalesPosStyles.caption.copyWith(
                    color: SalesPosColors.textDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            _SubtleRow(
              label: 'Advance Received',
              value: _formatCurrency(breakdown.returnValue),
            ),
            const SizedBox(height: 9),
            _TotalRow(
              label: 'Refund Total',
              value: _formatCurrency(breakdown.returnValue),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyPanelBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _accentColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$metalTitle Return',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SalesPosStyles.bodyStrong.copyWith(
                    color: _accentColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${breakdown.itemCount} $suffix',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SalesPosStyles.caption.copyWith(
                  color: SalesPosColors.textDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          _SubtleRow(
            label: '$metalTitle Net Weight',
            value: '${breakdown.netWeight.toStringAsFixed(3)} g',
          ),
          const SizedBox(height: 7),
          _SubtleRow(
            label: '$metalTitle Metal Amount',
            value: _formatCurrency(breakdown.metalAmount),
          ),
          const SizedBox(height: 7),
          _SubtleRow(
            label: '$metalTitle Making Available',
            value: _formatCurrency(breakdown.availableMaking),
          ),
          const SizedBox(height: 7),
          _SubtleRow(
            label: '$metalTitle Making Returned',
            value: _formatCurrency(breakdown.returnedMaking),
          ),
          const SizedBox(height: 9),
          _TotalRow(
            label: '$metalTitle Return Total',
            value: _formatCurrency(breakdown.returnValue),
          ),
        ],
      ),
    );
  }
}

class _MiniSectionLabel extends StatelessWidget {
  final String label;

  const _MiniSectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: SalesPosStyles.caption.copyWith(
        color: SalesPosColors.brandGold,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _SectionHead extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHead({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: SalesPosColors.brandGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: SalesPosColors.brandGold.withValues(alpha: 0.28),
            ),
          ),
          child: Icon(icon, color: SalesPosColors.brandGold, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SalesPosStyles.highVisHeader,
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SalesPosStyles.bodyText.copyWith(
                  color: SalesPosColors.textDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
