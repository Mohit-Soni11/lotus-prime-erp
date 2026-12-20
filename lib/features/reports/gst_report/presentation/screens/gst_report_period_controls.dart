part of 'gst_report_screen.dart';

class _SegmentFilingControlBar extends StatelessWidget {
  const _SegmentFilingControlBar({
    required this.segment,
    required this.snapshot,
    required this.controller,
    required this.onComplete,
  });

  final GstFilingSegment segment;
  final GstReportSnapshot snapshot;
  final GstReportController controller;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final completed = controller.isSegmentFilingComplete(segment);
    final hasActivity = _hasActivity(segment, snapshot);
    final noSales = !hasActivity && !completed;
    final enabled =
        hasActivity && controller.canCompleteSelectedPeriod && !completed;
    final statusColor = completed
        ? GstReportColors.success
        : noSales
            ? GstReportColors.textMuted
            : enabled
                ? GstReportColors.taxGreen
                : GstReportColors.warning;
    final amount = _segmentTaxPayable(segment, snapshot);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              completed
                  ? Icons.check_circle_rounded
                  : noSales
                      ? Icons.block_rounded
                      : Icons.pending_actions_rounded,
              color: statusColor,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  completed
                      ? '${segment.code} filing completed'
                      : noSales
                          ? '${segment.code} no sales'
                          : '${segment.code} filing completion',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _statusText(completed, enabled),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _MiniAmountPill(
            label: '${segment.code} GST',
            value: GstReportFormatters.money(amount),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: enabled ? onComplete : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(190, 42),
              backgroundColor: GstReportColors.taxGreen,
              disabledBackgroundColor: completed
                  ? GstReportColors.success.withValues(alpha: 0.12)
                  : GstReportColors.bodySubtle,
              disabledForegroundColor: completed
                  ? GstReportColors.success
                  : GstReportColors.textMuted.withValues(alpha: 0.72),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: Icon(
              completed
                  ? Icons.check_circle_rounded
                  : noSales
                      ? Icons.block_rounded
                      : Icons.verified_rounded,
              size: 18,
            ),
            label: Text(
              completed
                  ? 'Filing Completed'
                  : noSales
                      ? 'No Filing Required'
                      : 'Complete ${segment.code} Filing',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _statusText(bool completed, bool enabled) {
    if (completed) {
      return 'This month is marked complete and saved in GST filing records.';
    }
    if (!_hasActivity(segment, snapshot)) {
      return 'No GST sales found for this workspace in this period.';
    }
    if (enabled) {
      return 'Review the return checklist before marking this month complete.';
    }
    if (controller.isSelectedMonthInFuture) {
      return 'Future GST periods are locked.';
    }
    return 'Button opens on ${GstReportFormatters.date(controller.filingCompletionOpensAt)} after this GST month closes.';
  }

  double _segmentTaxPayable(
    GstFilingSegment segment,
    GstReportSnapshot snapshot,
  ) {
    final invoices = switch (segment) {
      GstFilingSegment.b2b => snapshot.gstr1B2bInvoices,
      GstFilingSegment.b2c => snapshot.gstr1B2cInvoices,
    };
    return invoices.fold<double>(0, (sum, row) => sum + row.gstAmount);
  }

  bool _hasActivity(GstFilingSegment segment, GstReportSnapshot snapshot) {
    final invoices = switch (segment) {
      GstFilingSegment.b2b => snapshot.gstr1B2bInvoices,
      GstFilingSegment.b2c => snapshot.gstr1B2cInvoices,
    };
    if (invoices.isNotEmpty) return true;
    if (snapshot.dashboard.taxableSales.abs() > 0.005) return true;
    if (snapshot.dashboard.totalGst.abs() > 0.005) return true;
    if (segment == GstFilingSegment.b2c) {
      return snapshot.dashboard.nonGstInvoiceCount > 0 ||
          snapshot.dashboard.taxReviewSales.abs() > 0.005;
    }
    return false;
  }
}

class _MiniAmountPill extends StatelessWidget {
  const _MiniAmountPill({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: GstReportColors.bodyPanel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GstReportColors.bodyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GstReportStyles.body.copyWith(
              color: GstReportColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GstReportStyles.body.copyWith(
              color: GstReportColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _GstReportPageHeader extends StatelessWidget {
  const _GstReportPageHeader({this.segment});

  final GstFilingSegment? segment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          segment?.title ?? GstReportStrings.moduleTitle,
          style: GstReportStyles.pageTitle,
        ),
        const SizedBox(height: 4),
        Text(
          segment?.subtitle ??
              'Dashboard, GSTR-1, GSTR-3B, HSN register and filing audit workspace',
          style: GstReportStyles.body,
        ),
      ],
    );
  }
}

class _InlineWarning extends StatelessWidget {
  const _InlineWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GstReportColors.warning.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: GstReportColors.warning.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: GstReportColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: GstReportStyles.body)),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: GstReportColors.brandGold),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: GstReportStyles.panel(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: GstReportColors.danger,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(message, style: GstReportStyles.body),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(GstReportIcons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('No GST report data available.', style: GstReportStyles.body),
    );
  }
}
