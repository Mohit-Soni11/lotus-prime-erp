import 'package:flutter/material.dart';

import '../../application/gst_report_controller.dart';
import '../../domain/gst_filing_period.dart';
import '../../domain/gst_report_models.dart';
import '../gst_report_formatters.dart';
import '../theme/gst_report_theme.dart';
part 'gst_report_period_selector_quarter_timeline.dart';
part 'gst_report_period_selector_due_dates.dart';

class GstReportPeriodSelector extends StatelessWidget {
  const GstReportPeriodSelector({
    super.key,
    required this.controller,
  });

  final GstReportController controller;

  @override
  Widget build(BuildContext context) {
    final filing = GstFilingPeriod.fromMonth(controller.period.month);
    final stateCode = controller.snapshot?.identity.stateCode ?? '';
    final snapshot = controller.snapshot;
    final workflow = controller.workflowSnapshot;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GstReportColors.bodyPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GstReportColors.bodyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PeriodHeader(
            filing: filing,
            disabled: controller.isLoading,
            onPreviousMonth: () => controller.shiftReportMonth(-1),
            onNextMonth: controller.canShiftReportMonth(1)
                ? () => controller.shiftReportMonth(1)
                : null,
            onOpenPicker: () => _openPeriodPicker(context, filing),
          ),
          const SizedBox(height: 14),
          _QuarterTimeline(
            filing: filing,
            workflow: workflow,
            disabled: controller.isLoading,
            canSelectMonth: controller.canSelectMonth,
            onMonthSelected: controller.setReportMonth,
          ),
          const SizedBox(height: 14),
          _DueDateStrip(
            filing: filing,
            stateCode: stateCode,
            snapshot: snapshot,
            workflow: workflow,
          ),
        ],
      ),
    );
  }

  Future<void> _openPeriodPicker(
    BuildContext context,
    GstFilingPeriod filing,
  ) async {
    if (controller.isLoading) return;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _GstPeriodPickerDialog(
        initialMonth: filing.month,
        canSelectMonth: controller.canSelectMonth,
      ),
    );
    if (picked != null) {
      controller.setReportMonth(picked);
    }
  }
}

class _PeriodHeader extends StatelessWidget {
  const _PeriodHeader({
    required this.filing,
    required this.disabled,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onOpenPicker,
  });

  final GstFilingPeriod filing;
  final bool disabled;
  final VoidCallback onPreviousMonth;
  final VoidCallback? onNextMonth;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MonthArrowButton(
          tooltip: 'Previous GST month',
          icon: Icons.chevron_left_rounded,
          onPressed: disabled ? null : onPreviousMonth,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: disabled ? null : onOpenPicker,
            child: Container(
              constraints: const BoxConstraints(minHeight: 62),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: GstReportColors.bodySubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GstReportColors.bodyBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GstReportColors.taxGreen.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_tree_rounded,
                      color: GstReportColors.taxGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${filing.financialYearLabel}  |  ${filing.quarterLabel} ${filing.quarterRangeLabel}  |  ${GstReportFormatters.monthYear(filing.month)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GstReportStyles.body.copyWith(
                            color: GstReportColors.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Month ${filing.monthPositionInQuarter} of 3 in ${filing.quarterLabel}; cycle resets every financial year.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GstReportStyles.body.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.expand_more_rounded,
                    color: GstReportColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _MonthArrowButton(
          tooltip: 'Next GST month',
          icon: Icons.chevron_right_rounded,
          onPressed: disabled ? null : onNextMonth,
        ),
      ],
    );
  }
}

class _GstPeriodPickerDialog extends StatefulWidget {
  const _GstPeriodPickerDialog({
    required this.initialMonth,
    required this.canSelectMonth,
  });

  final DateTime initialMonth;
  final bool Function(DateTime month) canSelectMonth;

  @override
  State<_GstPeriodPickerDialog> createState() => _GstPeriodPickerDialogState();
}

class _GstPeriodPickerDialogState extends State<_GstPeriodPickerDialog> {
  late int _financialYearStart;

  @override
  void initState() {
    super.initState();
    _financialYearStart =
        GstFilingPeriod.fromMonth(widget.initialMonth).financialYearStart;
  }

  @override
  Widget build(BuildContext context) {
    final filing = GstFilingPeriod.fromMonth(DateTime(_financialYearStart, 4));
    final currentFy =
        GstFilingPeriod.fromMonth(DateTime.now()).financialYearStart;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GstReportColors.taxGreen.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.event_note_rounded,
                      color: GstReportColors.taxGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select GST Filing Period',
                          style: GstReportStyles.sectionTitle,
                        ),
                        Text(
                          'Choose financial year, quarter and month.',
                          style: GstReportStyles.body.copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _MonthArrowButton(
                    tooltip: 'Previous financial year',
                    icon: Icons.chevron_left_rounded,
                    onPressed: () => setState(() => _financialYearStart--),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: GstReportColors.bodySubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: GstReportColors.bodyBorder),
                      ),
                      child: Text(
                        filing.financialYearLabel,
                        style: GstReportStyles.body.copyWith(
                          color: GstReportColors.textPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _MonthArrowButton(
                    tooltip: 'Next financial year',
                    icon: Icons.chevron_right_rounded,
                    onPressed: _financialYearStart >= currentFy
                        ? null
                        : () => setState(() => _financialYearStart++),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _DialogQuarterGrid(
                filing: filing,
                initialMonth: widget.initialMonth,
                canSelectMonth: widget.canSelectMonth,
                onSelected: (month) => Navigator.of(context).pop(month),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogQuarterGrid extends StatelessWidget {
  const _DialogQuarterGrid({
    required this.filing,
    required this.initialMonth,
    required this.canSelectMonth,
    required this.onSelected,
  });

  final GstFilingPeriod filing;
  final DateTime initialMonth;
  final bool Function(DateTime month) canSelectMonth;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final quarter in filing.financialYearQuarters)
          SizedBox(
            width: 390,
            child: _QuarterBlock(
              quarter: quarter,
              selectedMonth: DateTime(initialMonth.year, initialMonth.month),
              currentMonth: DateTime(DateTime.now().year, DateTime.now().month),
              completed: false,
              disabled: false,
              canSelectMonth: canSelectMonth,
              onMonthSelected: onSelected,
            ),
          ),
      ],
    );
  }
}

bool _sameMonth(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month;
}
