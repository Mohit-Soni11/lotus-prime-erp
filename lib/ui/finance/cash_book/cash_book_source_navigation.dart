import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_routes.dart';
import '../../../models/finance/cash_book/cash_transaction_model.dart';
import '../bank_book/bank_book_source_navigation.dart';

abstract final class CashBookSourceNavigation {
  static String documentLabel(CashTransactionModel transaction) {
    final reference = transaction.referenceId?.split('#').first.trim();
    return reference?.isNotEmpty == true
        ? reference!
        : canOpen(transaction)
            ? 'View'
            : '—';
  }

  static bool canOpen(CashTransactionModel transaction,
      {bool profileOnly = false}) {
    if (BankBookSourceNavigation.canOpenReference(
      referenceType: transaction.referenceType,
      referenceId: transaction.referenceId,
      profileOnly: profileOnly,
    )) {
      return true;
    }
    if (profileOnly) return false;
    return const {
      'MANUAL',
      'MANUAL_INCOME',
      'DAY_BOOK_BALANCE',
      'STOCK_FUNDING',
    }.contains(transaction.referenceType?.toUpperCase());
  }

  static Future<void> open(
      BuildContext context, CashTransactionModel transaction,
      {bool profileOnly = false}) async {
    final type = transaction.referenceType?.toUpperCase();
    if (!profileOnly &&
        const {
          'MANUAL',
          'MANUAL_INCOME',
          'DAY_BOOK_BALANCE',
          'STOCK_FUNDING',
          'EXPENSE'
        }.contains(type)) {
      final date = transaction.txnDate.toIso8601String();
      final expense = type == 'STOCK_FUNDING' ||
          type == 'EXPENSE' ||
          (type == 'MANUAL' && transaction.isExpense);
      if (context.mounted) {
        context.push(Uri(
            path:
                expense ? RoutePaths.financeExpense : RoutePaths.reportDayBook,
            queryParameters: {
              'date': date,
              if (expense) 'reference': transaction.txnId,
            }).toString());
      }
      return;
    }
    await BankBookSourceNavigation.openReference(context,
        referenceType: transaction.referenceType,
        referenceId: transaction.referenceId,
        transactionDate: transaction.txnDate,
        profileOnly: profileOnly);
  }
}
