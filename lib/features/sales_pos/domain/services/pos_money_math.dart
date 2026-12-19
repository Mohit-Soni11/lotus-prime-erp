import 'package:lotus_erp/core/domain/rupee_precision.dart';

class PosMoneyMath {
  const PosMoneyMath._();

  static const double paisaTolerance = RupeePrecision.tolerance;

  static double roundToPaisa(double value) => RupeePrecision.round(value);

  static double settlePaisa(
    double value, {
    double tolerance = paisaTolerance,
  }) {
    final rounded = roundToPaisa(value);
    return rounded.abs() <= tolerance ? 0 : rounded;
  }
}
