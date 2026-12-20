part of 'girvi_shared_widgets.dart';

// â”€â”€ Dropdown â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class GirviDropdown<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;

  const GirviDropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GirviStyles.fieldLabel),
        const SizedBox(height: 6),
        Container(
          height: GirviStyles.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: GirviStyles.inputNormal,
          child: Row(children: [
            Icon(icon, color: GirviColors.brandGold, size: 18),
            const SizedBox(width: 10),
            Container(width: 1, height: 22, color: GirviColors.cardBorder),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  items: items,
                  onChanged: onChanged,
                  icon: const Icon(GirviIcons.expandDown,
                      color: GirviColors.textMuted, size: 18),
                  style: GirviStyles.fieldInput,
                  dropdownColor: GirviColors.cardBg,
                  borderRadius: BorderRadius.circular(10),
                  isExpanded: true,
                ),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

// â”€â”€ Read-Only Field â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class GirviReadOnlyField extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool highlighted;

  const GirviReadOnlyField({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: highlighted
          ? BoxDecoration(
              color: GirviColors.brandGold.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: GirviColors.brandGold.withValues(alpha: 0.25)),
            )
          : BoxDecoration(
              color: GirviColors.inputBgLocked,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: GirviColors.divider),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GirviStyles.readOnlyLabel),
          const SizedBox(height: 4),
          Text(
            value,
            style: GirviStyles.readOnlyValue.copyWith(
              color: valueColor ??
                  (highlighted ? GirviColors.brandGold : GirviColors.success),
            ),
          ),
        ],
      ),
    );
  }
}

// â”€â”€ Two-Column Row â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class GirviRowTwo extends StatelessWidget {
  final Widget left;
  final Widget right;
  final double gap;

  const GirviRowTwo({
    super.key,
    required this.left,
    required this.right,
    this.gap = 12,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          SizedBox(width: gap),
          Expanded(child: right),
        ],
      );
}

// â”€â”€ Error Banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class GirviErrorBanner extends StatelessWidget {
  final String message;
  const GirviErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: GirviColors.dangerBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: GirviColors.dangerBorder),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded,
              color: GirviColors.danger, size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Text(message,
                  style: GoogleFonts.inter(
                      color: GirviColors.danger, fontSize: 13))),
        ]),
      );
}

// =============================================================================
// 4. GIRVI TICKET CARD (for list screen)
// =============================================================================

class GirviTicketCard extends StatelessWidget {
  final GirviLoanWithCustomer data;
  final VoidCallback onTap;
  final VoidCallback? onRelease;

  const GirviTicketCard({
    super.key,
    required this.data,
    required this.onTap,
    this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    final loan = data.loan;
    final fmt = NumberFormat('#,##,##0.00', 'en_IN');
    final dateFmt = DateFormat('dd MMM yyyy');

    final statusColor = loan.statusColor;
    final statusBg = loan.statusBgColor;
    final statusLabel = loan.statusLabel;
    final isActive = loan.isActive || loan.isOverdue;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: GirviColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            left: BorderSide(color: statusColor, width: 4),
          ),
          boxShadow: const [
            BoxShadow(
                color: GirviColors.shadowLight,
                blurRadius: 8,
                offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            // â”€â”€ Header row â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(children: [
                // Ticket icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(GirviIcons.ticket, color: statusColor, size: 16),
                ),
                const SizedBox(width: 12),
                // Ticket number + customer
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loan.ticketNo, style: GirviStyles.ticketNumber),
                      const SizedBox(height: 2),
                      Text(data.customerName,
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GirviColors.textDark)),
                      Text(data.customerMobile, style: GirviStyles.caption),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(statusLabel,
                      style:
                          GirviStyles.statusBadge.copyWith(color: statusColor)),
                ),
              ]),
            ),

            // â”€â”€ Divider â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Container(height: 1, color: GirviColors.divider),

            // â”€â”€ Details row â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(children: [
                // Item info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loan.itemDescription,
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: GirviColors.textBody),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(
                          '${loan.metalType} ${loan.metalPurity} Â· ${loan.netWeight.toStringAsFixed(2)}g',
                          style: GirviStyles.caption),
                    ],
                  ),
                ),
                // Loan amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('â‚¹${fmt.format(loan.loanAmount)}',
                        style: GoogleFonts.manrope(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: GirviColors.textDark)),
                    Text('Loan Amount', style: GirviStyles.caption),
                  ],
                ),
              ]),
            ),

            // â”€â”€ Footer row (dates + interest) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: GirviColors.bodyBg,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(14)),
              ),
              child: Row(children: [
                // Start date
                _MiniStat(
                  label: 'Start',
                  value: dateFmt.format(loan.startDate),
                  icon: GirviIcons.dates,
                  color: GirviColors.info,
                ),
                const SizedBox(width: 16),
                // Maturity / release date
                _MiniStat(
                  label: loan.isClosed ? 'Released' : 'Maturity',
                  value: loan.releaseDate != null
                      ? dateFmt.format(loan.releaseDate!)
                      : loan.maturityDate != null
                          ? dateFmt.format(loan.maturityDate!)
                          : 'N/A',
                  icon: loan.isClosed ? GirviIcons.released : GirviIcons.dates,
                  color:
                      loan.isOverdue ? GirviColors.danger : GirviColors.success,
                ),
                const Spacer(),
                // Accrued interest
                if (isActive) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\u20B9${fmt.format(data.netInterestDue)}',
                          style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: loan.isOverdue
                                  ? GirviColors.danger
                                  : GirviColors.warning)),
                      Text('Interest Due', style: GirviStyles.caption),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
                // Release button (only for active)
                if (isActive && onRelease != null)
                  GestureDetector(
                    onTap: onRelease,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: GirviColors.success,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(GirviIcons.release,
                            color: Colors.white, size: 12),
                        const SizedBox(width: 4),
                        Text('Release',
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GirviStyles.caption.copyWith(fontSize: 12.5)),
              Text(value,
                  style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: GirviColors.textDark)),
            ],
          ),
        ],
      );
}
