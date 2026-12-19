import 'rupee_precision.dart';

/// Post settled amounts once, in paise. Rates and weights stay unrounded
/// until the line value is calculated.
final class Money {
  const Money._(this.paise);
  final int paise;
  static const zero = Money._(0);
  factory Money.rupees(double value) => Money._(RupeePrecision.paise(value));
  double get rupees => paise / 100;

  Money operator +(Money other) {
    final result = paise + other.paise;
    if (result.abs() >= 9007199254740992) {
      throw RangeError('Ledger total exceeds supported precision.');
    }
    return Money._(result);
  }

  static double sum(Iterable<double> values) => values
      .fold<Money>(zero, (amount, value) => amount + Money.rupees(value))
      .rupees;
}
