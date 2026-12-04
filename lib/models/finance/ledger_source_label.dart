/// A business-facing source name for cash and bank ledger postings.
abstract final class LedgerSourceLabel {
  static String resolve({
    required String? referenceType,
    required String category,
    required String categoryLabel,
    required bool isCredit,
  }) {
    final source = referenceType?.trim().toUpperCase();
    final postingCategory = category.trim().toUpperCase();

    switch (source) {
      case 'BILL':
      case 'SALE':
        if (postingCategory == 'DUE_COLLECTION') return 'Due Collection';
        if (postingCategory == 'ORDER_DELIVERY') return 'Order Delivery';
        return 'Sales Bill';
      case 'PURCHASE':
        return 'Purchase';
      case 'STOCK_FUNDING':
        return 'Stock Purchase';
      case 'GIRVI':
        if (postingCategory == 'INTEREST_RECEIVED') return 'Girvi Interest';
        if (postingCategory == 'GIRVI_GIVEN') return 'Girvi Advance';
        if (postingCategory == 'GIRVI_RETURN') return 'Girvi Collection';
        return 'Girvi';
      case 'GIRVI_RECOVERY':
        return 'Girvi Recovery';
      case 'ORDER':
      case 'BOOKING_ADVANCE':
        return 'Booking Advance';
      case 'EXPENSE':
        return 'Expense';
      case 'MANUAL_INCOME':
        return categoryLabel.trim().isNotEmpty
            ? categoryLabel.trim()
            : 'Other Income';
      case 'DAY_BOOK_BALANCE':
        return 'Balance Adjustment';
      case 'CUSTOMER_CHANGE':
        return isCredit ? 'Change Received' : 'Change Returned';
      case 'CUSTOMER_REFUND_PAYABLE':
        return 'Customer Refund';
      case 'MANUAL':
        return isCredit ? 'Other Income' : 'Expense';
      default:
        return categoryLabel.trim().isNotEmpty
            ? categoryLabel.trim()
            : isCredit
                ? 'Other Income'
                : 'Other Payment';
    }
  }
}
