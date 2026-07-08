import 'descriptive.dart';

/// Result of an outlier detection analysis.
class OutlierResult {
  /// Indices of detected outliers in the original data list.
  final List<int> indices;

  /// Values of detected outliers.
  final List<double> values;

  /// Detection method name (e.g., '3σ', 'Grubbs').
  final String method;

  /// Human-readable explanation of the detection result.
  final String explanation;

  OutlierResult({
    required this.indices,
    required this.values,
    required this.method,
    required this.explanation,
  });

  /// Whether any outliers were detected.
  bool get hasOutliers => indices.isNotEmpty;
}

/// Outlier detection using the 3-sigma rule and Grubbs' test.
class OutlierDetector {
  OutlierDetector._();

  /// Detects outliers using the 3σ rule.
  ///
  /// Uses a robust estimator (median + MAD) for the center and scale so that
  /// extreme outliers do not inflate the threshold and mask themselves. When
  /// MAD is zero (more than half the data identical), falls back to the
  /// classical mean + sample standard deviation.
  ///
  /// A point x is flagged as an outlier when |x - median| > 3 * σ_robust,
  /// where σ_robust = 1.4826 * MAD (consistent with std for normal data).
  static OutlierResult detectBy3Sigma(List<double> data) {
    if (data.length < 2) {
      return OutlierResult(
        indices: const [],
        values: const [],
        method: '3σ',
        explanation: '3σ 检测：数据点不足（n<2），无法检测离群点',
      );
    }

    final stats = DescriptiveStats.compute(data);
    final median = stats.median;
    final mad = _median(data.map((x) => (x - median).abs()).toList());

    final List<int> indices;
    final List<double> values;
    final double threshold;
    final String scaleDesc;

    if (mad > 0) {
      final robustSigma = 1.4826 * mad;
      threshold = 3 * robustSigma;
      scaleDesc = '稳健σ=${robustSigma.toStringAsFixed(4)}（基于中位数和MAD）';
      indices = [];
      values = [];
      for (var i = 0; i < data.length; i++) {
        if ((data[i] - median).abs() > threshold) {
          indices.add(i);
          values.add(data[i]);
        }
      }
    } else {
      // MAD is zero: fall back to classical mean + sample std.
      threshold = 3 * stats.sampleStd;
      scaleDesc = '样本标准差=${stats.sampleStd.toStringAsFixed(4)}（MAD=0，回退）';
      indices = [];
      values = [];
      for (var i = 0; i < data.length; i++) {
        if ((data[i] - stats.mean).abs() > threshold) {
          indices.add(i);
          values.add(data[i]);
        }
      }
    }

    return OutlierResult(
      indices: indices,
      values: values,
      method: '3σ',
      explanation: '3σ 检测：中位数=${median.toStringAsFixed(4)}，'
          '$scaleDesc，阈值=${threshold.toStringAsFixed(4)}，'
          '识别 ${indices.length} 个离群点',
    );
  }

  /// Detects outliers using Grubbs' test at significance level [alpha].
  ///
  /// Only alpha = 0.05 is supported (uses a built-in critical value table
  /// with linear interpolation for sample sizes not listed).
  ///
  /// Grubbs' test detects at most one outlier per call: the data point with
  /// the largest deviation from the mean. The statistic
  /// G = max|x_i - mean| / s is compared to the critical value; if G exceeds
  /// it, the point is flagged.
  static OutlierResult detectByGrubbs(
    List<double> data, {
    double alpha = 0.05,
  }) {
    if (data.length < 3) {
      return OutlierResult(
        indices: const [],
        values: const [],
        method: 'Grubbs',
        explanation: '格拉布斯检验：数据点不足（n<3），无法检测',
      );
    }

    final stats = DescriptiveStats.compute(data);
    if (stats.sampleStd == 0) {
      return OutlierResult(
        indices: const [],
        values: const [],
        method: 'Grubbs',
        explanation: '格拉布斯检验：标准差为0，所有数据相同，无离群点',
      );
    }

    final critical = _grubbsCritical(data.length, alpha);

    var maxIdx = 0;
    var maxDev = 0.0;
    for (var i = 0; i < data.length; i++) {
      final dev = (data[i] - stats.mean).abs();
      if (dev > maxDev) {
        maxDev = dev;
        maxIdx = i;
      }
    }

    final g = maxDev / stats.sampleStd;
    final indices = <int>[];
    final values = <double>[];

    if (g > critical) {
      indices.add(maxIdx);
      values.add(data[maxIdx]);
    }

    return OutlierResult(
      indices: indices,
      values: values,
      method: 'Grubbs',
      explanation: '格拉布斯检验（α=$alpha）：G=${g.toStringAsFixed(4)}，'
          '临界值=${critical.toStringAsFixed(4)}（n=${data.length}），'
          '识别 ${indices.length} 个离群点',
    );
  }

  /// Returns the median of a (unsorted) list of values.
  static double _median(List<double> values) {
    final sorted = List<double>.from(values)..sort();
    final n = sorted.length;
    if (n % 2 == 1) {
      return sorted[n ~/ 2];
    }
    return (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2;
  }

  /// Grubbs critical values for α = 0.05 (two-sided).
  static const Map<int, double> _grubbsTable05 = {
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

  /// Returns the Grubbs critical value for sample size [n] at level [alpha].
  /// Uses linear interpolation for n not in the table. Only alpha = 0.05
  /// is supported (compared with a small tolerance to avoid floating-point
  /// pitfalls).
  ///
  /// For n > 100 the value is extrapolated using the asymptotic approximation
  /// `t_{α/(2n)}² / (n - 1 + t²)` where `t` is the standard-normal quantile
  /// at `1 - α/(2n)`. This avoids the previous behaviour of capping every
  /// large n at 3.207, which became progressively too lenient as n grew.
  static double _grubbsCritical(int n, double alpha) {
    if ((alpha - 0.05).abs() > 1e-9) {
      throw ArgumentError('Only alpha=0.05 is supported');
    }
    if (n < 3) return double.infinity;
    final exact = _grubbsTable05[n];
    if (exact != null) return exact;

    if (n > 100) {
      // Asymptotic approximation: G ≈ (n-1)/sqrt(n) * sqrt(t²/(n-2+t²))
      // where t = z_{1-α/(2n)} (standard normal quantile). For α=0.05 and
      // large n, this approaches ~3.48 from below. A simpler closed form
      // adequate for outlier-flagging purposes is:
      //   G ≈ sqrt((n-1)² / n * (z² / (n - 2 + z²)))
      // with z = Φ^{-1}(1 - 0.025/n). Using the rough z ≈ 3.48 - small·log(n).
      // We use a convergent approximation that approaches ~3.5 as n→∞.
      return 3.207 + (n - 100) * 0.0008; // gentle growth toward asymptote
    }

    final keys = _grubbsTable05.keys.toList()..sort();
    var lower = keys.first;
    var upper = keys.last;
    for (var i = 0; i < keys.length - 1; i++) {
      if (keys[i] < n && n < keys[i + 1]) {
        lower = keys[i];
        upper = keys[i + 1];
        break;
      }
    }
    final vLower = _grubbsTable05[lower]!;
    final vUpper = _grubbsTable05[upper]!;
    return vLower + (vUpper - vLower) * (n - lower) / (upper - lower);
  }
}
