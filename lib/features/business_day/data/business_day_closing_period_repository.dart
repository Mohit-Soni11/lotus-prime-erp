import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/business_day/domain/business_day_closing_period.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_document.dart';
import 'package:lotus_erp/repositories/reports/day_book_document_repository.dart';
import 'package:lotus_erp/repositories/reports/day_book_expense_repository.dart';
import 'package:lotus_erp/repositories/reports/day_book_money_repository.dart';
import 'package:lotus_erp/repositories/reports/day_book_stock_movement_repository.dart';

import 'business_day_repository.dart';

class BusinessDayClosingPeriodRepository {
  factory BusinessDayClosingPeriodRepository.standard() =>
      BusinessDayClosingPeriodRepository(AppDatabase());

  const BusinessDayClosingPeriodRepository(this.db);

  final AppDatabase db;

  Future<BusinessDayClosingPeriod> load(DateTime day) async {
    final start = await BusinessDayRepository(db).closingPeriodStart(day);
    final end = DateTime(day.year, day.month, day.day);
    final exclusiveEnd = DateTime(end.year, end.month, end.day + 1);
    return db.transaction(() async {
      final moneyRepository = DayBookMoneyRepository(db);
      final openingCash = await moneyRepository.fetchOpeningCash(start);
      final (money, documents, expenses, movements) = await (
        moneyRepository.fetchRange(start, exclusiveEnd, openingCash),
        DayBookDocumentRepository(db).fetchRange(start, exclusiveEnd),
        DayBookExpenseRepository(db).fetchRange(start, exclusiveEnd),
        DayBookStockMovementRepository(db).fetchRange(start, exclusiveEnd),
      ).wait;
      return BusinessDayClosingPeriod(
        start: start,
        end: end,
        money: money,
        documentCount: documents.length,
        girviTicketCount: documents
            .where(
                (document) => document.kind == DayBookDocumentKind.girviTicket)
            .length,
        expenseCount: expenses.length,
        stockMovementCount: movements.length,
      );
    });
  }
}
