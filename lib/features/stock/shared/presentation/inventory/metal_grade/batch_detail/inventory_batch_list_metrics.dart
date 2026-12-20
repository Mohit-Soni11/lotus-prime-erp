part of '../../inventory_screen.dart';

class _UnitMetricData {
  final String label;
  final String value;

  const _UnitMetricData(this.label, this.value);
}

class _QuantityMetricStrip extends StatelessWidget {
  final List<_UnitMetricData> metrics;
  final Color accent;

  const _QuantityMetricStrip({
    required this.metrics,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 460;
        if (compact) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final metric in metrics)
                SizedBox(
                  width: (constraints.maxWidth - 8) / 2,
                  child: _UnitMetric(
                    label: metric.label,
                    value: metric.value,
                    accent: accent,
                    highlighted: metric.label == 'Available',
                  ),
                ),
            ],
          );
        }

        return Row(
          children: [
            for (var index = 0; index < metrics.length; index++) ...[
              Expanded(
                child: _UnitMetric(
                  label: metrics[index].label,
                  value: metrics[index].value,
                  accent: accent,
                  highlighted: metrics[index].label == 'Available',
                ),
              ),
              if (index != metrics.length - 1) const SizedBox(width: 8),
            ],
          ],
        );
      },
    );
  }
}

class _MetricSection extends StatelessWidget {
  final String title;
  final List<_UnitMetricData> metrics;

  const _MetricSection({
    required this.title,
    required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: InvColors.textDark,
          ),
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth >= 520
                ? (constraints.maxWidth - 16) / 3
                : (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: itemWidth,
                    child: _UnitMetric(
                      label: metric.label,
                      value: metric.value,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _HuidMetric extends StatelessWidget {
  final String value;
  final Color accent;

  const _HuidMetric({
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HUID',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.35,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w900,
                color: InvColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BatchMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final String? helper;

  const _BatchMetric({
    required this.label,
    required this.value,
    required this.accent,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      height: 80,
      margin: const EdgeInsets.only(left: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.05,
              fontWeight: FontWeight.w900,
              color: InvColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 15.5,
              height: 1.08,
              fontWeight: FontWeight.w900,
              color: InvColors.textDark,
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 2),
            Text(
              helper!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: InvColors.textDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BatchStatusTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _BatchStatusTag({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _UnitMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;
  final bool highlighted;

  const _UnitMetric({
    required this.label,
    required this.value,
    this.accent,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final activeAccent = accent ?? InvColors.textDark;
    return Container(
      constraints: const BoxConstraints(minWidth: 98, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color:
            highlighted ? activeAccent.withValues(alpha: 0.09) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted
              ? activeAccent.withValues(alpha: 0.24)
              : const Color(0xFFE7DAC5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: highlighted ? activeAccent : InvColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: InvColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _GstTag extends StatelessWidget {
  final Color accent;

  const _GstTag({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Text(
        'GST',
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: accent,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _BatchFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _BatchFilterChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? accent : const Color(0xFFFBF8F1),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accent : const Color(0xFFEADCC5),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: selected ? Colors.white : InvColors.textDark,
          ),
        ),
      ),
    );
  }
}
