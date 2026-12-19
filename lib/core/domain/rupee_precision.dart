/// Monetary comparisons use half a paisa as the noise threshold.
abstract final class RupeePrecision {
  static const double tolerance = 0.005;

  // Keep paise within the range where a double represents consecutive integers.
  static bool canRepresent(double value) =>
      value.isFinite && (value * 100).abs() < 9007199254740992;

  static int paise(double value) {
    if (!canRepresent(value)) {
      throw ArgumentError.value(value, 'value');
    }
    final scaled = value * 100;
    return (scaled + (scaled < 0 ? -1e-7 : 1e-7)).round();
  }

  static double round(double value) => paise(value) / 100;
}
