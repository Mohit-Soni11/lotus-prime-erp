part of '../contact_recovery_screen.dart';

class _CaseIdentity extends StatelessWidget {
  final ContactRecoveryCase item;
  final String maturityLabel;

  const _CaseIdentity({
    required this.item,
    required this.maturityLabel,
  });

  @override
  Widget build(BuildContext context) {
    final account = item.account;
    final loan = item.loan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                account.customerName,
                style: GirviStyles.sectionTitle.copyWith(fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _StageBadge(item: item),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _InfoPill(label: 'Invoice', value: loan.ticketNo),
            _InfoPill(label: 'Mobile', value: account.customerMobile),
            _InfoPill(label: 'Maturity Date', value: maturityLabel),
          ],
        ),
        const SizedBox(height: 10),
        _CaseDurationPanel(item: item),
        const SizedBox(height: 10),
        _PledgedItemSummary(item: item),
        const SizedBox(height: 8),
        Text(
          account.customerAddress.isEmpty
              ? 'Address not available'
              : account.customerAddress,
          style: GirviStyles.caption.copyWith(fontSize: 12.5),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (item.latestAction != null) ...[
          const SizedBox(height: 8),
          _NoticeActivityLine(item: item),
        ],
      ],
    );
  }
}

class _NoticeActivityLine extends StatelessWidget {
  final ContactRecoveryCase item;

  const _NoticeActivityLine({required this.item});

  @override
  Widget build(BuildContext context) {
    final action = item.latestAction!;
    final timestamp = DateFormat('dd MMM yyyy, hh:mm a').format(
      action.actionAt,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: item.accentBg.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: item.accentColor.withValues(alpha: 0.22)),
      ),
      child: Text(
        '${action.displayLabel} on $timestamp',
        style: GirviStyles.caption.copyWith(
          color: GirviColors.textDark,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _CaseDurationPanel extends StatelessWidget {
  final ContactRecoveryCase item;

  const _CaseDurationPanel({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: GirviColors.bodyBg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final actual = _DurationBlock(
            icon: Icons.calendar_month_rounded,
            title: 'Loan Age',
            primary: item.loanAgeLabel,
            secondary:
                'Since ${DateFormat('dd MMM yyyy').format(item.loan.startDate)}',
            color: GirviColors.info,
          );
          final chargeable = _DurationBlock(
            icon: Icons.percent_rounded,
            title: 'Interest Calculation Period',
            primary: item.chargeableInterestMonthsLabel,
            secondary: 'Full months used for billing',
            color: GirviColors.brandDeep,
            highlight: true,
          );

          if (compact) {
            return Column(
              children: [
                actual,
                const SizedBox(height: 8),
                chargeable,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: actual),
              const SizedBox(width: 8),
              Expanded(child: chargeable),
            ],
          );
        },
      ),
    );
  }
}

class _DurationBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final String primary;
  final String secondary;
  final Color color;
  final bool highlight;

  const _DurationBlock({
    required this.icon,
    required this.title,
    required this.primary,
    required this.secondary,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 78),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: highlight ? color.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.22)),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GirviStyles.caption.copyWith(
                    color: GirviColors.textDark,
                    fontSize: 12.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  primary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: highlight
                        ? GirviColors.brandDeep
                        : GirviColors.textDark,
                    fontSize: highlight ? 14.4 : 13.8,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  secondary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GirviStyles.caption.copyWith(
                    color: GirviColors.textMuted,
                    fontSize: 11.8,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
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

class _PledgedItemSummary extends StatelessWidget {
  final ContactRecoveryCase item;

  const _PledgedItemSummary({required this.item});

  @override
  Widget build(BuildContext context) {
    final loan = item.loan;
    final attributes = <_ItemAttribute>[
      _ItemAttribute('Metal Type', loan.metalTypeEnum.displayName),
      if (loan.metalPurity.trim().isNotEmpty)
        _ItemAttribute('Purity', loan.metalPurity.trim()),
      _ItemAttribute('Pieces', _pieces(loan.itemCount)),
      _ItemAttribute('Gross Weight', _weight(loan.grossWeight)),
      if (loan.stoneWeight > 0)
        _ItemAttribute('Less Weight', _weight(loan.stoneWeight)),
      _ItemAttribute('Net Weight', _weight(loan.netWeight)),
    ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: GirviColors.brandGold.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: GirviColors.brandGold.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _itemTitle(),
            style: GirviStyles.caption.copyWith(
              color: GirviColors.textDark,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: attributes
                .map((attribute) => _ItemAttributeChip(attribute: attribute))
                .toList(),
          ),
        ],
      ),
    );
  }

  String _itemTitle() {
    final raw = item.loan.itemDescription.trim();
    if (raw.isEmpty) return _titleCase(item.loan.itemSummary);
    final firstPart = raw.split('|').first.trim();
    final serialMatch = RegExp(r'^#\s*(\d+)\s*(.*)$').firstMatch(firstPart);
    if (serialMatch != null) {
      final serial = serialMatch.group(1) ?? '';
      final name = _titleCase(serialMatch.group(2)?.trim() ?? '');
      if (name.isEmpty) return 'Serial Number $serial';
      return 'Serial Number $serial - $name';
    }
    return _titleCase(firstPart);
  }

  String _titleCase(String value) {
    final cleaned = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return cleaned;
    return cleaned.split(' ').map((part) {
      if (part.isEmpty || RegExp(r'\d').hasMatch(part)) return part;
      if (part == part.toUpperCase()) return part;
      return '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}';
    }).join(' ');
  }

  String _pieces(int count) => '$count piece${count == 1 ? '' : 's'}';

  String _weight(double value) => '${value.toStringAsFixed(3)} g';
}

class _ItemAttribute {
  final String label;
  final String value;

  const _ItemAttribute(this.label, this.value);
}

class _ItemAttributeChip extends StatelessWidget {
  final _ItemAttribute attribute;

  const _ItemAttributeChip({required this.attribute});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          children: [
            TextSpan(
              text: '${attribute.label}: ',
              style: GirviStyles.caption.copyWith(
                color: GirviColors.textDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(
              text: attribute.value,
              style: GirviStyles.caption.copyWith(
                color: GirviColors.textDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseAmounts extends StatelessWidget {
  final ContactRecoveryCase item;

  const _CaseAmounts({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.stage == ContactRecoveryStage.settled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GirviColors.successBg,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: GirviColors.success.withValues(alpha: 0.25)),
        ),
        child: Text(
          '${item.recoveryDisposition?.dbValue ?? 'RECOVERY CLOSED'} · Account closed. Recovery due is recorded in the Girvi Account.',
          style: GoogleFonts.inter(
            color: GirviColors.textDark,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }
    final account = item.account;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720
            ? 4
            : constraints.maxWidth >= 360
                ? 2
                : 1;
        final tileWidth = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(
              width: tileWidth,
              child: _AmountTile(
                label: 'Principal Due',
                value: _money(account.principalDue),
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _AmountTile(
                label: 'Interest Due',
                value: _money(account.netInterestDue),
                accent: GirviColors.danger,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _AmountTile(
                label: 'Total Payable',
                value: _money(account.totalPayable),
                accent: GirviColors.danger,
                emphasis: true,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _AmountTile(
                label: 'Overdue Age',
                value: item.overdueAgeMonthsDaysLabel,
                accent: GirviColors.brandDeep,
              ),
            ),
          ],
        );
      },
    );
  }

  String _money(double value) =>
      'Rs ${NumberFormat('#,##,##0', 'en_IN').format(value)}';
}
