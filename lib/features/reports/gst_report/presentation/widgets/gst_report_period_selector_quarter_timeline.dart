part of 'gst_report_period_selector.dart';

class _QuarterTimeline extends StatelessWidget {
  const _QuarterTimeline({
    required this.filing,
    required this.workflow,
    required this.disabled,
    required this.canSelectMonth,
    required this.onMonthSelected,
  });

  final GstFilingPeriod filing;
  final GstFilingWorkflowSnapshot? workflow;
  final bool disabled;
  final bool Function(DateTime month) canSelectMonth;
  final ValueChanged<DateTime> onMonthSelected;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 920;
        final width =
            compact ? constraints.maxWidth : (constraints.maxWidth - 30) / 4;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final quarter in filing.financialYearQuarters)
              SizedBox(
                width: width,
                child: _QuarterBlock(
                  quarter: quarter,
                  selectedMonth: filing.month,
                  currentMonth: DateTime(now.year, now.month),
                  completed: workflow?.isQuarterComplete(
                        GstFilingPeriod.fromMonth(quarter.months.first)
                            .quarterKey,
                      ) ??
                      false,
                  disabled: disabled,
                  canSelectMonth: canSelectMonth,
                  onMonthSelected: onMonthSelected,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuarterBlock extends StatelessWidget {
  const _QuarterBlock({
    required this.quarter,
    required this.selectedMonth,
    required this.currentMonth,
    required this.completed,
    required this.disabled,
    required this.canSelectMonth,
    required this.onMonthSelected,
  });

  final GstQuarterCycle quarter;
  final DateTime selectedMonth;
  final DateTime currentMonth;
  final bool completed;
  final bool disabled;
  final bool Function(DateTime month) canSelectMonth;
  final ValueChanged<DateTime> onMonthSelected;

  @override
  Widget build(BuildContext context) {
    final selected =
        quarter.months.any((month) => _sameMonth(month, selectedMonth));
    return SizedBox(
      height: 104,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected
              ? GstReportColors.taxGreen.withValues(alpha: 0.08)
              : GstReportColors.bodySubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? GstReportColors.taxGreen.withValues(alpha: 0.34)
                : GstReportColors.bodyBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${quarter.label} ${GstReportFormatters.shortMonth(quarter.months.first)}-${GstReportFormatters.shortMonth(quarter.months.last)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GstReportStyles.body.copyWith(
                      color: selected || completed
                          ? GstReportColors.taxGreen
                          : GstReportColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (completed)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 17,
                    color: GstReportColors.success,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 14,
              child: completed
                  ? Text(
                      'Quarter filed',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GstReportStyles.body.copyWith(
                        color: GstReportColors.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const Spacer(),
            Row(
              children: [
                for (final month in quarter.months) ...[
                  Expanded(
                    child: _MonthChip(
                      month: month,
                      selected: _sameMonth(month, selectedMonth),
                      current: _sameMonth(month, currentMonth),
                      disabled: disabled || !canSelectMonth(month),
                      onTap: () => onMonthSelected(month),
                    ),
                  ),
                  if (month != quarter.months.last) const SizedBox(width: 6),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({
    required this.month,
    required this.selected,
    required this.current,
    required this.disabled,
    required this.onTap,
  });

  final DateTime month;
  final bool selected;
  final bool current;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = disabled
        ? GstReportColors.textMuted.withValues(alpha: 0.55)
        : selected
            ? GstReportColors.taxGreen
            : GstReportColors.textSecondary;
    return Tooltip(
      message: disabled
          ? '${GstReportFormatters.monthYear(month)} is locked until the month starts'
          : GstReportFormatters.monthYear(month),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? GstReportColors.taxGreen
                : current
                    ? GstReportColors.brandGold.withValues(alpha: 0.13)
                    : disabled
                        ? GstReportColors.bodySubtle.withValues(alpha: 0.55)
                        : GstReportColors.bodyPanel,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? GstReportColors.taxGreen
                  : current
                      ? GstReportColors.brandGold.withValues(alpha: 0.45)
                      : GstReportColors.bodyBorder,
            ),
          ),
          child: Text(
            GstReportFormatters.shortMonth(month),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GstReportStyles.body.copyWith(
              color: selected ? Colors.white : color,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}
