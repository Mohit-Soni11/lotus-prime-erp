part of '../new_girvi_screen.dart';

class _InvoicePaymentPart {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _InvoicePaymentPart({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class _InvoicePaymentBreakdown extends StatelessWidget {
  final List<_InvoicePaymentPart> parts;
  final String totalPaid;
  final String loanAmount;
  final String differenceLabel;
  final bool ready;

  const _InvoicePaymentBreakdown({
    required this.parts,
    required this.totalPaid,
    required this.loanAmount,
    required this.differenceLabel,
    required this.ready,
  });

  @override
  Widget build(BuildContext context) {
    final mixed = parts.length > 1;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: GirviColors.inputBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: ready
              ? GirviColors.success.withValues(alpha: 0.24)
              : GirviColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: GirviColors.info.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: GirviColors.info,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mixed ? 'MIXED PAYMENT' : 'PAYMENT BREAKDOWN',
                      style: GoogleFonts.inter(
                        color: GirviColors.textDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.65,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Automatically detected from entered amounts',
                      style: GirviStyles.caption.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: GirviColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GirviColors.info.withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  'AUTO',
                  style: GoogleFonts.inter(
                    color: GirviColors.info,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (parts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
              decoration: BoxDecoration(
                color: GirviColors.cardBg,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: GirviColors.cardBorder),
              ),
              child: Text(
                'Enter Cash, UPI or Bank Transfer amount above.',
                textAlign: TextAlign.center,
                style: GirviStyles.caption.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final part in parts) _InvoicePaymentChip(part: part),
              ],
            ),
          const SizedBox(height: 10),
          Container(height: 1, color: GirviColors.divider),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _InvoicePaymentTotal(
                  label: 'Disbursed',
                  value: totalPaid,
                  color: ready ? GirviColors.success : GirviColors.textDark,
                ),
              ),
              Container(
                width: 1,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: GirviColors.divider,
              ),
              Expanded(
                child: _InvoicePaymentTotal(
                  label: 'Loan Amount',
                  value: loanAmount,
                  color: GirviColors.brandDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: ready
                  ? GirviColors.success.withValues(alpha: 0.08)
                  : GirviColors.warning.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  ready
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: ready ? GirviColors.success : GirviColors.warning,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    ready ? 'Payment total matched' : differenceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: ready ? GirviColors.success : GirviColors.warning,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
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
}

class _InvoicePaymentChip extends StatelessWidget {
  final _InvoicePaymentPart part;

  const _InvoicePaymentChip({required this.part});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: part.color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: part.color.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(part.icon, color: part.color, size: 14),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                part.label,
                style: GoogleFonts.inter(
                  color: GirviColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                part.value,
                style: GoogleFonts.manrope(
                  color: GirviColors.textDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InvoicePaymentTotal extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InvoicePaymentTotal({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GirviStyles.caption.copyWith(fontSize: 12.5)),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
