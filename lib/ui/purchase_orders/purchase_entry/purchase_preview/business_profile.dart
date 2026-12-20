part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _PurchaseInvoiceActionStatus extends StatelessWidget {
  final bool isReady;
  final bool isFinalized;
  final bool isPrinted;
  final bool isBusy;

  const _PurchaseInvoiceActionStatus({
    required this.isReady,
    required this.isFinalized,
    required this.isPrinted,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isPrinted
        ? PurchaseEntryColors.purchaseAccent
        : isFinalized
            ? PurchaseEntryColors.success
            : isReady
                ? PurchaseEntryColors.purchaseAccent
                : PurchaseEntryColors.warning;
    final title = isPrinted
        ? 'Invoice Printed'
        : isFinalized
            ? 'Invoice Finalized'
            : isReady
                ? 'Ready to Finalize'
                : 'Preparing Invoice';
    final subtitle = isBusy
        ? 'Working'
        : isPrinted
            ? 'Printed'
            : isFinalized
                ? 'Saved'
                : isReady
                    ? 'Draft'
                    : 'Please wait';

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.30)),
          ),
          child: Icon(
            isBusy
                ? Icons.sync_rounded
                : isPrinted
                    ? Icons.local_printshop_rounded
                    : isFinalized
                        ? Icons.verified_rounded
                        : isReady
                            ? Icons.receipt_long_rounded
                            : Icons.hourglass_top_rounded,
            color: accent,
            size: 19,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'INVOICE COMPLETION',
                style: TextStyle(
                  color: PurchaseEntryColors.shellMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: PurchaseEntryColors.shellTitle,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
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
            border: Border.all(color: accent.withValues(alpha: 0.28)),
          ),
          child: Text(
            subtitle,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _PurchaseInvoiceActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color accentColor;
  final bool filled;
  final bool isPrimary;
  final bool isBusy;

  const _PurchaseInvoiceActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.accentColor,
    this.filled = false,
    this.isPrimary = false,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = isPrimary ? 52.0 : 42.0;
    final foreground = filled ? Colors.white : accentColor;
    final background = filled ? accentColor : Colors.transparent;
    final disabledColor = PurchaseEntryColors.shellMuted.withValues(
      alpha: 0.60,
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: filled
          ? ElevatedButton.icon(
              onPressed: onPressed,
              icon: _buttonIcon(foreground),
              label: _buttonLabel(foreground),
              style: ElevatedButton.styleFrom(
                backgroundColor: background,
                foregroundColor: foreground,
                disabledBackgroundColor: accentColor.withValues(alpha: 0.26),
                disabledForegroundColor: disabledColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: _buttonIcon(foreground),
              label: _buttonLabel(foreground),
              style: OutlinedButton.styleFrom(
                foregroundColor: foreground,
                disabledForegroundColor: disabledColor,
                side: BorderSide(
                  color: onPressed == null
                      ? PurchaseEntryColors.shellBorder
                      : accentColor.withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
    );
  }

  Widget _buttonIcon(Color color) {
    if (!isBusy) return Icon(icon, size: 18);
    return SizedBox(
      width: 17,
      height: 17,
      child: CircularProgressIndicator(
        color: color,
        strokeWidth: 2,
      ),
    );
  }

  Widget _buttonLabel(Color color) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PurchaseBusinessPrintProfileCard extends StatelessWidget {
  final ShopPrintInformationState? state;
  final bool isLoading;
  final VoidCallback onConfigure;
  final Future<void> Function() onReload;

  const _PurchaseBusinessPrintProfileCard({
    required this.state,
    required this.isLoading,
    required this.onConfigure,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading || state == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PurchaseEntryColors.shellPanel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PurchaseEntryColors.shellBorder),
        ),
        child: Row(
          children: [
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PurchaseEntryColors.success,
                ),
              )
            else
              const Icon(
                Icons.error_outline_rounded,
                color: PurchaseEntryColors.warning,
                size: 18,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isLoading
                    ? 'Loading business print profile...'
                    : 'Business print profile could not be loaded.',
                style: const TextStyle(
                  color: PurchaseEntryColors.shellMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (!isLoading)
              TextButton(
                onPressed: () => onReload(),
                child: const Text('Reload'),
              ),
          ],
        ),
      );
    }

    final loadedState = state!;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: PurchaseEntryColors.success.withValues(alpha: 0.32),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: PurchaseEntryColors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: PurchaseEntryColors.success,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Business details on this invoice',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: PurchaseEntryColors.shellTitle,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Controls logo, header, contact and statutory fields',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: PurchaseEntryColors.shellMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: PurchaseEntryColors.shellBorder, height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _PurchaseBusinessMetricPill(
                        icon: Icons.toggle_on_rounded,
                        label:
                            '${loadedState.enabledCount}/${loadedState.configuredCount} Enabled',
                        color: PurchaseEntryColors.success,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PurchaseBusinessMetricPill(
                        icon: Icons.inventory_2_rounded,
                        label: '${loadedState.missingCount} Missing',
                        color: loadedState.missingCount == 0
                            ? PurchaseEntryColors.success
                            : PurchaseEntryColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onConfigure,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('CONFIGURE'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PurchaseEntryColors.success,
                          side: BorderSide(
                            color: PurchaseEntryColors.success.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          minimumSize: const Size.fromHeight(40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => onReload(),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('RELOAD'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PurchaseEntryColors.shellMuted,
                        side: const BorderSide(
                          color: PurchaseEntryColors.shellBorder,
                        ),
                        minimumSize: const Size(104, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseBusinessMetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _PurchaseBusinessMetricPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
