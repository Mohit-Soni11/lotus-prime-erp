part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _PurchasePolicyPrintToggleTile extends StatelessWidget {
  final _PurchasePolicyPrintDefinition definition;
  final bool value;
  final Color accentColor;
  final bool isUpdating;
  final ValueChanged<bool> onChanged;

  const _PurchasePolicyPrintToggleTile({
    required this.definition,
    required this.value,
    required this.accentColor,
    this.isUpdating = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: value
            ? accentColor.withValues(alpha: 0.10)
            : PurchaseEntryColors.shellBg.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value
              ? accentColor.withValues(alpha: 0.42)
              : PurchaseEntryColors.shellBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(
            value ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            color: value ? accentColor : PurchaseEntryColors.shellMuted,
            size: 18,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  definition.label,
                  style: const TextStyle(
                    color: PurchaseEntryColors.shellTitle,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  definition.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PurchaseEntryColors.shellMuted,
                    fontSize: 10.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AnimatedOpacity(
            opacity: isUpdating ? 1 : 0,
            duration: const Duration(milliseconds: 140),
            child: SizedBox(
              width: 14,
              height: 14,
              child: isUpdating
                  ? CircularProgressIndicator(
                      color: accentColor,
                      strokeWidth: 1.7,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeThumbColor: accentColor,
            activeTrackColor: accentColor.withValues(alpha: 0.32),
            inactiveThumbColor: PurchaseEntryColors.shellMuted,
            inactiveTrackColor: PurchaseEntryColors.shellBg,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PurchaseDisplayToggleTile extends StatelessWidget {
  final PurchaseBillingFieldDefinition field;
  final bool value;
  final Color accentColor;
  final bool isUpdating;
  final ValueChanged<bool> onChanged;

  const _PurchaseDisplayToggleTile({
    required this.field,
    required this.value,
    required this.accentColor,
    this.isUpdating = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: value
            ? accentColor.withValues(alpha: 0.10)
            : PurchaseEntryColors.shellBg.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value
              ? accentColor.withValues(alpha: 0.42)
              : PurchaseEntryColors.shellBorder,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.label,
                  style: const TextStyle(
                    color: PurchaseEntryColors.shellTitle,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  field.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PurchaseEntryColors.shellMuted,
                    fontSize: 10.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AnimatedOpacity(
            opacity: isUpdating ? 1 : 0,
            duration: const Duration(milliseconds: 140),
            child: SizedBox(
              width: 14,
              height: 14,
              child: isUpdating
                  ? CircularProgressIndicator(
                      color: accentColor,
                      strokeWidth: 1.7,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeThumbColor: accentColor,
            activeTrackColor: accentColor.withValues(alpha: 0.32),
            inactiveThumbColor: PurchaseEntryColors.shellMuted,
            inactiveTrackColor: PurchaseEntryColors.shellBg,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetricPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
