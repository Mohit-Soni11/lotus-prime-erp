part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _DocumentFormatOptionTile extends StatelessWidget {
  final PrintFormat format;
  final bool selected;
  final String shortName;
  final String paperSpec;
  final String useCase;
  final VoidCallback onTap;

  const _DocumentFormatOptionTile({
    required this.format,
    required this.selected,
    required this.shortName,
    required this.paperSpec,
    required this.useCase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.12)
              : PurchaseEntryColors.shellBg.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? PurchaseEntryColors.purchaseAccent
                : PurchaseEntryColors.shellBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            _FormatIcon(format: format),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    format.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? PurchaseEntryColors.purchaseAccent
                          : PurchaseEntryColors.shellTitle,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$shortName  |  $paperSpec  |  $useCase',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: PurchaseEntryColors.shellMuted,
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected
                  ? PurchaseEntryColors.purchaseAccent
                  : PurchaseEntryColors.shellMuted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatIcon extends StatelessWidget {
  final PrintFormat format;

  const _FormatIcon({required this.format});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.28),
        ),
      ),
      child: Icon(
        format.icon,
        color: PurchaseEntryColors.purchaseAccent,
        size: 21,
      ),
    );
  }
}

class _FormatDetailPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FormatDetailPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PurchaseEntryColors.shellBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: PurchaseEntryColors.shellMuted, size: 15),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PurchaseEntryColors.shellTitle,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
