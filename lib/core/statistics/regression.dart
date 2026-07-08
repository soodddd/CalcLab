/// Result of an ordinary least-squares linear regression fit.
class RegressionResult {
  /// Slope of the fitted line `y = slope * x + intercept`.
  final double slope;

  /// Intercept of the fitted line.
  final double intercept;

  /// Coefficient of determination R² = 1 - SS_res / SS_tot.
  final double rSquared;

  /// Residuals `y_i - fitted_i` for each input point, in input order.
  final List<double> residuals;

  /// Fitted values `slope * x_i + intercept` for each input point.
  final List<double> fitted;

  /// Human-readable equation, e.g. `y = 0.6x + 2.2`.
  final String equation;

  const RegressionResult({
    required this.slope,
    required this.intercept,
    required this.rSquared,
    required this.residuals,
    required this.fitted,
    required this.equation,
  });
}

/// Ordinary least-squares linear regression on paired observations.
class LinearRegression {
  LinearRegression._();

  /// Fits `y = slope * x + intercept` to the supplied paired observations.
  ///
  /// Both lists must be non-empty, of equal length, and contain at least two
  /// distinct x values (otherwise the slope is undefined). All values must be
  /// finite (NaN/Infinity would silently propagate into every statistic).
  static RegressionResult compute(List<double> x, List<double> y) {
    if (x.length != y.length) {
      throw ArgumentError(
          'x and y must have the same length: ${x.length} vs ${y.length}');
    }
    if (x.length < 2) {
      throw ArgumentError('At least 2 points are required, got ${x.length}');
    }
    for (var i = 0; i < x.length; i++) {
      if (x[i].isNaN || x[i].isInfinite) {
        throw ArgumentError('x[$i] must be finite, got ${x[i]}');
      }
    }
    for (var i = 0; i < y.length; i++) {
      if (y[i].isNaN || y[i].isInfinite) {
        throw ArgumentError('y[$i] must be finite, got ${y[i]}');
      }
    }

    final n = x.length;
    double sumX = 0, sumY = 0;
    for (var i = 0; i < n; i++) {
      sumX += x[i];
      sumY += y[i];
    }
    if (sumX.isInfinite || sumY.isInfinite) {
      throw ArgumentError('sum overflow (data magnitude too large)');
    }
    final meanX = sumX / n;
    final meanY = sumY / n;

    double sxy = 0, sxx = 0;
    for (var i = 0; i < n; i++) {
      final dx = x[i] - meanX;
      final dy = y[i] - meanY;
      sxy += dx * dy;
      sxx += dx * dx;
    }

    // Use a small tolerance so that floating-point noise on near-identical x
    // values does not produce a huge spurious slope from a tiny denominator.
    if (sxx < 1e-300) {
      throw ArgumentError(
          'Cannot fit a line: all x values are identical (zero variance).');
    }

    final slope = sxy / sxx;
    final intercept = meanY - slope * meanX;

    final fitted = List<double>.filled(n, 0, growable: false);
    final residuals = List<double>.filled(n, 0, growable: false);
    double ssRes = 0;
    double ssTot = 0;
    for (var i = 0; i < n; i++) {
      final f = slope * x[i] + intercept;
      fitted[i] = f;
      final r = y[i] - f;
      residuals[i] = r;
      ssRes += r * r;
      ssTot += (y[i] - meanY) * (y[i] - meanY);
    }

    // R² is undefined when y has zero variance. If the fit is also perfect
    // (ssRes == 0) report 1.0, otherwise fall back to 0.0.
    final double rSquared;
    if (ssTot == 0) {
      rSquared = ssRes == 0 ? 1.0 : 0.0;
    } else {
      rSquared = 1 - ssRes / ssTot;
    }

    return RegressionResult(
      slope: slope,
      intercept: intercept,
      rSquared: rSquared,
      residuals: List<double>.from(residuals),
      fitted: List<double>.from(fitted),
      equation: _buildEquation(slope, intercept),
    );
  }

  static String _buildEquation(double slope, double intercept) {
    final slopeStr = _format(slope);
    if (intercept.abs() < 1e-12) {
      return 'y = ${slopeStr}x';
    } else if (intercept > 0) {
      return 'y = ${slopeStr}x + ${_format(intercept)}';
    } else {
      return 'y = ${slopeStr}x - ${_format(intercept.abs())}';
    }
  }

  /// Formats a double for display, dropping trailing zeros and the decimal
  /// point when the value is integral. Falls back to scientific notation for
  /// very large magnitudes (>= 1e15) where `toInt()` would overflow int64
  /// and produce a misleading digit string.
  static String _format(double v) {
    if (v.isNaN) return 'NaN';
    if (v.isInfinite) return v > 0 ? '∞' : '-∞';
    if (v.abs() >= 1e15) {
      return v.toStringAsExponential(4);
    }
    if (v == v.truncateToDouble()) {
      return v.toInt().toString();
    }
    var s = v.toStringAsFixed(6);
    s = s.replaceAll(RegExp(r'0+$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
    return s;
  }
}
