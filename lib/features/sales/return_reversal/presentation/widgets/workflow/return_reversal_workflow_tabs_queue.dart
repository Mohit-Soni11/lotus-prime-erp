part of 'return_reversal_workflow_tabs.dart';

class _SelectedItemQueue extends StatelessWidget {
  final ReturnReversalController controller;
  final List<ReturnReversalSourceLineItem> invoiceItems;

  const _SelectedItemQueue({
    required this.controller,
    required this.invoiceItems,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SalesPosColors.bodyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Invoice Return Items'.toUpperCase(),
            style: SalesPosStyles.caption.copyWith(
              color: SalesPosColors.brandGold,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          for (final lineItem in invoiceItems) ...[
            _QueueItemTile(
              lineItem: lineItem,
              active:
                  controller.state.activeInspectionLineNo == lineItem.lineNo,
              inCart: controller.isLineInReturnCart(lineItem.lineNo),
              onTap: () => controller.selectInspectionLine(lineItem.lineNo),
            ),
            if (lineItem != invoiceItems.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _BookingCancellationPanel extends StatelessWidget {
  final ReturnReversalController controller;

  const _BookingCancellationPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    final document = controller.state.selectedSourceDocument;
    final lineItem =
        document?.lineItems.isEmpty ?? true ? null : document!.lineItems.first;
    if (document == null || lineItem == null) {
      return const _EmptyWorkflowState(isBookingCancellation: true);
    }

    final refundValue = document.paidAmount > 0
        ? document.paidAmount
        : lineItem.displayLineTotal;
    final status =
        lineItem.isReversed ? _processedLineLabel(lineItem) : 'READY';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SalesPosColors.bodyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WorkflowSection(
            title: 'Booking',
            icon: Icons.event_note_rounded,
            child: _SnapshotBand(
              label: 'Booking Identity',
              children: [
                _SnapshotChip(
                  label: 'Booking No.',
                  value: document.documentNo,
                  width: 220,
                ),
                _SnapshotChip(label: 'Customer', value: document.customerName),
                _SnapshotChip(
                  label: 'Metal',
                  value: _metalLabel(lineItem.metalType),
                ),
                _SnapshotChip(label: 'Item', value: lineItem.description),
                _SnapshotChip(
                  label: 'Order Status',
                  value: _emptyAsDash(lineItem.status),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _WorkflowSection(
            title: 'Advance Settlement',
            icon: Icons.account_balance_wallet_rounded,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 620;
                final width = compact
                    ? constraints.maxWidth
                    : math.max(180.0, (constraints.maxWidth - 24) / 4);
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: width,
                      child: _MetricBox(
                        label: 'Booking Amount',
                        value: _formatCurrency(document.finalAmount),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _MetricBox(
                        label: 'Advance Paid',
                        value: _formatCurrency(document.paidAmount),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _MetricBox(
                        label: 'Refund Value',
                        value: _formatCurrency(refundValue),
                        highlight: true,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _MetricBox(
                        label: 'Cancellation',
                        value: status,
                        highlight: !lineItem.isReversed,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueItemTile extends StatelessWidget {
  final ReturnReversalSourceLineItem lineItem;
  final bool active;
  final bool inCart;
  final VoidCallback? onTap;

  const _QueueItemTile({
    required this.lineItem,
    required this.active,
    required this.inCart,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _metalColor(lineItem.metalType);
    final processed = lineItem.isReversed;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active
              ? (processed
                  ? SalesPosColors.danger.withValues(alpha: 0.06)
                  : SalesPosColors.success.withValues(alpha: 0.08))
              : processed
                  ? SalesPosColors.danger.withValues(alpha: 0.04)
                  : SalesPosColors.bodyPanelBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? (processed
                    ? SalesPosColors.danger.withValues(alpha: 0.42)
                    : SalesPosColors.success.withValues(alpha: 0.42))
                : processed
                    ? SalesPosColors.danger.withValues(alpha: 0.30)
                    : SalesPosColors.bodyBorder,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${lineItem.lineNo}',
                style: SalesPosStyles.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lineItem.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SalesPosStyles.bodyStrong.copyWith(
                      fontSize: SalesPosStyles.fontLabel,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      _QueueMetaChip(label: _metalLabel(lineItem.metalType)),
                      _QueueMetaChip(
                        label:
                            '${lineItem.quantity} ${_unitShortName(lineItem)}',
                      ),
                      _QueueMetaChip(
                        label: '${_formatWeight(lineItem.netWeight)} g',
                      ),
                      _QueueMetaChip(
                        label: _formatCurrency(lineItem.displayLineTotal),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _QueueStatusBadge(
              label: _processedLineLabel(lineItem),
              inCart: inCart,
              processed: processed,
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueMetaChip extends StatelessWidget {
  final String label;

  const _QueueMetaChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SalesPosColors.bodyBorder),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SalesPosStyles.caption.copyWith(
          color: SalesPosColors.textDark,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _QueueStatusBadge extends StatelessWidget {
  final String label;
  final bool inCart;
  final bool processed;

  const _QueueStatusBadge({
    required this.label,
    required this.inCart,
    required this.processed,
  });

  @override
  Widget build(BuildContext context) {
    final color = processed
        ? SalesPosColors.danger
        : inCart
            ? SalesPosColors.success
            : SalesPosColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(
        processed
            ? label
            : inCart
                ? 'ADDED'
                : 'PENDING',
        style: SalesPosStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
