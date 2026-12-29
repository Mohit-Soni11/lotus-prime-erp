part of 'customer_metal_purchase_metal_detail_screen.dart';

class _DispatchDialog extends StatefulWidget {
  const _DispatchDialog(
      {required this.metal,
      required this.count,
      required this.net,
      required this.pending,
      required this.unpaid});
  final String metal;
  final int count, unpaid;
  final double net, pending;
  @override
  State<_DispatchDialog> createState() => _DispatchDialogState();
}

class _DispatchDialogState extends State<_DispatchDialog> {
  late DateTime _today;
  Timer? _rollover;

  @override
  void initState() {
    super.initState();
    _updateDay();
  }

  void _updateDay() {
    _today = DateTime.now();
    final midnight = DateTime(_today.year, _today.month, _today.day + 1);
    _rollover?.cancel();
    _rollover = Timer(midnight.difference(_today), () {
      if (mounted) setState(_updateDay);
    });
  }

  @override
  void dispose() {
    _rollover?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      title: const Text('Checkout to Melting', style: MeltingTheme.heading),
      content: SizedBox(
          width: 458,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Only the selected items will be sent for melting.',
                    style: MeltingTheme.body),
                const SizedBox(height: 16),
                MeltingFacts({
                  'Dispatch date': MeltingTheme.day.format(_today),
                  'Metal': widget.metal,
                  'Selected items': '${widget.count}',
                  'Net weight': '${widget.net.toStringAsFixed(3)} g'
                }, highlight: true),
                if (widget.unpaid > 0) ...[
                  const SizedBox(height: 14),
                  Text(
                      '${MeltingTheme.money.format(widget.pending)} payout pending on ${widget.unpaid} item(s). This payment will remain due.',
                      style: MeltingTheme.body
                          .copyWith(color: MeltingTheme.error)),
                ],
                const SizedBox(height: 14),
                const Text(
                    'Once sent, these items cannot be returned to the seller. Use Receive Metal when the mint returns the metal and test report.',
                    style: MeltingTheme.caption),
              ])),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      actions: [
        OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton.icon(
            icon: const Icon(Icons.outbox_outlined, size: 19),
            onPressed: () {
              if (!DateUtils.isSameDay(_today, DateTime.now())) {
                setState(_updateDay);
                return;
              }
              Navigator.pop(context, true);
            },
            label: const Text('Confirm Checkout')),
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
  final String periodTitle;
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
    required this.periodTitle,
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
            periodTitle: periodTitle,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in CustomerMetalPurchaseEntryView.values)
                _EntryViewButton(
                  label: Text(option.label),
                  selected: view == option,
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
                  style: MeltingTheme.secondaryButton,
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
                  style: MeltingTheme.primary,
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
  final String periodTitle;

  const _CheckoutPeriodBadge({
    required this.accent,
    required this.periodLabel,
    required this.periodTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.date_range_rounded,
              color: MeltingTheme.ink, size: 20),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  periodTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  periodLabel,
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

  final VoidCallback onPressed;

  const _EntryViewButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? MeltingTheme.goldInk : MeltingTheme.ink;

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
            color: selected ? MeltingTheme.selected : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? MeltingTheme.border : const Color(0xFFD8D2C8),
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
