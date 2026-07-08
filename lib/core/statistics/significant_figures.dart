import 'dart:math';

/// Significant figures operations: rounding, formatting, and counting.
class SignificantFigures {
  static final double _ln10 = log(10);

  SignificantFigures._();

  /// Rounds [value] to [sigfigs] significant figures and returns the result
  /// as a double.
  ///
  /// Throws [ArgumentError] if [sigfigs] is less than 1. Returns [value]
  /// unchanged when it is NaN or infinite (callers should guard these cases
  /// before display).
  static double truncate(double value, int sigfigs) {
    if (sigfigs < 1) {
      throw ArgumentError('sigfigs must be >= 1');
    }
    if (value.isNaN || value.isInfinite) return value;
    if (value == 0) return 0.0;

    final absValue = value.abs();
    final magnitude = _magnitude(absValue);
    final decimals = sigfigs - 1 - magnitude;
    final factor = pow(10, decimals).toDouble();
    final rounded = (absValue * factor).round() / factor;
    return value < 0 ? -rounded : rounded;
  }

  /// Formats [value] to [sigfigs] significant figures as a string.
  ///
  /// Throws [ArgumentError] if [sigfigs] is less than 1. Returns `"NaN"`,
  /// `"∞"` or `"-∞"` for non-finite inputs so callers can display a stable
  /// representation instead of leaking the raw `double.toString()` output.
  static String format(double value, int sigfigs) {
    if (sigfigs < 1) {
      throw ArgumentError('sigfigs must be >= 1');
    }
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return value > 0 ? '∞' : '-∞';
    if (value == 0) return '0';

    final absValue = value.abs();
    final magnitude = _magnitude(absValue);
    final decimals = sigfigs - 1 - magnitude;
    final factor = pow(10, decimals).toDouble();
    final rounded = (absValue * factor).round() / factor;
    final sign = value < 0 ? '-' : '';

    // Convert to string and strip trailing zeros from the decimal portion.
    // Dart's double.toString() produces the shortest representation, so
    // 5.0 → "5.0", 120.0 → "120.0", 6.28319 → "6.28319".
    var str = rounded.toString();
    if (str.contains('.')) {
      // Remove trailing zeros after decimal point.
      str = str.replaceAll(RegExp(r'0+$'), '');
      // Remove trailing decimal point (e.g., "5." → "5").
      str = str.replaceAll(RegExp(r'\.$'), '');
    }
    return '$sign$str';
  }

  /// Counts the number of significant figures in [value] based on its
  /// shortest string representation.
  ///
  /// Returns 1 for zero, 0 for NaN/Infinity.
  static int count(double value) {
    if (value == 0) return 1;
    if (value.isNaN || value.isInfinite) return 0;

    var str = value.abs().toString();

    // Handle scientific notation (e.g., 1.23e-4).
    if (str.contains('e') || str.contains('E')) {
      str = str.split(RegExp(r'[eE]'))[0];
    }

    // Remove trailing ".0" that Dart appends for whole-number doubles.
    if (str.endsWith('.0')) {
      str = str.substring(0, str.length - 2);
    }

    // Remove decimal point.
    str = str.replaceAll('.', '');

    // Remove leading zeros.
    str = str.replaceFirst(RegExp(r'^0+'), '');

    return str.isEmpty ? 1 : str.length;
  }

  /// Returns floor(log10(absValue)), the order of magnitude.
  static int _magnitude(double absValue) {
    return (log(absValue) / _ln10 + 1e-10).floor();
  }
}
