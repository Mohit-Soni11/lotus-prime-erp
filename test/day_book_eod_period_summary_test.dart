import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/business_day/domain/business_day_closing_period.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_money_flow.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_eod_period_summary.dart';

void main() {
  testWidgets('multi-day closing summary remains readable at compact width',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DayBookEodPeriodSummary(
            period: BusinessDayClosingPeriod(
              start: DateTime(2026, 11, 20),
              end: DateTime(2026, 11, 24),
              money: DayBookMoneyFlow(
                openingCash: 1000,
                openingBank: 500,
                entries: [
                  DayBookMoneyEntry(
                    date: DateTime(2026, 11, 22),
                    amount: 150,
                    incoming: true,
                    isCash: true,
                    category: 'GOLD_REPAIR_INCOME',
                    paymentMode: 'CASH',
                    transactionId: 'test-1',
                  ),
                ],
              ),
              documentCount: 3,
              girviTicketCount: 1,
              expenseCount: 2,
              stockMovementCount: 4,
            ),
          ),
        ),
      ),
    ));

    expect(find.textContaining('5 days'), findsOneWidget);
    expect(find.text('Money In'), findsOneWidget);
    expect(find.textContaining('3 documents'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
