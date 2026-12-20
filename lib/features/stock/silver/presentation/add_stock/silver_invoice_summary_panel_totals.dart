part of 'silver_invoice_summary_panel.dart';

class _TotalsSection extends StatelessWidget {
  final SilverInvoiceSummaryData summary;

  const _TotalsSection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final accent = summary.gstEnabled
        ? SilverStockColors.success
        : SilverStockColors.paymentPrimary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: SilverStockStrings.itemSnapshotTotalLabel,
            value: _money(summary.itemSnapshotAmount),
          ),
          const SizedBox(height: 8),
          _SummaryRow(
            label: SilverStockStrings.invoiceSubtotalLabel,
            value: _money(summary.invoiceSubtotal),
          ),
          if (summary.gstEnabled) ...[
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'GST',
              value: _money(summary.invoiceGstAmount),
              valueColor: SilverStockColors.success,
            ),
          ],
          const SizedBox(height: 10),
          _SummaryRow(
            label: SilverStockStrings.finalBillAmountLabel,
            value: _money(summary.finalBillAmount),
            emphasized: true,
            valueColor: accent,
          ),
        ],
      ),
    );
  }
}

class _MetricTileData {
  final String label;
  final String value;
  final String? caption;
  final Color tone;

  const _MetricTileData({
    required this.label,
    required this.value,
    required this.tone,
    this.caption,
  });
}

class _MetricTile extends StatelessWidget {
  final _MetricTileData data;

  const _MetricTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: data.tone.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: data.tone.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.label.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.9,
              color: data.tone,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.value,
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: SilverStockColors.textDark,
            ),
          ),
          if (data.caption != null) ...[
            const SizedBox(height: 4),
            Text(
              data.caption!,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SilverStockColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;

  const _MetaChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: SilverStockColors.invoiceChipBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SilverStockColors.invoiceChipBorder),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: SilverStockColors.textBody,
        ),
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final String label;
  final String value;

  const _DetailPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: SilverStockColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SilverStockColors.cardBorder),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SilverStockColors.textMuted,
              ),
            ),
            TextSpan(
              text: value,
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: SilverStockColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: emphasized ? 13 : 12,
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
            color: SilverStockColors.textBody,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.manrope(
            fontSize: emphasized ? 18 : 14,
            fontWeight: FontWeight.w900,
            color: valueColor ?? SilverStockColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _SoftInfoNote extends StatelessWidget {
  final Color tone;
  final String text;

  const _SoftInfoNote({required this.tone, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tone,
          height: 1.45,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }
}

String _money(double amount) {
  final formatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Rs ',
    decimalDigits: 2,
  );
  return formatter.format(amount);
}
