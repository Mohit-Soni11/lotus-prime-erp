part of '../new_girvi_screen.dart';

class _InvoiceCustomerCard extends StatelessWidget {
  final String name;
  final String mobile;
  final bool ready;

  const _InvoiceCustomerCard({
    required this.name,
    required this.mobile,
    required this.ready,
  });

  @override
  Widget build(BuildContext context) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final initials = ready && words.isNotEmpty
        ? words.take(2).map((word) => word[0].toUpperCase()).join()
        : '?';

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: ready
            ? GirviColors.info.withValues(alpha: 0.055)
            : GirviColors.warning.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ready
              ? GirviColors.info.withValues(alpha: 0.18)
              : GirviColors.warning.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ready
                  ? GirviColors.info.withValues(alpha: 0.13)
                  : GirviColors.warning.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              initials,
              style: GoogleFonts.manrope(
                color: ready ? GirviColors.info : GirviColors.warning,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ready ? 'BORROWER' : 'BORROWER REQUIRED',
                  style: GoogleFonts.inter(
                    color: GirviColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: GirviColors.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mobile,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GirviStyles.caption.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ready
                  ? GirviColors.success.withValues(alpha: 0.09)
                  : GirviColors.inputBgLocked,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: ready
                    ? GirviColors.success.withValues(alpha: 0.20)
                    : GirviColors.cardBorder,
              ),
            ),
            child: Icon(
              ready ? Icons.lock_rounded : Icons.person_search_outlined,
              color: ready ? GirviColors.success : GirviColors.textHint,
              size: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceAmountHero extends StatelessWidget {
  final String loanAmount;
  final String duration;

  const _InvoiceAmountHero({
    required this.loanAmount,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GirviColors.brandGold.withValues(alpha: 0.14),
            GirviColors.brandGold.withValues(alpha: 0.045),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: GirviColors.brandGold.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: GirviColors.brandGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  GirviIcons.cash,
                  color: GirviColors.brandDeep,
                  size: 16,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'LOAN TO DISBURSE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: GirviColors.brandDeep,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: GirviColors.cardBg.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: GirviColors.brandGold.withValues(alpha: 0.24),
                  ),
                ),
                child: Text(
                  duration,
                  style: GoogleFonts.inter(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            loanAmount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: GirviColors.textDark,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceDetailSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InvoiceDetailSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: GirviColors.inputBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 8),
            child: Row(
              children: [
                Icon(icon, color: GirviColors.brandGold, size: 15),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: GirviColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.75,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: GirviColors.divider),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 11),
                child: Divider(height: 1, color: GirviColors.divider),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _InvoiceDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InvoiceDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: GirviColors.textHint, size: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: GirviStyles.caption.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            flex: 2,
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: GoogleFonts.manrope(
                color: valueColor ?? GirviColors.textDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
