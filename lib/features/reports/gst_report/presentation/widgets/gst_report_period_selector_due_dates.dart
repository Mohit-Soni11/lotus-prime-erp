part of 'gst_report_period_selector.dart';

class _DueDateStrip extends StatelessWidget {
  const _DueDateStrip({
    required this.filing,
    required this.stateCode,
    required this.snapshot,
    required this.workflow,
  });

  final GstFilingPeriod filing;
  final String stateCode;
  final GstReportSnapshot? snapshot;
  final GstFilingWorkflowSnapshot? workflow;

  @override
  Widget build(BuildContext context) {
    final gstr3bDue = filing.gstr3bDueDateForStateCode(stateCode);
    final monthLabel = GstReportFormatters.monthYear(filing.month);
    final monthlyStatus = workflow?.statusFor(GstFilingTask.monthlyTaxPayment);
    final iffStatus = workflow?.statusFor(GstFilingTask.b2bIffUpload);
    final quarterStatus = workflow?.statusFor(GstFilingTask.quarterReturnFiled);
    final b2bInvoices = snapshot?.gstr1B2bInvoices ?? const <GstInvoiceRow>[];
    final b2bTax = _sum(b2bInvoices, (row) => row.gstAmount);
    final monthlyAmount = monthlyStatus?.completed ?? false
        ? monthlyStatus!.amountSnapshot
        : snapshot?.dashboard.totalGst ?? 0;
    final iffAmount =
        iffStatus?.completed ?? false ? iffStatus!.amountSnapshot : b2bTax;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 980;
        final cardWidth =
            compact ? constraints.maxWidth : (constraints.maxWidth - 20) / 3;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: cardWidth,
              child: filing.hasMonthlyTaxPayment
                  ? _DueCard(
                      title: 'Monthly Tax Payment',
                      date: filing.monthlyTaxPaymentDueDate,
                      icon: Icons.payments_rounded,
                      note: 'For $monthLabel PMT-06 payment',
                      amountLabel: GstReportFormatters.money(monthlyAmount),
                      completed: monthlyStatus?.completed ?? false,
                      completedAt: monthlyStatus?.completedAt,
                    )
                  : _InfoDueCard(
                      title: 'Monthly Tax Payment',
                      value: 'Not required',
                      icon: Icons.payments_rounded,
                      note:
                          '${filing.quarterLabel} close month settles through quarterly 3B',
                    ),
            ),
            SizedBox(
              width: cardWidth,
              child: filing.iffDueDate == null
                  ? const _InfoDueCard(
                      title: 'IFF B2B Window',
                      value: 'Quarter close month',
                      icon: Icons.receipt_long_rounded,
                      note: 'Use quarterly GSTR-1 final return',
                    )
                  : _DueCard(
                      title: 'IFF B2B Optional',
                      date: filing.iffDueDate!,
                      icon: Icons.receipt_long_rounded,
                      note: 'For $monthLabel B2B invoices',
                      amountLabel:
                          '${b2bInvoices.length} invoices | ${GstReportFormatters.money(iffAmount)}',
                      completed: iffStatus?.completed ?? false,
                      completedAt: iffStatus?.completedAt,
                    ),
            ),
            SizedBox(
              width: cardWidth,
              child: _DueCard(
                title: 'Quarter Final Filing',
                date: gstr3bDue,
                icon: Icons.fact_check_rounded,
                note:
                    'For ${filing.quarterLabel} ${filing.quarterRangeLabel}; GSTR-1 ${GstReportFormatters.date(filing.gstr1QuarterDueDate)}',
                amountLabel: quarterStatus?.completed ?? false
                    ? GstReportFormatters.money(quarterStatus!.amountSnapshot)
                    : 'Available in quarter closing month',
                completed: quarterStatus?.completed ?? false,
                completedAt: quarterStatus?.completedAt,
              ),
            ),
          ],
        );
      },
    );
  }

  double _sum<T>(Iterable<T> rows, double Function(T row) selector) {
    return rows.fold<double>(0, (sum, row) => sum + selector(row));
  }
}

class _DueCard extends StatelessWidget {
  const _DueCard({
    required this.title,
    required this.date,
    required this.icon,
    required this.note,
    this.amountLabel,
    this.completed = false,
    this.completedAt,
  });

  final String title;
  final DateTime date;
  final IconData icon;
  final String note;
  final String? amountLabel;
  final bool completed;
  final DateTime? completedAt;

  @override
  Widget build(BuildContext context) {
    final status = _DueStatus.fromDate(date);
    return _DueCardShell(
      title: title,
      value: GstReportFormatters.date(date),
      badge: completed ? 'DONE' : status.label,
      color: completed ? GstReportColors.success : status.color,
      icon: icon,
      note: completed && completedAt != null
          ? '$note | Completed ${GstReportFormatters.dateTime(completedAt!)}'
          : note,
      amountLabel: amountLabel,
      completed: completed,
    );
  }
}

class _InfoDueCard extends StatelessWidget {
  const _InfoDueCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.note,
  });

  final String title;
  final String value;
  final IconData icon;
  final String note;

  @override
  Widget build(BuildContext context) {
    return _DueCardShell(
      title: title,
      value: value,
      badge: 'INFO',
      color: GstReportColors.information,
      icon: icon,
      note: note,
      completed: false,
    );
  }
}

class _DueCardShell extends StatelessWidget {
  const _DueCardShell({
    required this.title,
    required this.value,
    required this.badge,
    required this.color,
    required this.icon,
    required this.note,
    required this.completed,
    this.amountLabel,
  });

  final String title;
  final String value;
  final String badge;
  final Color color;
  final IconData icon;
  final String note;
  final String? amountLabel;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GstReportStyles.body.copyWith(
                          color: GstReportColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      badge,
                      style: GstReportStyles.body.copyWith(
                        color: color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(fontSize: 11),
                ),
                if (amountLabel != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    amountLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GstReportStyles.body.copyWith(
                      color: GstReportColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DueStatus {
  const _DueStatus({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  factory _DueStatus.fromDate(DateTime dueDate) {
    final today = DateUtils.dateOnly(DateTime.now());
    final due = DateUtils.dateOnly(dueDate);
    final days = due.difference(today).inDays;
    if (days < 0) {
      return const _DueStatus(
        label: 'OVERDUE',
        color: GstReportColors.danger,
      );
    }
    if (days == 0) {
      return const _DueStatus(
        label: 'DUE TODAY',
        color: GstReportColors.warning,
      );
    }
    if (days <= 7) {
      return const _DueStatus(
        label: 'DUE SOON',
        color: GstReportColors.warning,
      );
    }
    return const _DueStatus(
      label: 'UPCOMING',
      color: GstReportColors.success,
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  const _MonthArrowButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(46, 46),
          backgroundColor: GstReportColors.bodySubtle,
          foregroundColor: GstReportColors.textPrimary,
          disabledForegroundColor:
              GstReportColors.textMuted.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: GstReportColors.bodyBorder),
          ),
        ),
        icon: Icon(icon),
      ),
    );
  }
}
