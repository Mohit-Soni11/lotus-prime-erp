part of 'pos_print_selector_sheet.dart';

class _FormatOptionCard extends StatelessWidget {
  final PrintFormat format;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormatOptionCard({
    required this.format,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? SalesPosColors.brandGold.withValues(alpha: 0.10)
              : SalesPosColors.bodyPanelBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? SalesPosColors.brandGold
                : SalesPosColors.bodyBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
          // Premium Selection Shadow added
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(format.icon,
                color: isSelected
                    ? SalesPosColors.brandGold
                    : SalesPosColors.shellTextMuted,
                size: 24),
            const SizedBox(height: 6),
            Text(
              format.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? SalesPosColors.brandGold
                    : SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                height: 1.3,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: SalesPosColors.brandGold,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaperSizeThumbnail extends StatelessWidget {
  final PrintFormat format;

  const _PaperSizeThumbnail({super.key, required this.format});

  @override
  Widget build(BuildContext context) {
    double width, height;
    switch (format) {
      case PrintFormat.a4:
        width = 56;
        height = 79;
        break;
      case PrintFormat.thermal3inch:
        width = 28;
        height = 90;
        break;
      case PrintFormat.thermal2inch:
        width = 20;
        height = 90;
        break;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
                color: SalesPosColors.brandGold.withValues(alpha: 0.6),
                width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(2, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
              children: List.generate(
                format == PrintFormat.a4 ? 6 : 8,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Container(
                    height: 2,
                    width: i == 0
                        ? double.infinity
                        : (i % 3 == 0 ? width * 0.5 : width * 0.8),
                    color: i == 0
                        ? Colors.black.withValues(alpha: 0.7)
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          format.subtitle.split(' - ').first.trim(),
          style: const TextStyle(
              color: SalesPosColors.shellTextMuted,
              fontSize: SalesPosStyles.fontCaption),
        ),
      ],
    );
  }
}

class _PrintModeSelector extends StatelessWidget {
  const _PrintModeSelector({
    required this.value,
    required this.onChanged,
  });

  final LotusPrintColorMode value;
  final ValueChanged<LotusPrintColorMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SalesPosColors.shellBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SalesPosColors.shellBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PrintModeOption(
            label: 'Colour',
            icon: Icons.palette_rounded,
            selected: value == LotusPrintColorMode.color,
            onTap: () => onChanged(LotusPrintColorMode.color),
          ),
          _PrintModeOption(
            label: 'B&W',
            icon: Icons.contrast_rounded,
            selected: value == LotusPrintColorMode.blackAndWhite,
            onTap: () => onChanged(LotusPrintColorMode.blackAndWhite),
          ),
        ],
      ),
    );
  }
}

class _PrintModeOption extends StatelessWidget {
  const _PrintModeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: selected ? SalesPosColors.brandGold : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.black : SalesPosColors.shellTextMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.black : SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopyStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _CopyStepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(
          icon: Icons.remove,
          onTap: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 36,
          child: Text(
            value.toString(),
            textAlign: TextAlign.center,
            // Selection text uses brand gold and a larger font.
            style: const TextStyle(
                color: SalesPosColors.brandGold,
                fontSize: SalesPosStyles.fontTitle,
                fontWeight: FontWeight.w900),
          ),
        ),
        _StepBtn(
          icon: Icons.add,
          onTap: value < 5 ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: enabled
              ? SalesPosColors.brandGold.withValues(alpha: 0.12)
              : SalesPosColors.bodyBorder.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled
                ? SalesPosColors.brandGold.withValues(alpha: 0.40)
                : SalesPosColors.bodyBorder,
          ),
        ),
        child: Icon(icon,
            size: 16,
            color: enabled
                ? SalesPosColors.brandGold
                : SalesPosColors.shellTextMuted),
      ),
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) => Container(
        height: 1.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            SalesPosColors.brandGold.withValues(alpha: 0.03),
            SalesPosColors.brandGold.withValues(alpha: 0.30),
            SalesPosColors.brandGold.withValues(alpha: 0.03),
          ]),
        ),
      );
}
