import 'dart:math';

/// Outcome of a data-cleaning operation.
class CleaningResult {
  /// Data remaining after cleaning, in original input order.
  final List<double> cleanedData;

  /// Original indices (0-based) of points that were removed.
  final List<int> removedIndices;

  /// Identifier of the cleaning method, e.g. `3sigma` or `grubbs`.
  final String method;

  /// Human-readable description of what was done.
  final String summary;

  const CleaningResult({
    required this.cleanedData,
    required this.removedIndices,
    required this.method,
    required this.summary,
  });
}

/// Outlier removal and smoothing utilities for one-dimensional data.
class DataCleaning {
  DataCleaning._();

  /// Removes outliers using an iterative robust 3σ criterion.
  ///
  /// On each iteration the most deviant point (largest |x - mean|) is tested
  /// against the mean and population standard deviation of the *remaining*
  /// points (leave-one-out). If it deviates by more than 3σ from that robust
  /// mean it is removed and the procedure repeats. This mitigates the masking
  /// effect where a single extreme outlier inflates σ enough to hide itself,
  /// which would occur with a single-pass 3σ on the full sample.
  ///
  /// Limitation: when multiple similar outliers cluster together (e.g.
  /// `[1, 2, 3, 100, 100]`), the leave-one-out robust σ may still be large
  /// enough to mask the cluster. For such cases consider IQR-based detection
  /// or the Grubbs method (which only removes one point per call but is
  /// applied iteratively here too).
  ///
  /// Requires at least 3 points to begin; stops once fewer than 3 remain or
  /// no point exceeds the threshold.
  static CleaningResult removeOutliers3Sigma(List<double> data) {
    _validateFinite(data);
    if (data.length < 3) {
      return CleaningResult(
        cleanedData: List<double>.from(data),
        removedIndices: const <int>[],
        method: '3sigma',
        summary:
            'Insufficient data (n=${data.length} < 3); no outliers removed.',
      );
    }

    final working = <MapEntry<int, double>>[
      for (var i = 0; i < data.length; i++) MapEntry(i, data[i]),
    ];
    final removed = <int>[];
    final removedValues = <double>[];

    while (working.length >= 3) {
      final values = working.map((e) => e.value).toList();
      final mean = _mean(values);

      // Locate the most deviant point.
      var maxIdx = 0;
      var maxDev = -1.0;
      for (var i = 0; i < working.length; i++) {
        final dev = (working[i].value - mean).abs();
        if (dev > maxDev) {
          maxDev = dev;
          maxIdx = i;
        }
      }

      // Robust statistics computed on the rest (leave-one-out).
      final rest = <double>[
        for (var i = 0; i < working.length; i++)
          if (i != maxIdx) working[i].value,
      ];
      final restMean = _mean(rest);
      final restStd = _popStd(rest);
      final candidate = working[maxIdx].value;
      final deviation = (candidate - restMean).abs();

      final bool isOutlier;
      if (restStd < 1e-12) {
        // Remaining points are (nearly) identical; the candidate is an outlier
        // iff it differs from them. Using a tolerance avoids false positives
        // when the residual std is a tiny non-zero value from floating-point
        // noise (e.g. 1e-17).
        isOutlier = deviation > 1e-9;
      } else {
        isOutlier = deviation > 3 * restStd;
      }

      if (!isOutlier) break;

      removed.add(working[maxIdx].key);
      removedValues.add(candidate);
      working.removeAt(maxIdx);
    }

    working.sort((a, b) => a.key.compareTo(b.key));
    removed.sort();

    final cleaned = working.map((e) => e.value).toList();
    return CleaningResult(
      cleanedData: cleaned,
      removedIndices: List<int>.from(removed),
      method: '3sigma',
      summary: _buildSummary(
        removedCount: removed.length,
        originalCount: data.length,
        removedValues: removedValues,
        criterion: '3σ',
      ),
    );
  }

  /// Removes outliers using the Grubbs test with recursive elimination.
  ///
  /// On each iteration the most deviant point is tested via the Grubbs
  /// statistic `G = max|x - mean| / sampleStd` against a critical value
  /// interpolated from the built-in α=0.05 table. If `G` exceeds the critical
  /// value the point is removed and the procedure repeats on the reduced
  /// sample. Only `alpha = 0.05` is supported.
  static CleaningResult removeOutliersGrubbs(List<double> data,
      {double alpha = 0.05}) {
    if ((alpha - 0.05).abs() > 1e-9) {
      throw ArgumentError(
          'Only alpha = 0.05 is supported, got alpha = $alpha.');
    }
    _validateFinite(data);
    if (data.length < 3) {
      return CleaningResult(
        cleanedData: List<double>.from(data),
        removedIndices: const <int>[],
        method: 'grubbs',
        summary:
            'Insufficient data (n=${data.length} < 3); no outliers removed.',
      );
    }

    final working = <MapEntry<int, double>>[
      for (var i = 0; i < data.length; i++) MapEntry(i, data[i]),
    ];
    final removed = <int>[];
    final removedValues = <double>[];

    while (working.length >= 3) {
      final values = working.map((e) => e.value).toList();
      final n = values.length;
      final mean = _mean(values);
      final std = _sampleStd(values);

      if (std == 0) break; // All identical; no outliers possible.

      var maxIdx = 0;
      var maxDev = -1.0;
      for (var i = 0; i < n; i++) {
        final dev = (values[i] - mean).abs();
        if (dev > maxDev) {
          maxDev = dev;
          maxIdx = i;
        }
      }

      final g = maxDev / std;
      final critical = _grubbsCriticalValue(n);

      if (g <= critical) break;

      removed.add(working[maxIdx].key);
      removedValues.add(working[maxIdx].value);
      working.removeAt(maxIdx);
    }

    working.sort((a, b) => a.key.compareTo(b.key));
    removed.sort();

    final cleaned = working.map((e) => e.value).toList();
    return CleaningResult(
      cleanedData: cleaned,
      removedIndices: List<int>.from(removed),
      method: 'grubbs',
      summary: _buildSummary(
        removedCount: removed.length,
        originalCount: data.length,
        removedValues: removedValues,
        criterion: 'Grubbs (α=0.05)',
      ),
    );
  }

  /// Simple moving average smoothing with a rectangular window of size
  /// [windowSize]. Returns `n - windowSize + 1` values, or an empty list if
  /// [windowSize] is larger than the data length.
  static List<double> movingAverage(List<double> data, int windowSize) {
    if (windowSize <= 0) {
      throw ArgumentError(
          'windowSize must be a positive integer, got $windowSize.');
    }
    if (windowSize > data.length) return const <double>[];

    final result = List<double>.filled(
        data.length - windowSize + 1, 0,
        growable: false);
    for (var i = 0; i < result.length; i++) {
      var sum = 0.0;
      for (var j = 0; j < windowSize; j++) {
        sum += data[i + j];
      }
      result[i] = sum / windowSize;
    }
    return List<double>.from(result);
  }

  static String _buildSummary({
    required int removedCount,
    required int originalCount,
    required List<double> removedValues,
    required String criterion,
  }) {
    if (removedCount == 0) {
      return 'No outliers detected by $criterion criterion (n=$originalCount).';
    }
    final valuesStr =
        removedValues.map((v) => v.toStringAsFixed(4)).join(', ');
    return 'Removed $removedCount outlier(s) by $criterion criterion: '
        '[$valuesStr]. Kept ${originalCount - removedCount} of $originalCount points.';
  }

  static double _mean(List<double> xs) =>
      xs.reduce((a, b) => a + b) / xs.length;

  /// Validates that all elements in [data] are finite (not NaN/Infinity).
  static void _validateFinite(List<double> data) {
    for (var i = 0; i < data.length; i++) {
      final x = data[i];
      if (x.isNaN || x.isInfinite) {
        throw ArgumentError('data[$i] must be finite, got $x');
      }
    }
  }

  static double _popStd(List<double> xs) {
    if (xs.isEmpty) return 0;
    final m = _mean(xs);
    final ss = xs.fold<double>(0, (a, x) => a + (x - m) * (x - m));
    return sqrt(ss / xs.length);
  }

  static double _sampleStd(List<double> xs) {
    if (xs.length < 2) return 0;
    final m = _mean(xs);
    final ss = xs.fold<double>(0, (a, x) => a + (x - m) * (x - m));
    return sqrt(ss / (xs.length - 1));
  }

  /// Grubbs critical value for α=0.05 with linear interpolation between the
  /// built-in table entries. For n > 100 a gentle extrapolation is used so
  /// the threshold keeps growing slowly toward the asymptotic limit (~3.5)
  /// instead of being capped at the n=100 value.
  static double _grubbsCriticalValue(int n) {
    const table = <int, double>{
      3: 1.153,
      4: 1.463,
      5: 1.672,
      6: 1.822,
      7: 1.938,
      8: 2.032,
      9: 2.110,
      10: 2.176,
      15: 2.409,
      20: 2.557,
      25: 2.663,
      30: 2.745,
      50: 2.956,
      100: 3.207,
    };

    if (n < 3) return double.infinity;
    final exact = table[n];
    if (exact != null) return exact;
    if (n > 100) return 3.207 + (n - 100) * 0.0008;

    final keys = table.keys.toList()..sort();
    var lo = keys.first;
    var hi = keys.last;
    for (final k in keys) {
      if (k < n) lo = k;
      if (k > n) {
        hi = k;
        break;
      }
    }
    final vLo = table[lo]!;
    final vHi = table[hi]!;
    return vLo + (vHi - vLo) * (n - lo) / (hi - lo);
  }
}
