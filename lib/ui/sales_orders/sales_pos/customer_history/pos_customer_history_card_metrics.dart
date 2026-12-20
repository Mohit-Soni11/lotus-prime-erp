part of 'pos_customer_history_card.dart';

class _MetricGrid extends StatelessWidget {
  final List<_MetricTile> tiles;

  const _MetricGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final maxWidth = constraints.maxWidth;
        final columns = maxWidth >= 1100
            ? 5
            : maxWidth >= 860
                ? 3
                : 2;
        final tileWidth = (maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: tileWidth,
                child: tile,
              ),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor = SalesPosColors.textDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: SalesPosColors.formInputBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SalesPosColors.bodyBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: SalesPosColors.textDark),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SalesPosColors.textDark,
                    fontSize: SalesPosStyles.fontLabel,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: SalesPosStyles.fontBody,
                    fontWeight: FontWeight.w900,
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

class _DueSummary extends StatelessWidget {
  final int customerId;
  final String customerName;
  final String mobile;
  final List<dynamic> dueBills;
  final double totalOutstanding;
  final Future<void> Function() onReturned;

  const _DueSummary({
    required this.customerId,
    required this.customerName,
    required this.mobile,
    required this.dueBills,
    required this.totalOutstanding,
    required this.onReturned,
  });

  @override
  Widget build(BuildContext context) {
    final previewBills = dueBills.take(2).toList();

    return Container(
      decoration: BoxDecoration(
        color: SalesPosColors.danger.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: SalesPosColors.danger.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: SalesPosColors.danger.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: SalesPosColors.danger,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Outstanding Balance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SalesPosColors.danger,
                          fontSize: SalesPosStyles.fontBody,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dueBills.length == 1
                            ? 'Pending against 1 invoice'
                            : 'Pending against ${dueBills.length} invoices',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: SalesPosColors.textDark,
                          fontSize: SalesPosStyles.fontLabel,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  PosCustomerHistoryFormatters.amount(totalOutstanding),
                  style: const TextStyle(
                    color: SalesPosColors.danger,
                    fontSize: SalesPosStyles.fontInput,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          if (previewBills.isNotEmpty) ...[
            const Divider(height: 1, color: SalesPosColors.bodyBorder),
            ...previewBills.map(
              (due) => _DuePreviewRow(
                billNo: due.billNo,
                date: due.formattedDate,
                amount: due.dueAmount,
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                if (dueBills.length > previewBills.length)
                  Text(
                    '+${dueBills.length - previewBills.length} more',
                    style: const TextStyle(
                      color: SalesPosColors.textDark,
                      fontSize: SalesPosStyles.fontLabel,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  const Spacer(),
                const Spacer(),
                SizedBox(
                  height: 34,
                  child: OutlinedButton.icon(
                    onPressed: () => _openDueCollection(context),
                    icon: const Icon(Icons.payments_outlined, size: 14),
                    label: const Text('Collect Due'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SalesPosColors.danger,
                      side: BorderSide(
                        color: SalesPosColors.danger.withValues(alpha: 0.55),
                      ),
                      textStyle: const TextStyle(
                        fontSize: SalesPosStyles.fontLabel,
                        fontWeight: FontWeight.w900,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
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

  Future<void> _openDueCollection(BuildContext context) async {
    final firstBillNo = dueBills.isEmpty ? null : dueBills.first.billNo;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DueCollectionEntryScreen(
          initialCustomerId: customerId,
          initialCustomerName: customerName,
          initialMobile: mobile,
          initialBillNo: firstBillNo,
        ),
      ),
    );
    await onReturned();
  }
}

class _DuePreviewRow extends StatelessWidget {
  final String billNo;
  final String date;
  final double amount;

  const _DuePreviewRow({
    required this.billNo,
    required this.date,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_outlined,
            size: 14,
            color: SalesPosColors.textDark,
          ),
          const SizedBox(width: 6),
          Text(
            billNo,
            style: const TextStyle(
              color: SalesPosColors.textDark,
              fontSize: SalesPosStyles.fontLabel,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              date,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SalesPosColors.textDark,
                fontSize: SalesPosStyles.fontLabel,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(
            width: 190,
            child: Text(
              PosCustomerHistoryFormatters.amount(amount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: SalesPosColors.danger,
                fontSize: SalesPosStyles.fontLabel,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
