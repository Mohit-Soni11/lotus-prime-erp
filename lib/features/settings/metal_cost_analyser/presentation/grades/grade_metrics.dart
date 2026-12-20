part of '../metal_valuation_grade_screen.dart';

class _GradeFact extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _GradeFact({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: MetalValuationColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: MetalValuationColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: MetalValuationText.label.copyWith(fontSize: 11)),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.body.copyWith(
              color: valueColor ?? MetalValuationColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeStatusPill extends StatelessWidget {
  final String label;
  final bool active;
  final bool emphasized;

  const _GradeStatusPill({
    required this.label,
    required this.active,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        active ? MetalValuationColors.goldDark : MetalValuationColors.green;
    final foreground = emphasized ? Colors.white : color;
    final background =
        emphasized ? MetalValuationColors.ink : color.withValues(alpha: 0.12);
    final borderColor = emphasized
        ? Colors.white.withValues(alpha: 0.48)
        : color.withValues(alpha: 0.28);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: emphasized ? 14 : 10,
        vertical: emphasized ? 8 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: emphasized
            ? [
                BoxShadow(
                  color: MetalValuationColors.ink.withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: MetalValuationText.label.copyWith(color: foreground),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final _HeroMetricData metric;
  final _GradeTone tone;

  const _HeroMetric({
    required this.metric,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(metric.label, style: MetalValuationText.label),
          const SizedBox(height: 5),
          Text(
            metric.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.value.copyWith(
              color: tone.text,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetricData {
  final String label;
  final String value;

  const _HeroMetricData(this.label, this.value);
}

class _MessagePanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _MessagePanel({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 540,
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(24),
      decoration: valuationPanelDecoration(color: Colors.white),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: MetalValuationColors.goldDark, size: 36),
          const SizedBox(height: 12),
          Text(title, style: MetalValuationText.sectionTitle),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: MetalValuationText.body.copyWith(
              color: MetalValuationColors.mutedInk,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class _GradeTone {
  final List<Color> gradient;
  final Color accent;
  final Color text;

  const _GradeTone({
    required this.gradient,
    required this.accent,
    required this.text,
  });

  static _GradeTone forMetal(String metalType) {
    switch (metalType.trim().toLowerCase()) {
      case 'silver':
        return const _GradeTone(
          gradient: [Color(0xFFF8FAFC), Color(0xFFCBD5E1)],
          accent: Color(0xFF607D8B),
          text: Color(0xFF1F2937),
        );
      case 'platinum':
        return const _GradeTone(
          gradient: [Color(0xFFF8FAFC), Color(0xFFE5E7EB)],
          accent: Color(0xFF475569),
          text: Color(0xFF111827),
        );
      default:
        return const _GradeTone(
          gradient: [Color(0xFFFFF4BF), Color(0xFFE0B11F)],
          accent: Color(0xFFB8860B),
          text: Color(0xFF3B2A08),
        );
    }
  }
}
