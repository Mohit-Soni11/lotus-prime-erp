import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/models/finance/ledger_source_label.dart';
import 'package:lotus_erp/ui/finance/bank_book/bank_book_source_navigation.dart';

void main() {
  test('cash and bank posting sources use the business event', () {
    const cases = [
      ('BILL', 'SALE', true, 'Sales Bill'),
      ('BILL', 'SALE_PAYMENT', true, 'Sales Bill'),
      ('BILL', 'DUE_COLLECTION', true, 'Due Collection'),
      ('PURCHASE', 'PURCHASE_PAYMENT', false, 'Purchase'),
      ('STOCK_FUNDING', 'PURCHASE_PAYMENT', false, 'Stock Purchase'),
      ('GIRVI', 'GIRVI_GIVEN', false, 'Girvi Advance'),
      ('GIRVI', 'GIRVI_RETURN', true, 'Girvi Collection'),
      ('GIRVI', 'INTEREST_RECEIVED', true, 'Girvi Interest'),
      ('GIRVI_RECOVERY', 'DUE_COLLECTION', true, 'Girvi Recovery'),
      ('ORDER', 'ADVANCE_RECEIVED', true, 'Booking Advance'),
      ('EXPENSE', 'SHOP_RENT', false, 'Expense'),
      ('CUSTOMER_CHANGE', 'MISC_CREDIT', true, 'Change Received'),
      ('CUSTOMER_CHANGE', 'MISC_DEBIT', false, 'Change Returned'),
    ];

    for (final (source, category, credit, expected) in cases) {
      expect(
        LedgerSourceLabel.resolve(
          referenceType: source,
          category: category,
          categoryLabel: 'Category fallback',
          isCredit: credit,
        ),
        expected,
        reason: '$source/$category',
      );
    }
  });

  test('legacy postings retain a readable category and new links are enabled',
      () {
    expect(
      LedgerSourceLabel.resolve(
        referenceType: null,
        category: 'GOLD_REPAIR_INCOME',
        categoryLabel: 'Gold repair',
        isCredit: true,
      ),
      'Gold repair',
    );
    expect(
      BankBookSourceNavigation.canOpenReference(
        referenceType: 'GIRVI_RECOVERY',
        referenceId: 'GIRVI-RECOVERY-TICKET-1',
        profileOnly: true,
      ),
      isTrue,
    );
    expect(
      BankBookSourceNavigation.canOpenReference(
        referenceType: 'STOCK_FUNDING',
        referenceId: 'EXP-1',
      ),
      isTrue,
    );
  });
}
