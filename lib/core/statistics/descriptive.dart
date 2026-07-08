import 'dart:math';

/// Descriptive statistics for a sample of numerical data.
///
/// Provides both sample (n-1) and population (n) variance/std estimators,
/// along with median, min, max, and Type A uncertainty (GUM framework).
class DescriptiveStats {
  /// Number of data points.
  final int n;

  /// Sum of all data points.
  final double sum;

  /// Arithmetic mean.
  final double mean;

  /// Sample variance (divided by n-1). Zero when n < 2.
  final double variance;

  /// Population variance (divided by n).
  final double populationVariance;

  /// Sample standard deviation = sqrt(variance).
  final double sampleStd;

  /// Population standard deviation = sqrt(populationVariance).
  final double populationStd;

  /// Minimum value in the data.
  final double min;

  /// Maximum value in the data.
  final double max;

  /// Median of the data.
  final double median;

  /// Type A uncertainty (GUM) = sampleStd / sqrt(n). Zero when n < 2.
  final double typeAUncertainty;

  DescriptiveStats({
    required this.n,
    required this.sum,
    required this.mean,
    required this.variance,
    required this.populationVariance,
    required this.sampleStd,
    required this.populationStd,
    required this.min,
    required this.max,
    required this.median,
    required this.typeAUncertainty,
  });

  /// Computes descriptive statistics from [data].
  ///
  /// Throws [ArgumentError] if [data] is empty or contains NaN/Infinity
  /// values (these propagate silently through every statistic and would
  /// corrupt downstream outlier detection and UI display).
  static DescriptiveStats compute(List<double> data) {
    if (data.isEmpty) {
      throw ArgumentError('data must not be empty');
    }
    for (var i = 0; i < data.length; i++) {
      final x = data[i];
      if (x.isNaN || x.isInfinite) {
        throw ArgumentError(
            'data[$i] must be finite, got $x');
      }
    }

    final n = data.length;
    var sum = 0.0;
    var minVal = data[0];
    var maxVal = data[0];

    for (final x in data) {
      sum += x;
      if (x < minVal) minVal = x;
      if (x > maxVal) maxVal = x;
    }
    if (sum.isInfinite) {
      throw ArgumentError(
          'sum overflow (data magnitude too large for double)');
    }

    final mean = sum / n;

    var sumSqDev = 0.0;
    for (final x in data) {
      sumSqDev += (x - mean) * (x - mean);
    }

    final populationVariance = sumSqDev / n;
    final variance = n > 1 ? sumSqDev / (n - 1) : 0.0;
    final populationStd = sqrt(populationVariance);
    final sampleStd = sqrt(variance);
    final typeAUncertainty = n > 1 ? sampleStd / sqrt(n.toDouble()) : 0.0;

    final sorted = List<double>.from(data)..sort();
    final double median;
    if (n % 2 == 1) {
      median = sorted[n ~/ 2];
    } else {
      median = (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2;
    }

    return DescriptiveStats(
      n: n,
      sum: sum,
      mean: mean,
      variance: variance,
      populationVariance: populationVariance,
      sampleStd: sampleStd,
      populationStd: populationStd,
      min: minVal,
      max: maxVal,
      median: median,
      typeAUncertainty: typeAUncertainty,
    );
  }
}
