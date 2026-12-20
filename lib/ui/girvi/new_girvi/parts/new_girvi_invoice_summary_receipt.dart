part of '../new_girvi_screen.dart';

class _InvoiceReadinessCard extends StatelessWidget {
  final bool customerReady;
  final bool itemsReady;
  final bool amountReady;
  final bool paymentReady;
  final bool kycAttached;

  const _InvoiceReadinessCard({
    required this.customerReady,
    required this.itemsReady,
    required this.amountReady,
    required this.paymentReady,
    required this.kycAttached,
  });

  @override
  Widget build(BuildContext context) {
    final allReady = customerReady && itemsReady && amountReady && paymentReady;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: allReady
            ? GirviColors.success.withValues(alpha: 0.055)
            : GirviColors.warning.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: allReady
              ? GirviColors.success.withValues(alpha: 0.20)
              : GirviColors.warning.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                allReady ? Icons.verified_rounded : Icons.fact_check_outlined,
                color: allReady ? GirviColors.success : GirviColors.warning,
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  allReady ? 'READY TO CREATE INVOICE' : 'INVOICE CHECKLIST',
                  style: GoogleFonts.inter(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.55,
                  ),
                ),
              ),
              _InvoiceOptionalBadge(
                label: kycAttached ? 'KYC ATTACHED' : 'KYC OPTIONAL',
                active: kycAttached,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _InvoiceCheckChip(label: 'Customer', complete: customerReady),
              _InvoiceCheckChip(label: 'Items', complete: itemsReady),
              _InvoiceCheckChip(label: 'Loan', complete: amountReady),
              _InvoiceCheckChip(label: 'Payment', complete: paymentReady),
            ],
          ),
        ],
      ),
    );
  }
}

class _InvoiceCheckChip extends StatelessWidget {
  final String label;
  final bool complete;

  const _InvoiceCheckChip({
    required this.label,
    required this.complete,
  });

  @override
  Widget build(BuildContext context) {
    final color = complete ? GirviColors.success : GirviColors.textHint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: complete
            ? GirviColors.success.withValues(alpha: 0.09)
            : GirviColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            complete
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: color,
            size: 12,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              color: complete ? GirviColors.textDark : GirviColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceOptionalBadge extends StatelessWidget {
  final String label;
  final bool active;

  const _InvoiceOptionalBadge({
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? GirviColors.success : GirviColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.35,
        ),
      ),
    );
  }
}

class _TicketActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final bool busy;
  final VoidCallback? onTap;

  const _TicketActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    this.busy = false,
    this.onTap,
  });

  @override
  State<_TicketActionButton> createState() => _TicketActionButtonState();
}

class _TicketActionButtonState extends State<_TicketActionButton> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hovered == value) return;
      setState(() => _hovered = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final bg = widget.filled
        ? GirviColors.brandGold
        : (_hovered && enabled ? GirviColors.brandGoldLight : Colors.white);
    final fg = widget.filled ? GirviColors.shellBg : GirviColors.brandDeep;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? bg : GirviColors.inputBgLocked,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.filled
                  ? GirviColors.brandGold
                  : GirviColors.brandGold.withValues(alpha: 0.55),
            ),
            boxShadow: widget.filled && enabled
                ? [
                    BoxShadow(
                      color: GirviColors.brandGold.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: widget.busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: GirviColors.shellBg,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, color: fg, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
