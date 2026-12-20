part of '../market_refill_report_screen.dart';

class _RefillIconBox extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final double size;

  const _RefillIconBox({
    required this.icon,
    required this.accent,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(size >= 50 ? 16 : 13),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, color: accent, size: size >= 50 ? 28 : 21),
    );
  }
}

class _RefillBadge extends StatelessWidget {
  final String label;
  final Color accent;

  const _RefillBadge({
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          color: accent,
        ),
      ),
    );
  }
}

class _RefillEmptyState extends StatelessWidget {
  final String message;

  const _RefillEmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7EF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8DDC9)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: _refillMutedStyle(),
      ),
    );
  }
}

class _MarketRefillError extends StatelessWidget {
  final String message;

  const _MarketRefillError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: InvColors.dangerBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: InvColors.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: InvColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: InvColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _panelDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: const Color(0xFFE8DDC9)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.055),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

TextStyle _refillStrongStyle({double fontSize = 14}) {
  return GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w900,
    color: InvColors.textDark,
  );
}

TextStyle _refillMutedStyle({double fontSize = 12}) {
  return GoogleFonts.inter(
    fontSize: fontSize,
    fontWeight: FontWeight.w800,
    color: InvColors.textMuted,
  );
}

TextStyle _tableHeadStyle() {
  return GoogleFonts.inter(
    fontSize: 10.5,
    fontWeight: FontWeight.w900,
    color: InvColors.textMuted,
  );
}

String _formatQty(int value, String unitLabel) {
  final clean = unitLabel.trim().toLowerCase();
  final unit = clean.isEmpty || clean == 'unit' ? 'unit' : clean;
  return '${_refillNumberFormat.format(value)} $unit';
}

String _weight(double value) => _refillWeightFormat.format(value);

String _date(DateTime? value) {
  if (value == null) return 'Not checked out yet';
  return _refillDateFormat.format(value);
}

String _marketGroupTitle(MarketRefillItemRow row) {
  switch (row.metal.trim().toLowerCase()) {
    case 'gold':
      return row.gradeLabel.trim().isEmpty
          ? 'Gold Grade Not Tagged'
          : row.gradeLabel;
    case 'silver':
      return row.companyLabel;
    default:
      return row.gradeLabel.trim().isEmpty ? row.metal : row.gradeLabel;
  }
}

Color _metalAccent(String metal) {
  switch (metal.toLowerCase()) {
    case 'silver':
      return const Color(0xFF64748B);
    case 'diamond':
      return const Color(0xFF0EA5E9);
    case 'platinum':
      return const Color(0xFF475569);
    case 'gold':
      return InvColors.brandGold;
    default:
      return const Color(0xFF64748B);
  }
}

IconData _metalIcon(String metal) {
  switch (metal.toLowerCase()) {
    case 'silver':
      return Icons.circle_outlined;
    case 'diamond':
      return Icons.diamond_rounded;
    case 'platinum':
      return Icons.radio_button_checked_rounded;
    case 'gold':
      return Icons.workspace_premium_rounded;
    default:
      return Icons.inventory_2_rounded;
  }
}
