import 'dart:math';

/// A measured value with its associated uncertainty.
class Uncertainty {
  /// Measured value.
  final double value;

  /// Absolute uncertainty associated with [value].
  final double uncertainty;

  Uncertainty(this.value, this.uncertainty);

  @override
  String toString() => '$value ± $uncertainty';
}

/// Probability distribution type for Type B uncertainty evaluation.
enum Distribution { uniform, triangular }

/// Uncertainty propagation calculations following the GUM (Guide to the
/// Expression of Uncertainty in Measurement) framework.
class UncertaintyPropagation {
  /// Addition/subtraction: z = x1 ± x2 ± ... → u(z) = sqrt(Σ u(xi)²).
  ///
  /// The resulting [Uncertainty.value] is the algebraic sum of all term values,
  /// and the uncertainty is the root-sum-square of individual uncertainties.
  static Uncertainty add(List<Uncertainty> terms) {
    if (terms.isEmpty) {
      throw ArgumentError('terms must not be empty');
    }
    var value = 0.0;
    var varSum = 0.0;
    for (final t in terms) {
      value += t.value;
      varSum += t.uncertainty * t.uncertainty;
    }
    return Uncertainty(value, sqrt(varSum));
  }

  /// Multiplication/division: z = x1 * x2 / x3 → u(z)/z = sqrt(Σ (u(xi)/xi)²).
  ///
  /// The resulting [Uncertainty.value] is the product of all factor values.
  /// For division, use [power] with exponent -1 on the divisor and pass the
  /// result as a factor here.
  ///
  /// Factors with value == 0 are accepted: the product value becomes 0 and
  /// the absolute uncertainty is propagated via root-sum-square of the
  /// absolute uncertainties of the zero-valued factors (since relative
  /// uncertainty is undefined for zero).
  static Uncertainty multiply(List<Uncertainty> factors) {
    if (factors.isEmpty) {
      throw ArgumentError('factors must not be empty');
    }
    var value = 1.0;
    var relVarSum = 0.0;
    var absVarSumForZero = 0.0;
    var hasZero = false;
    for (final f in factors) {
      value *= f.value;
      if (f.value == 0) {
        hasZero = true;
        absVarSumForZero += f.uncertainty * f.uncertainty;
      } else {
        final rel = f.uncertainty / f.value.abs();
        relVarSum += rel * rel;
      }
    }
    if (hasZero) {
      // Product is zero; uncertainty comes only from the zero-valued factors
      // (the relative contributions of other factors vanish against zero).
      return Uncertainty(0.0, sqrt(absVarSumForZero));
    }
    final relUnc = sqrt(relVarSum);
    return Uncertainty(value, value.abs() * relUnc);
  }

  /// Power: z = x^n → u(z)/z = |n| * u(x)/x.
  ///
  /// Throws [ArgumentError] when:
  /// - `base.value == 0` and `exponent <= 0` (undefined or infinite result);
  /// - `base.value < 0` and `exponent` is non-integer (no real result);
  /// - the resulting value is NaN/Infinity.
  static Uncertainty power(Uncertainty base, double exponent) {
    if (base.value == 0) {
      if (exponent <= 0) {
        throw ArgumentError(
            'base value must not be zero for non-positive exponent');
      }
      // 0^n = 0 for n > 0; uncertainty is 0 (relative formula divides by x).
      return Uncertainty(0.0, 0.0);
    }
    if (base.value < 0 && exponent != exponent.truncateToDouble()) {
      throw ArgumentError(
          'negative base with non-integer exponent has no real result');
    }
    final value = pow(base.value, exponent).toDouble();
    if (value.isNaN || value.isInfinite) {
      throw ArgumentError(
          'power result is not finite (base=${base.value}, exponent=$exponent)');
    }
    final relUnc = exponent.abs() * base.uncertainty / base.value.abs();
    return Uncertainty(value, value.abs() * relUnc);
  }

  /// Type B uncertainty from instrument error limit.
  ///
  /// Uniform distribution: error / sqrt(3).
  /// Triangular distribution: error / sqrt(6).
  static double typeB(
    double instrumentError, {
    Distribution distribution = Distribution.uniform,
  }) {
    final divisor =
        distribution == Distribution.uniform ? sqrt(3) : sqrt(6);
    return instrumentError / divisor;
  }

  /// Combine Type A and Type B uncertainties: sqrt(uA² + uB²).
  static double combine(double uA, double uB) {
    return sqrt(uA * uA + uB * uB);
  }
}
