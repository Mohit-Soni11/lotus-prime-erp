import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'day_book_balance_verification.dart';
import 'day_book_money_flow.dart';

/// Rebuilds the closing from the saved opening count and posted day activity.
/// Opening adjustments are excluded from activity because the verified count
/// already contains their effect.
class DayBookVerifiedClosing {
  const DayBookVerifiedClosing({
    required this.opening,
    required this.money,
  });

  final DayBookBalanceVerification opening;
  final DayBookMoneyFlow money;

  double get cashActivity => _activity(isCash: true);
  double get bankActivity => _activity(isCash: false);
  double get closingCash => opening.actualCash + cashActivity;
  double get closingBank => opening.actualBank + bankActivity;
  double get closingTotal => closingCash + closingBank;

  bool get matchesLedger =>
      RupeePrecision.sameAmount(opening.expectedCash, money.openingCash) &&
      RupeePrecision.sameAmount(opening.expectedBank, money.openingBank) &&
      RupeePrecision.sameAmount(closingCash, money.closingCash) &&
      RupeePrecision.sameAmount(closingBank, money.closingBank);

  double _activity({required bool isCash}) => money.entries
      .where((entry) =>
          entry.isCash == isCash &&
          entry.referenceType?.toUpperCase() != 'DAY_BOOK_BALANCE')
      .fold<double>(
          0,
          (total, entry) =>
              total + (entry.incoming ? entry.amount : -entry.amount));
}
