part of 'due_collection_entry_screen.dart';

class _BillSummaryBox extends StatelessWidget {
  final DueCollectionBillModel bill;

  const _BillSummaryBox({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: DueCollectionEntryStyles.flatPanel(
          color: DueCollectionEntryColors.panelSoft),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DueCollectionEntryColors.brandGoldLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: DueCollectionEntryColors.brandGold
                      .withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DueCollectionEntryColors.bodyPanel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: DueCollectionEntryColors.brandGold
                            .withValues(alpha: 0.24)),
                  ),
                  child: const Icon(DueCollectionEntryIcons.bill,
                      color: DueCollectionEntryColors.brandGold, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(DueCollectionEntryStrings.selectedBill,
                          style: DueCollectionEntryStyles.label),
                      const SizedBox(height: 3),
                      Text(bill.billNo,
                          style: DueCollectionEntryStyles.sectionTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                _StatusBadge(bill: bill),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: DueCollectionEntryStyles.flatPanel(),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DueCollectionEntryColors.infoBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: DueCollectionEntryColors.info
                            .withValues(alpha: 0.18)),
                  ),
                  child: const Icon(DueCollectionEntryIcons.customer,
                      color: DueCollectionEntryColors.info, size: 21),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bill.customerName,
                          style: DueCollectionEntryStyles.rowTitle
                              .copyWith(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 5),
                      _TinyLine(
                          icon: DueCollectionEntryIcons.phone,
                          text:
                              '${bill.mobile}  |  ${DueCollectionEntryController.formatDate(bill.billDate)}'),
                      if (bill.address.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        _TinyLine(
                            icon: DueCollectionEntryIcons.location,
                            text: bill.address),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 580 ? 3 : 1;
              const gap = 8.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              final amounts = [
                _AmountChip(
                  label: 'Invoice Total',
                  value: bill.finalAmount,
                  color: DueCollectionEntryColors.textPrimary,
                ),
                _AmountChip(
                  label: 'Amount Paid',
                  value: bill.paidAmount,
                  color: DueCollectionEntryColors.success,
                ),
                _AmountChip(
                  label: 'Balance Due',
                  value: bill.dueAmount,
                  color: DueCollectionEntryColors.warning,
                  emphasis: true,
                ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final amount in amounts)
                    SizedBox(width: width, child: amount),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool emphasis;

  const _AmountChip({
    required this.label,
    required this.value,
    required this.color,
    this.emphasis = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: emphasis
            ? DueCollectionEntryColors.warningBg
            : DueCollectionEntryColors.bodyPanel,
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: color.withValues(alpha: emphasis ? 0.24 : 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: DueCollectionEntryStyles.rowSub, maxLines: 2),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              DueCollectionEntryController.formatAmount(value),
              style: DueCollectionEntryStyles.rowTitle
                  .copyWith(fontSize: emphasis ? 16 : 14),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
