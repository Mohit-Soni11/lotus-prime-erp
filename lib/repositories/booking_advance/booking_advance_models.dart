part of 'booking_advance_repository.dart';

class EditableBookingAdvance {
  const EditableBookingAdvance({
    required this.order,
    required this.customer,
    required this.advances,
    this.paymentAmounts = const {},
  });

  final SalesOrder order;
  final Customer? customer;
  final List<OrderAdvance> advances;
  final Map<String, double> paymentAmounts;
}

class BookingAdvanceLineDraft {
  const BookingAdvanceLineDraft({
    required this.itemName,
    required this.metalType,
    required this.purity,
    required this.approxWeight,
    required this.bookingType,
    required this.lockedRate,
    required this.deliveryDate,
    required this.notes,
    required this.advanceAmount,
    required this.rateOnDate,
  });

  final String itemName;
  final String metalType;
  final String purity;
  final double approxWeight;
  final String bookingType;
  final double lockedRate;
  final DateTime? deliveryDate;
  final String? notes;
  final double advanceAmount;
  final double rateOnDate;
}

class BookingAdvanceScrapMetalDraft {
  const BookingAdvanceScrapMetalDraft({
    required this.itemName,
    required this.metalType,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purity,
    required this.fineWeight,
    required this.rate,
    required this.amount,
  });

  final String itemName;
  final String metalType;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purity;
  final double fineWeight;
  final double rate;
  final double amount;
}

class SavedBookingAdvanceDocument {
  const SavedBookingAdvanceDocument({
    required this.bookingNo,
    required this.orderIds,
  });

  final String bookingNo;
  final List<int> orderIds;
}

typedef BookingAdvancePostedMoney = ({double cash, double upi, double card});
