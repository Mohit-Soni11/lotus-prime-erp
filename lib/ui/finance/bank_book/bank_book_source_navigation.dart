import 'package:lotus_erp/core/feedback/app_notice.dart';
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

  static String salesInvoiceLocation(String billNo, {DateTime? month}) => Uri(
        path: RoutePaths.salesInvoiceCenter,
        queryParameters: {
          'billNo': billNo,
          if (month != null) 'month': month.toIso8601String(),
        },
      ).toString();

  static void openLocation(BuildContext context, String location) {
    context.push(location);
  }

  static Future<void> open(
    BuildContext context,
    BankTransactionModel transaction, {
    bool profileOnly = false,
  }) =>
      openReference(context,
          referenceType: transaction.referenceType,
          referenceId: transaction.referenceId,
          transactionDate: transaction.txnDate,
          profileOnly: profileOnly);

  static Future<void> openReference(
    BuildContext context, {
    required String? referenceType,
    required String? referenceId,
    DateTime? transactionDate,
    bool profileOnly = false,
  }) async {
    final reference = referenceId?.split('#').first.trim();
    if (reference == null) return;
    final db = AppDatabase();
    String? path;
    try {
      switch (referenceType?.toUpperCase()) {
        case 'BILL':
        case 'SALE':
        case 'CUSTOMER_CHANGE':
        case 'CUSTOMER_REFUND_PAYABLE':
          final bill = await (db.select(db.bills)
                ..where((row) => row.billNo.equals(reference)))
              .getSingleOrNull();
          if (profileOnly) {
            if (bill?.customerId case final customerId?) {
              path = RoutePaths.customerProfileFor(customerId);
            }
          } else {
            path = salesInvoiceLocation(reference, month: bill?.billDate);
          }
        case 'ORDER':
        case 'BOOKING_ADVANCE':
          final order = await (db.select(db.salesOrders)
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
              final loan = await (db.select(db.girviLoans)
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
        case 'GIRVI_RECOVERY':
          final ticket = reference.replaceFirst('GIRVI-RECOVERY-', '');
          final loan = await (db.select(db.girviLoans)
                ..where((row) => row.ticketNo.equals(ticket)))
              .getSingleOrNull();
          if (loan != null) {
            path = profileOnly
                ? RoutePaths.customerProfileFor(loan.customerId)
                : RoutePaths.girviAccountFor(loan.id);
          }
        case 'EXPENSE':
        case 'STOCK_FUNDING':
          if (!profileOnly) {
            path = Uri(
              path: RoutePaths.financeExpense,
              queryParameters: {
                'reference': reference,
                if (transactionDate != null)
                  'date': transactionDate.toIso8601String(),
              },
            ).toString();
          }
        case 'PURCHASE':
          final row = await db.customSelect(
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
        AppNoticeMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Source record could not be opened.')),
        );
      }
      return;
    }
    if (path != null && context.mounted) {
      openLocation(context, path);
    } else if (context.mounted) {
      AppNoticeMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Linked source record is unavailable.'),
      ));
    }
  }

  static bool canOpen(BankTransactionModel transaction,
          {bool profileOnly = false}) =>
      canOpenReference(
        referenceType: transaction.referenceType,
        referenceId: transaction.referenceId,
        profileOnly: profileOnly,
      );

  static bool canOpenReference({
    required String? referenceType,
    required String? referenceId,
    bool profileOnly = false,
  }) {
    if (referenceId?.isNotEmpty != true) return false;
    return profileOnly
        ? const {
            'BILL',
            'SALE',
            'ORDER',
            'BOOKING_ADVANCE',
            'GIRVI',
            'GIRVI_RECOVERY',
            'PURCHASE'
          }.contains(referenceType?.toUpperCase())
        : const {
            'BILL',
            'SALE',
            'ORDER',
            'BOOKING_ADVANCE',
            'EXPENSE',
            'PURCHASE',
            'GIRVI',
            'GIRVI_RECOVERY',
            'STOCK_FUNDING',
            'CUSTOMER_CHANGE',
            'CUSTOMER_REFUND_PAYABLE'
          }.contains(referenceType?.toUpperCase());
  }
}
