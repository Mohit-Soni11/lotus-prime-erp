import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../features/business_day/domain/business_day_closing_period.dart';
import '../../../theme/reports/day_book/day_book_theme.dart';
import 'day_book_eod_sections.dart';

class DayBookEodPeriodSummary extends StatelessWidget {
  const DayBookEodPeriodSummary({super.key, required this.period});

  final BusinessDayClosingPeriod period;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy');
    final money = NumberFormat.currency(locale: 'en_IN', symbol: '₹ ');
    return EodPanel(
      title: 'Activity since last closing',
      icon: Icons.date_range_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${date.format(period.start)} – ${date.format(period.end)} · '
            '${period.calendarDays} ${period.calendarDays == 1 ? 'day' : 'days'}',
            style: DayBookStyles.labelStrong,
          ),
          const SizedBox(height: 5),
          Text(
            'This is one closing for the full period. Count today’s physical cash and bank balances below.',
            style: DayBookStyles.labelStrong.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 11),
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth < 480 ? 2 : 4;
            const gap = 8.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              _PeriodValue('Opening Total',
                  money.format(period.money.openingTotal), width),
              _PeriodValue(
                  'Money In', money.format(period.money.moneyIn), width),
              _PeriodValue(
                  'Money Out', money.format(period.money.moneyOut), width),
              _PeriodValue('Recorded Closing',
                  money.format(period.money.closingTotal), width),
            ]);
          }),
          const SizedBox(height: 9),
          Text(
            '${period.documentCount} documents  ·  '
            '${period.girviTicketCount} girvi tickets  ·  '
            '${period.expenseCount} other expenses  ·  '
            '${period.stockMovementCount} stock movements',
            style: DayBookStyles.labelStrong.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _PeriodValue extends StatelessWidget {
  const _PeriodValue(this.label, this.value, this.width);

  final String label;
  final String value;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: DayBookColors.bodySubtle,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: DayBookColors.bodyBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: DayBookStyles.labelStrong.copyWith(fontSize: 12)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: DayBookStyles.value.copyWith(fontSize: 14)),
            ),
          ],
        ),
      );
}
