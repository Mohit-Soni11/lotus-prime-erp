part of 'metal_costing_item_screen.dart';

// â”€â”€ Price Box â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _PriceBox extends StatelessWidget {
  final String label, amount, sub;
  final Color labelColor, amountColor, bg, border;
  final String? badge;
  final Color? badgeColor, badgeBg;

  const _PriceBox({
    required this.label,
    required this.labelColor,
    required this.amount,
    required this.amountColor,
    required this.sub,
    required this.bg,
    required this.border,
    this.badge,
    this.badgeColor,
    this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MetalCostingStyles.rInner),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: labelColor,
              letterSpacing: 0.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Text(
            amount,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: amountColor,
            ),
          ),
          Text(
            sub,
            style: GoogleFonts.inter(
              fontSize: 9,
              color: labelColor,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          if (badge != null) ...[
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge!,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// â”€â”€ Calc Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _CalcCard extends StatelessWidget {
  final String? header;
  final List<Widget> children;

  const _CalcCard({this.header, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: MetalCostingStyles.calcBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null) ...[
            Text(
              header!,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: MetalCostingColors.textMuted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),
          ],
          ...children,
        ],
      ),
    );
  }
}

// â”€â”€ Calc Row â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _CalcRow extends StatelessWidget {
  final String label, val;
  final bool isTotal;

  const _CalcRow(
      {required this.label, required this.val, this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: isTotal ? 6 : 2, bottom: 2),
      child: Column(
        children: [
          if (isTotal)
            const Divider(
                color: MetalCostingColors.divider, height: 1, thickness: 0.5),
          if (isTotal) const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: isTotal
                      ? GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: MetalCostingColors.profitGreen,
                        )
                      : MetalCostingStyles.calcRow,
                ),
              ),
              Text(
                val,
                style: isTotal
                    ? GoogleFonts.robotoMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: MetalCostingColors.profitGreen,
                      )
                    : GoogleFonts.robotoMono(
                        fontSize: 11,
                        color: MetalCostingColors.textBody,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// â”€â”€ Profit Note â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _ProfitNote extends StatelessWidget {
  final String label, note;
  const _ProfitNote({required this.label, required this.note});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: GoogleFonts.inter(
            fontSize: 10, color: MetalCostingColors.textMuted),
        children: [
          TextSpan(
            text: label,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: MetalCostingColors.textBody),
          ),
          TextSpan(text: '  Â·  $note'),
        ],
      ),
    );
  }
}

// â”€â”€ Profit Badge â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _ProfitBadge extends StatelessWidget {
  final String title;
  final double amount;
  final bool positive;
  final bool isWarn;
  final String? note;

  const _ProfitBadge({
    required this.title,
    required this.amount,
    required this.positive,
    this.isWarn = false,
    this.note,
  });

  String _fmt(double v) => 'â‚¹${v.abs().toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d)(?=(\d{2})+\d$)'),
        (m) => '${m[1]},',
      )}';

  @override
  Widget build(BuildContext context) {
    final bg = isWarn
        ? MetalCostingColors.warnAmberBg
        : positive
            ? MetalCostingColors.profitGreenBg
            : MetalCostingColors.lossRedBg;
    final border = isWarn
        ? MetalCostingColors.warnAmberBorder
        : positive
            ? MetalCostingColors.profitGreenBorder
            : MetalCostingColors.lossRedBorder;
    final color = isWarn
        ? MetalCostingColors.warnAmberText
        : positive
            ? MetalCostingColors.profitGreen
            : MetalCostingColors.lossRed;
    final icon = isWarn
        ? 'âš ï¸ '
        : positive
            ? 'â–² '
            : 'â–¼ ';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MetalCostingStyles.rInner),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                  letterSpacing: 0.4,
                ),
              ),
              Text(
                '$icon${_fmt(amount)}',
                style: GoogleFonts.manrope(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 5),
            Text(
              note!,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: isWarn
                    ? const Color(0xFF856404)
                    : MetalCostingColors.textMuted,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
