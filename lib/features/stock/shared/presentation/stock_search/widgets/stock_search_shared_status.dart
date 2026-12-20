part of '../stock_search_screen.dart';

class _ResultCount extends StatelessWidget {
  final int count;

  const _ResultCount({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: InvColors.metalBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: InvColors.metalBorder),
      ),
      child: Text(
        '$count records',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: InvColors.goldChipText,
        ),
      ),
    );
  }
}

class _SectionIcon extends StatelessWidget {
  final IconData icon;
  final Color accent;

  const _SectionIcon({
    required this.icon,
    this.accent = InvColors.brandGold,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: accent, size: 21),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(54),
      child: Column(
        children: [
          _SectionIcon(icon: icon),
          const SizedBox(height: 14),
          Text(title, style: InvStyles.pageTitle.copyWith(fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: InvStyles.pageSubtitle.copyWith(color: InvColors.textBody),
          ),
        ],
      ),
    );
  }
}

class _ShellIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ShellIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  State<_ShellIconButton> createState() => _ShellIconButtonState();
}

class _ShellIconButtonState extends State<_ShellIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hovered
                ? InvColors.shellBg
                : InvColors.shellBorder.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: _hovered ? InvColors.brandGold : InvColors.shellBorder,
              width: _hovered ? 1.5 : 1,
            ),
          ),
          child: Icon(
            widget.icon,
            color: _hovered ? InvColors.brandGold : InvColors.shellTextTitle,
            size: 19,
          ),
        ),
      ),
    );
  }
}

class _AppBarDivider extends StatelessWidget {
  const _AppBarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 30, color: InvColors.shellBorder);
  }
}

class _OnlineBadge extends StatelessWidget {
  final Animation<double> pulse;

  const _OnlineBadge({required this.pulse});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: InvColors.onlineGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border:
            Border.all(color: InvColors.onlineGreen.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, _) {
              return Container(
                width: 17,
                height: 17,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: InvColors.onlineGreen
                      .withValues(alpha: 0.14 + (pulse.value * 0.18)),
                ),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: InvColors.onlineGreen,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          Text(
            'SYSTEM ONLINE',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: InvColors.onlineGreen,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration({
  required IconData icon,
  required String hint,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: InvColors.textHint,
    ),
    prefixIcon: Icon(icon, color: InvColors.brandGold, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: InvColors.cardBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: InvColors.brandGold, width: 1.4),
    ),
  );
}

String _grams(double value) => '${value.toStringAsFixed(3)} g';

String _percent(double value) {
  if (value == value.roundToDouble()) return '${value.toStringAsFixed(0)}%';
  return '${value.toStringAsFixed(2)}%';
}

String _clean(String value) {
  final cleaned = value.trim();
  return cleaned.isEmpty ? 'Not recorded' : cleaned;
}

String _formatDateTime(DateTime? value) {
  if (value == null) return 'Not recorded';
  return '${_dateFormat.format(value)}, ${_timeFormat.format(value)}';
}

String _signedQuantity(int value) {
  if (value > 0) return '+$value pcs';
  if (value < 0) return '$value pcs';
  return '0 pcs';
}

String _signedWeight(double value) {
  if (value > 0) return '+${_grams(value)}';
  if (value < 0) return '-${_grams(value.abs())}';
  return _grams(0);
}

String _stockLifecycleLabel(String status) {
  switch (status.trim().toLowerCase()) {
    case 'sold':
      return 'Sold';
    case 'reserved':
      return 'Reserved';
    case 'on hold':
    case 'hold':
      return 'On Hold';
    case 'returned':
      return 'Returned';
    case 'transferred':
      return 'Transferred';
    case 'damaged':
      return 'Damaged';
    case 'archived':
    case 'deleted':
      return 'Archived';
    default:
      return 'Available';
  }
}

Color _stockLifecycleColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'sold':
      return InvColors.danger;
    case 'reserved':
    case 'on hold':
    case 'hold':
      return const Color(0xFFF59E0B);
    case 'returned':
    case 'transferred':
      return const Color(0xFF2563EB);
    case 'damaged':
    case 'archived':
    case 'deleted':
      return const Color(0xFF64748B);
    default:
      return InvColors.success;
  }
}

Color _movementColor(StockUnitHistoryEvent event) {
  if (event.isSale) return InvColors.danger;
  if (event.isRestore) return const Color(0xFF2563EB);
  if (event.isInbound) return InvColors.success;
  return InvColors.brandGold;
}

IconData _movementIcon(StockUnitHistoryEvent event) {
  if (event.isSale) return Icons.point_of_sale_rounded;
  if (event.isRestore) return Icons.restore_rounded;
  if (event.isInbound) return Icons.add_business_rounded;
  return Icons.timeline_rounded;
}

Color _metalColor(String metal) {
  switch (metal.toLowerCase()) {
    case 'silver':
      return const Color(0xFF64748B);
    case 'diamond':
      return const Color(0xFF0EA5E9);
    case 'platinum':
      return const Color(0xFF475569);
    default:
      return InvColors.brandGold;
  }
}

IconData _metalIcon(String metal) {
  switch (metal.toLowerCase()) {
    case 'diamond':
      return Icons.diamond_rounded;
    case 'silver':
      return Icons.circle_outlined;
    case 'platinum':
      return Icons.radio_button_checked_rounded;
    default:
      return Icons.workspace_premium_rounded;
  }
}
