part of 'girvi_invoice_display_editor.dart';

class _OptionGrid extends StatelessWidget {
  const _OptionGrid({
    required this.options,
    required this.accent,
    required this.valueFor,
    required this.onChanged,
  });

  final List<GirviDisplayOption> options;
  final Color accent;
  final bool Function(String key) valueFor;
  final void Function(String key, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 960
            ? 3
            : constraints.maxWidth >= 620
                ? 2
                : 1;
        const gap = 10.0;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 82,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
          ),
          itemCount: options.length,
          itemBuilder: (context, index) {
            final option = options[index];
            return _FieldTile(
              option: option,
              value: valueFor(option.key),
              accent: accent,
              onChanged: (value) => onChanged(option.key, value),
            );
          },
        );
      },
    );
  }
}

class _EditorSummary extends StatelessWidget {
  const _EditorSummary({
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(Icons.tune_rounded, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: BillingSetupColors.textDark,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: BillingSetupColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'EDITABLE',
              style: GoogleFonts.inter(
                color: accent,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupLegend extends StatelessWidget {
  const _GroupLegend({required this.groups, required this.accent});

  final List<String> groups;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: groups
          .map(
            (group) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accent.withValues(alpha: 0.14)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    group.toUpperCase(),
                    style: GoogleFonts.inter(
                      color: BillingSetupColors.textMuted,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _MetalButton extends StatelessWidget {
  const _MetalButton({
    required this.metal,
    required this.selected,
    required this.onTap,
  });

  final String metal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = BillingSetupColors.metalAccent(metal);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.10)
              : BillingSetupColors.inputBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : BillingSetupColors.borderLight,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          GirviBillingMetal.displayName(metal),
          style: GoogleFonts.inter(
            color: selected ? accent : BillingSetupColors.textBody,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _FieldTile extends StatelessWidget {
  const _FieldTile({
    required this.option,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final GirviDisplayOption option;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color:
            value ? accent.withValues(alpha: 0.05) : BillingSetupColors.inputBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: value
              ? accent.withValues(alpha: 0.22)
              : BillingSetupColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: value
                  ? accent.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: value
                    ? accent.withValues(alpha: 0.18)
                    : BillingSetupColors.borderLight,
              ),
            ),
            child: Icon(
              option.icon,
              color: value ? accent : BillingSetupColors.textHint,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w800,
                    color: BillingSetupColors.textBody,
                  ),
                ),
                Text(
                  option.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    color: BillingSetupColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.82,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: accent,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

class GirviDisplayOption {
  const GirviDisplayOption({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.group,
  });

  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final String group;
}
