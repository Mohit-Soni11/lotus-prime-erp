import 'package:lotus_erp/models/reports/day_book/day_book_money_flow.dart';

class BusinessDayClosingPeriod {
  const BusinessDayClosingPeriod({
    required this.start,
    required this.end,
    required this.money,
    required this.documentCount,
    required this.girviTicketCount,
    required this.expenseCount,
    required this.stockMovementCount,
  });

  final DateTime start;
  final DateTime end;
  final DayBookMoneyFlow money;
  final int documentCount;
  final int girviTicketCount;
  final int expenseCount;
  final int stockMovementCount;

  int get calendarDays => end.difference(start).inDays + 1;
}
