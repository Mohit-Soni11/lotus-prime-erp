part of 'customer_metal_purchase_metal_detail_screen.dart';

class _LightConfirmationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final Color accent;

  const _LightConfirmationDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 18,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: accent.withValues(alpha: 0.30)),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
        ),
      ),
      content: Text(
        message,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.45,
          letterSpacing: 0,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            foregroundColor: Colors.black,
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            minimumSize: const Size(150, 40),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

class _CheckoutLoadingState extends StatelessWidget {
  const _CheckoutLoadingState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E0D8)),
      ),
      child: const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
    );
  }
}

class _DetailActionBar extends StatelessWidget {
  final Color accent;
  final CustomerMetalPurchaseEntryView view;
  final String periodLabel;
  final String currentDateLabel;
  final int selectedCount;
  final int availableCount;
  final bool allVisibleSelected;
  final ValueChanged<CustomerMetalPurchaseEntryView> onViewChanged;
  final VoidCallback? onSelectAllVisible;
  final VoidCallback? onClearSelection;
  final VoidCallback? onCreateMeltingBatch;

  const _DetailActionBar({
    required this.accent,
    required this.view,
    required this.periodLabel,
    required this.currentDateLabel,
    required this.selectedCount,
    required this.availableCount,
    required this.allVisibleSelected,
    required this.onViewChanged,
    required this.onSelectAllVisible,
    required this.onClearSelection,
    required this.onCreateMeltingBatch,
  });

  @override
  Widget build(BuildContext context) {
    final canSelectForCheckout =
        view == CustomerMetalPurchaseEntryView.available;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E0D8)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _CheckoutPeriodBadge(
            accent: accent,
            periodLabel: periodLabel,
            currentDateLabel: currentDateLabel,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in CustomerMetalPurchaseEntryView.values)
                _EntryViewButton(
                  label: Text(option.label),
                  selected: view == option,
                  accent: accent,
                  onPressed: () => onViewChanged(option),
                ),
            ],
          ),
          if (canSelectForCheckout)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: allVisibleSelected
                      ? onClearSelection
                      : onSelectAllVisible,
                  icon: Icon(
                    allVisibleSelected
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: 18,
                  ),
                  label: Text(
                    allVisibleSelected
                        ? 'Clear Selection'
                        : 'Select All ($availableCount)',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    disabledForegroundColor:
                        Colors.black.withValues(alpha: 0.38),
                    side: const BorderSide(color: Color(0xFFD8D2C8)),
                    minimumSize: const Size(150, 42),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onCreateMeltingBatch,
                  icon: const Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                  ),
                  label: Text(
                    selectedCount == 0
                        ? 'Checkout to Melting'
                        : 'Checkout to Melting ($selectedCount)',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFF1F1F1),
                    disabledForegroundColor:
                        Colors.black.withValues(alpha: 0.45),
                    minimumSize: const Size(190, 42),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CheckoutPeriodBadge extends StatelessWidget {
  final Color accent;
  final String periodLabel;
  final String currentDateLabel;

  const _CheckoutPeriodBadge({
    required this.accent,
    required this.periodLabel,
    required this.currentDateLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 270),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.date_range_rounded, color: accent, size: 20),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Checkout Period',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$periodLabel | Current Date: $currentDateLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryViewButton extends StatelessWidget {
  final Widget label;
  final bool selected;
  final Color accent;
  final VoidCallback onPressed;

  const _EntryViewButton({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? Colors.white : Colors.black;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? accent : const Color(0xFFD8D2C8),
              width: selected ? 1.4 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 16, color: textColor),
                const SizedBox(width: 7),
              ],
              DefaultTextStyle.merge(
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
                child: label,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
