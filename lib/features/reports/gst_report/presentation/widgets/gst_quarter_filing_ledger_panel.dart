import 'package:flutter/material.dart';

import '../../domain/gst_filing_period.dart';
import '../../domain/gst_quarter_filing_ledger.dart';
import '../../domain/gst_report_models.dart';
import '../gst_report_formatters.dart';
import '../theme/gst_report_theme.dart';
import 'gst_quarter_final_settlement_card.dart';
import 'gst_report_panel.dart';
part 'gst_quarter_filing_ledger_panel_close_summary.dart';

class GstQuarterFilingLedgerPanel extends StatelessWidget {
  const GstQuarterFilingLedgerPanel({
    super.key,
    required this.ledger,
    required this.stateCode,
  });

  final GstQuarterFilingLedger ledger;
  final String stateCode;

  @override
  Widget build(BuildContext context) {
    final filing = ledger.filing;
    return GstReportPanel(
      title: 'Quarter Payment & Filing Ledger',
      subtitle:
          '${filing.financialYearLabel} | ${filing.quarterLabel} ${filing.quarterRangeLabel}',
      icon: Icons.account_balance_wallet_outlined,
      trailing: _QuarterStatusPill(status: ledger.quarterReturnStatus),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _QuarterSummaryStrip(ledger: ledger, stateCode: stateCode),
          const SizedBox(height: 12),
          GstQuarterFinalSettlementCard(
            ledger: ledger,
            stateCode: stateCode,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 1180
                  ? (constraints.maxWidth - 24) / 3
                  : constraints.maxWidth >= 760
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final month in ledger.months)
                    SizedBox(
                      width: width,
                      child: _MonthLedgerCard(month: month),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _QuarterCloseCard(ledger: ledger, stateCode: stateCode),
        ],
      ),
    );
  }
}

class _QuarterSummaryStrip extends StatelessWidget {
  const _QuarterSummaryStrip({
    required this.ledger,
    required this.stateCode,
  });

  final GstQuarterFilingLedger ledger;
  final String stateCode;

  @override
  Widget build(BuildContext context) {
    final dueDate = ledger.filing.gstr3bDueDateForStateCode(stateCode);
    final balance =
        ledger.balanceTaxLiability < 0 ? 0.0 : ledger.balanceTaxLiability;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 940
            ? (constraints.maxWidth - 30) / 4
            : constraints.maxWidth >= 560
                ? (constraints.maxWidth - 10) / 2
                : constraints.maxWidth;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SummaryChip(
              width: width,
              label: 'Quarter GST Liability',
              value: GstReportFormatters.money(ledger.quarterTaxLiability),
            ),
            _SummaryChip(
              width: width,
              label: 'PMT-06 Paid Snapshot',
              value: GstReportFormatters.money(ledger.paidTaxSnapshot),
              accent: GstReportColors.success,
            ),
            _SummaryChip(
              width: width,
              label: 'Final 3B Balance',
              value: GstReportFormatters.money(balance),
              accent: GstReportColors.warning,
            ),
            _SummaryChip(
              width: width,
              label: 'Quarter Final Due',
              value: GstReportFormatters.date(dueDate),
              accent: GstReportColors.taxGreen,
            ),
          ],
        );
      },
    );
  }
}

class _MonthLedgerCard extends StatelessWidget {
  const _MonthLedgerCard({required this.month});

  final GstQuarterFilingMonthLedger month;

  @override
  Widget build(BuildContext context) {
    final filing = month.filing;
    return Container(
      height: 244,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isSelectedMonth(filing)
            ? GstReportColors.taxGreen.withValues(alpha: 0.065)
            : GstReportColors.bodySubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _isSelectedMonth(filing)
              ? GstReportColors.taxGreen.withValues(alpha: 0.24)
              : GstReportColors.bodyBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: GstReportColors.taxGreen.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${filing.monthPositionInQuarter}',
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.taxGreen,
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
                      GstReportFormatters.monthYear(filing.month),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GstReportStyles.body.copyWith(
                        color: GstReportColors.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _monthSubtitle(month),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GstReportStyles.body.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LedgerLine(
            title: 'PMT-06 Monthly Payment',
            value: month.hasMonthlyPayment
                ? GstReportFormatters.money(_monthlyAmount(month))
                : 'Not required',
            note: month.hasMonthlyPayment
                ? 'Due ${GstReportFormatters.date(filing.monthlyTaxPaymentDueDate)}'
                : 'Settled through final GSTR-3B',
            status: month.hasMonthlyPayment ? month.monthlyPaymentStatus : null,
          ),
          const SizedBox(height: 8),
          _LedgerLine(
            title: filing.iffDueDate == null
                ? 'Quarter Return'
                : 'IFF B2B Optional',
            value: filing.iffDueDate == null
                ? 'Final month'
                : '${month.b2bInvoiceCount} B2B | ${GstReportFormatters.money(month.b2bTaxLiability)}',
            note: filing.iffDueDate == null
                ? 'GSTR-1 filed after quarter close'
                : 'Due ${GstReportFormatters.date(filing.iffDueDate!)}',
            status: filing.iffDueDate == null ? null : month.b2bIffStatus,
          ),
          const Spacer(),
          _SegmentStatusStrip(month: month),
        ],
      ),
    );
  }

  String _monthSubtitle(GstQuarterFilingMonthLedger month) {
    final base =
        '${month.invoiceCount} invoices | ${GstReportFormatters.money(month.taxLiability)} GST';
    if (!month.filing.isQuarterClosingMonth) return base;
    return '$base | closing month';
  }

  double _monthlyAmount(GstQuarterFilingMonthLedger month) {
    return month.monthlyPaymentStatus.completed
        ? month.monthlyPaymentStatus.amountSnapshot
        : month.taxLiability;
  }

  bool _isSelectedMonth(GstFilingPeriod filing) {
    final now = DateTime.now();
    return filing.month.year == now.year && filing.month.month == now.month;
  }
}
