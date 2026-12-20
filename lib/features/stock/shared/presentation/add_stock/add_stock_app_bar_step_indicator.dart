part of 'add_stock_app_bar.dart';

class _StepDot extends StatelessWidget {
  final int index;
  final String label;
  final AddStockStep currentStep;
  final Color accentColor;

  const _StepDot({
    required this.index,
    required this.label,
    required this.currentStep,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final done = index < currentStep.index;
    final active = index == currentStep.index;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? accentColor
                : done
                    ? accentColor.withValues(alpha: 0.2)
                    : AddStockColors.shellBorder.withValues(alpha: 0.3),
            shape: BoxShape.circle,
            border: Border.all(
              color: active || done ? accentColor : AddStockColors.shellBorder,
              width: active ? 1.5 : 1.0,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: done
              ? Icon(Icons.check_rounded, size: 14, color: accentColor)
              : Text(
                  '${index + 1}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: active
                        ? AddStockColors.shellBg
                        : AddStockColors.shellTextMuted,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.3,
            color: active ? accentColor : AddStockColors.shellTextMuted,
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool done;
  final Color accentColor;

  const _StepLine({required this.done, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        height: 2.0,
        decoration: BoxDecoration(
          color: done
              ? accentColor
              : AddStockColors.shellBorder.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(999),
          boxShadow: done
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                  )
                ]
              : [],
        ),
      ),
    );
  }
}
