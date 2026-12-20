part of 'gst_filing_segment_card.dart';

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.tint,
  });

  final String label;
  final String value;
  final Color accent;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.50),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: GstReportColors.textSecondary,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: GstReportColors.textPrimary,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilingStatePill extends StatelessWidget {
  const _FilingStatePill({
    required this.filed,
    required this.noSales,
    required this.accent,
  });

  final bool filed;
  final bool noSales;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final color = filed
        ? GstReportColors.success
        : noSales
            ? GstReportColors.textMuted
            : accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            filed
                ? Icons.check_circle_rounded
                : noSales
                    ? Icons.block_rounded
                    : Icons.pending_actions_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            filed
                ? 'Completed'
                : noSales
                    ? 'No Sales'
                    : 'Pending',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionButton extends StatelessWidget {
  const _CompletionButton({
    required this.filed,
    required this.noSales,
    required this.accent,
    required this.enabled,
    required this.disabledReason,
    required this.onPressed,
  });

  final bool filed;
  final bool noSales;
  final Color accent;
  final bool enabled;
  final String? disabledReason;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final active = enabled && !filed && !noSales;
    final color = filed
        ? GstReportColors.success
        : noSales
            ? GstReportColors.textMuted
            : accent;
    return Tooltip(
      message: filed
          ? 'GST filing is already completed for this workspace'
          : noSales
              ? 'No GST sales found for this workspace in this period'
              : active
                  ? 'Review and complete this GST filing workspace'
                  : disabledReason ??
                      'Available after this GST month is complete',
      child: FilledButton.icon(
        onPressed: active ? onPressed : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: color.withValues(alpha: filed ? 0.12 : 0.92),
          foregroundColor: filed ? GstReportColors.success : Colors.white,
          disabledForegroundColor:
              GstReportColors.textMuted.withValues(alpha: 0.65),
          disabledBackgroundColor: GstReportColors.bodySubtle,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        icon: Icon(
          filed
              ? Icons.check_circle_rounded
              : noSales
                  ? Icons.block_rounded
                  : Icons.verified_rounded,
          size: 17,
        ),
        label: Text(
          filed
              ? 'Filing Completed'
              : noSales
                  ? 'No Filing Required'
                  : 'Complete Filing',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _SegmentPalette {
  const _SegmentPalette({
    required this.accent,
    required this.surface,
    required this.tint,
    required this.gradient,
  });

  final Color accent;
  final Color surface;
  final Color tint;
  final LinearGradient gradient;
}
