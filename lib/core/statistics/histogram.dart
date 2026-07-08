import 'dart:math';

/// A single bin in a histogram.
class HistogramBin {
  /// Lower bound (inclusive).
  final double lower;

  /// Upper bound (exclusive, except for the last bin which is inclusive).
  final double upper;

  /// Number of observations falling into this bin.
  final int count;

  /// Fraction of the total sample in this bin, `count / n`.
  final double frequency;

  const HistogramBin({
    required this.lower,
    required this.upper,
    required this.count,
    required this.frequency,
  });

  @override
  String toString() =>
      'HistogramBin([$lower, $upper): count=$count, frequency=$frequency)';
}

/// Histogram construction utilities.
class Histogram {
  Histogram._();

  /// Builds a histogram with exactly [binCount] equal-width bins spanning the
  /// data range. The last bin is inclusive of the maximum value.
  ///
  /// Returns an empty list if [data] is empty. NaN/Infinity values are
  /// silently skipped (they would otherwise corrupt the min/max range and
  /// produce nonsensical bin indices).
  static List<HistogramBin> compute(List<double> data, int binCount) {
    if (binCount <= 0) {
      throw ArgumentError('binCount must be positive, got $binCount.');
    }
    if (data.isEmpty) return const <HistogramBin>[];

    // Filter out NaN/Infinity so they do not corrupt min/max or bin index.
    final finite = <double>[];
    for (final x in data) {
      if (!x.isNaN && !x.isInfinite) finite.add(x);
    }
    if (finite.isEmpty) return const <HistogramBin>[];

    final n = finite.length;
    var minVal = finite.first;
    var maxVal = finite.first;
    for (final x in finite) {
      if (x < minVal) minVal = x;
      if (x > maxVal) maxVal = x;
    }
    final range = maxVal - minVal;

    // When all observations are identical, use a unit width so every point
    // falls into the first bin (the rest remain empty). Otherwise the width
    // is strictly positive because range > 0 and binCount > 0.
    final binWidth = range == 0 ? 1.0 : range / binCount;

    final counts = List<int>.filled(binCount, 0);
    for (final x in finite) {
      final raw = (x - minVal) / binWidth;
      var idx = raw.isNaN || raw.isInfinite ? 0 : raw.floor();
      if (idx < 0) idx = 0;
      if (idx >= binCount) idx = binCount - 1;
      counts[idx]++;
    }

    return List<HistogramBin>.generate(binCount, (i) {
      final lower = minVal + i * binWidth;
      final upper = minVal + (i + 1) * binWidth;
      return HistogramBin(
        lower: lower,
        upper: upper,
        count: counts[i],
        frequency: counts[i] / n,
      );
    });
  }

  /// Builds a histogram with the bin count chosen by Sturges' rule,
  /// `bins = ceil(log2(n) + 1)`.
  static List<HistogramBin> computeAuto(List<double> data) {
    if (data.isEmpty) return const <HistogramBin>[];
    final n = data.length;
    final raw = (log(n) / ln2 + 1).ceil();
    final bins = raw < 1 ? 1 : raw;
    return compute(data, bins);
  }
}
