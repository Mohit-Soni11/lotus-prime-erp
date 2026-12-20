part of 'sales_report_invoice_ledger.dart';

class _LedgerHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _LedgerHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Row(
        children: [
          Icon(icon, color: SalesReportColors.brandGold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: SalesReportStyles.pageTitle.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: SalesReportStyles.body.copyWith(
                    color: SalesReportColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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

class _MetalWeightIndex {
  final Map<int, Map<String, double>> _byBill;
  final Map<String, double> totals;

  _MetalWeightIndex(List<SalesReportItemRow> items)
      : _byBill = _buildByBill(items),
        totals = _buildTotals(items);

  Map<String, double> forBill(int billId) {
    return _byBill[billId] ?? const {};
  }

  static Map<int, Map<String, double>> _buildByBill(
    List<SalesReportItemRow> items,
  ) {
    final grouped = <int, Map<String, double>>{};
    for (final item in items) {
      final metal = _displayMetal(item.metalType);
      if (metal.isEmpty) continue;
      final billWeights = grouped.putIfAbsent(item.billId, () => {});
      billWeights[metal] = (billWeights[metal] ?? 0) + item.netWeight;
    }
    return {
      for (final entry in grouped.entries) entry.key: _sortWeights(entry.value),
    };
  }

  static Map<String, double> _buildTotals(List<SalesReportItemRow> items) {
    final totals = <String, double>{};
    for (final item in items) {
      final metal = _displayMetal(item.metalType);
      if (metal.isEmpty) continue;
      totals[metal] = (totals[metal] ?? 0) + item.netWeight;
    }
    return _sortWeights(totals);
  }

  static Map<String, double> _sortWeights(Map<String, double> source) {
    final entries = source.entries.toList()
      ..sort((a, b) {
        final priority = _metalPriority(a.key).compareTo(_metalPriority(b.key));
        if (priority != 0) return priority;
        return a.key.compareTo(b.key);
      });
    return Map<String, double>.fromEntries(entries);
  }

  static int _metalPriority(String metal) {
    switch (metal.toLowerCase()) {
      case 'gold':
        return 0;
      case 'silver':
        return 1;
      case 'platinum':
        return 2;
      case 'diamond':
        return 3;
      default:
        return 10;
    }
  }

  static String _displayMetal(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }
}

class _CustomerCell extends StatelessWidget {
  final SalesReportInvoiceRow invoice;

  const _CustomerCell(this.invoice);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            invoice.customerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SalesReportStyles.body.copyWith(
              color: SalesReportColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (invoice.mobile.isNotEmpty)
            Text(
              'Mobile: ${invoice.mobile}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SalesReportStyles.body.copyWith(
                color: SalesReportColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final bool isGst;

  const _TypeBadge({required this.isGst});

  @override
  Widget build(BuildContext context) {
    final color =
        isGst ? SalesReportColors.onlineGreen : SalesReportColors.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        isGst ? 'GST BILL' : 'NORMAL',
        style: const TextStyle(
          color: SalesReportColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ColumnLabel extends StatelessWidget {
  final String value;
  final bool isDue;

  const _ColumnLabel(this.value, {this.isDue = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      style: SalesReportStyles.body.copyWith(
        color: isDue ? _invoiceLedgerDueColor : SalesReportColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _LedgerText extends StatelessWidget {
  final String value;
  final bool alignRight;
  final Color color;
  final FontWeight fontWeight;

  const _LedgerText(
    this.value, {
    this.alignRight = false,
    this.color = SalesReportColors.textPrimary,
    this.fontWeight = FontWeight.w800,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      textAlign: alignRight ? TextAlign.right : TextAlign.left,
      style: SalesReportStyles.body.copyWith(
        fontSize: 14,
        fontWeight: fontWeight,
        color: color,
      ),
    );
  }
}

class _TotalsStrip extends StatelessWidget {
  final List<Widget> children;

  const _TotalsStrip({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: SalesReportColors.bodySubtle,
        border: Border(
          top: BorderSide(
            color: SalesReportColors.bodyBorder.withValues(alpha: 0.9),
          ),
        ),
      ),
      child: Wrap(spacing: 10, runSpacing: 10, children: children),
    );
  }
}

class _TotalTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;
  final bool emphasized;

  const _TotalTile({
    required this.label,
    required this.value,
    this.accent,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accent ??
        (emphasized
            ? SalesReportColors.brandGold
            : SalesReportColors.textPrimary);
    return Container(
      constraints: const BoxConstraints(minWidth: 148, minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: emphasized
            ? SalesReportColors.goldGradientStart.withValues(alpha: 0.12)
            : SalesReportColors.bodyPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: emphasized
              ? SalesReportColors.brandGold.withValues(alpha: 0.35)
              : SalesReportColors.bodyBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: SalesReportStyles.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: effectiveAccent,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: SalesReportStyles.pageTitle.copyWith(
                color: effectiveAccent,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLedger extends StatelessWidget {
  final String message;

  const _EmptyLedger({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: Text(message, style: SalesReportStyles.body)),
    );
  }
}
