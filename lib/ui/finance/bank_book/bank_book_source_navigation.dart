import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Variable;

import '../../../constants/app_routes.dart';
import '../../../database/db/app_database.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';

class BankBookSourceNavigation {
  BankBookSourceNavigation._();

  static String? documentNumber(BankTransactionModel transaction) {
    final reference = transaction.referenceId?.split('#').first.trim();
    return reference == null || reference.isEmpty ? null : reference;
  }

  static Future<void> open(
    BuildContext context,
    BankTransactionModel transaction, {
    bool profileOnly = false,
  }) async {
    final reference = documentNumber(transaction);
    if (reference == null) return;
    final database = AppDatabase();
    String? path;
    try {
      switch (transaction.referenceType?.toUpperCase()) {
        case 'BILL':
        case 'SALE':
        case 'CUSTOMER_CHANGE':
        case 'CUSTOMER_REFUND_PAYABLE':
          final bill = await (database.select(database.bills)
                ..where((row) => row.billNo.equals(reference)))
              .getSingleOrNull();
          if (profileOnly) {
            if (bill?.customerId case final customerId?) {
              path = RoutePaths.customerProfileFor(customerId);
            }
          } else {
            path = Uri(
              path: RoutePaths.salesInvoiceCenter,
              queryParameters: {
                'billNo': reference,
                if (bill != null) 'month': bill.billDate.toIso8601String(),
              },
            ).toString();
          }
        case 'ORDER':
        case 'BOOKING_ADVANCE':
          final order = await (database.select(database.salesOrders)
                ..where((row) => row.orderNo.equals(reference)))
              .getSingleOrNull();
          if (order != null) {
            path = Uri(
              path: RoutePaths.customerProfileFor(order.customerId),
              queryParameters:
                  profileOnly ? null : {'advanceId': '${order.id}'},
            ).toString();
          }
        case 'GIRVI':
          final match = RegExp(r'^GIRVI-(\d+)').firstMatch(reference);
          final loanId = int.tryParse(match?.group(1) ?? '');
          if (loanId != null) {
            if (profileOnly) {
              final loan = await (database.select(database.girviLoans)
                    ..where((row) => row.id.equals(loanId)))
                  .getSingleOrNull();
              if (loan != null) {
                path = Uri(
                  path: RoutePaths.customerProfileFor(loan.customerId),
                  queryParameters: {'girviId': '$loanId'},
                ).toString();
              }
            } else {
              path = RoutePaths.girviAccountFor(loanId);
            }
          }
        case 'EXPENSE':
          if (!profileOnly) {
            path = Uri(
              path: RoutePaths.financeExpense,
              queryParameters: {'reference': reference},
            ).toString();
          }
        case 'PURCHASE':
          final row = await database.customSelect(
            'SELECT id, source_type, supplier_id, customer_id FROM purchase_vouchers WHERE voucher_no = ? LIMIT 1',
            variables: [Variable.withString(reference)],
          ).getSingleOrNull();
          if (row != null) {
            final voucherId = row.read<int>('id');
            final supplierId = row.readNullable<int>('supplier_id');
            final customerId = row.readNullable<int>('customer_id');
            if (row.read<String>('source_type') == 'CUSTOMER') {
              if (customerId != null && profileOnly) {
                path = RoutePaths.customerProfileFor(customerId);
              } else if (!profileOnly) {
                path = RoutePaths.customerMetalPurchaseVoucherFor(voucherId);
              }
            } else if (supplierId != null) {
              path = Uri(
                path: RoutePaths.supplierProfileFor(supplierId),
                queryParameters:
                    profileOnly ? null : {'voucherId': '$voucherId'},
              ).toString();
            }
          }
          if (path == null && !profileOnly) {
            path = RoutePaths.reportPurchase;
          }
        default:
          break;
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Source record could not be opened.')),
        );
      }
      return;
    }
    if (path != null && context.mounted) {
      context.go(path);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Linked source record is unavailable.'),
      ));
    }
  }

  static bool canOpen(BankTransactionModel transaction,
      {bool profileOnly = false}) {
    if (transaction.referenceId?.isNotEmpty != true) return false;
    return profileOnly
        ? const {
            'BILL',
            'SALE',
            'ORDER',
            'BOOKING_ADVANCE',
            'GIRVI',
            'PURCHASE'
          }.contains(transaction.referenceType?.toUpperCase())
        : const {
            'BILL',
            'SALE',
            'ORDER',
            'BOOKING_ADVANCE',
            'EXPENSE',
            'PURCHASE',
            'GIRVI',
            'CUSTOMER_CHANGE',
            'CUSTOMER_REFUND_PAYABLE'
          }.contains(transaction.referenceType?.toUpperCase());
  }
}
