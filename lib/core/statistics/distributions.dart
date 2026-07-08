import 'dart:math' as math;

/// 概率分布函数集合：标准正态分布 PDF/CDF 与 t 分布临界值表。
class Distributions {
  Distributions._();

  /// 标准正态分布概率密度函数 f(z) = (1/√(2π)) · e^(-z²/2)
  static double normalPdf(double z) {
    return (1 / math.sqrt(2 * math.pi)) * math.exp(-z * z / 2);
  }

  /// 标准正态分布累积分布函数 Φ(z)。
  ///
  /// 使用 Abramowitz & Stegun 7.1.26 近似公式（基于 erf），最大误差 < 7.5e-8。
  static double normalCdf(double z) {
    if (z.isInfinite) return z > 0 ? 1.0 : 0.0;
    if (z.isNaN) return double.nan;

    final sign = z < 0;
    final x = z.abs() / math.sqrt(2);
    // erf(x) 近似：1 - (a1·t + a2·t² + a3·t³ + a4·t⁴ + a5·t⁵) · e^(-x²)
    // 其中 t = 1/(1+p·x)
    const p = 0.3275911;
    const a1 = 0.254829592;
    const a2 = -0.284496736;
    const a3 = 1.421413741;
    const a4 = -1.453152027;
    const a5 = 1.061405429;

    final t = 1 / (1 + p * x);
    final poly = a1 * t +
        a2 * t * t +
        a3 * t * t * t +
        a4 * t * t * t * t +
        a5 * t * t * t * t * t;
    final erf = 1 - poly * math.exp(-x * x);

    // Φ(z) = 0.5 · (1 + erf(z/√2)) for z >= 0
    // Φ(z) = 0.5 · (1 - erf(|z|/√2)) for z < 0
    final cdf = sign ? 0.5 * (1 - erf) : 0.5 * (1 + erf);
    if (cdf < 0) return 0;
    if (cdf > 1) return 1;
    return cdf;
  }

  /// t 分布临界值。
  ///
  /// [df] 自由度（≥1，支持 1..30；>30 时使用 1/df 插值外推到正态）。
  /// [alpha] 单侧右尾概率，仅支持 0.05 / 0.025 / 0.01。
  ///
  /// 返回 t 值使得 P(T > t) = alpha（右尾）。
  /// 等价地，双侧检验中 P(|T| > t) = 2·alpha。
  ///
  /// 例：tCriticalValue(10, 0.025) ≈ 2.228（即双侧 α=0.05 的临界值）。
  static double tCriticalValue(int df, double alpha) {
    if (df < 1) {
      throw ArgumentError('自由度 df 必须 ≥ 1，当前为 $df');
    }
    final table = _tTable[alpha];
    if (table == null) {
      throw ArgumentError('仅支持 α=0.05/0.025/0.01，当前为 $alpha');
    }

    // df 在表内（1..30）直接查表
    if (df <= 30) {
      return table[df - 1];
    }

    // df > 30：使用 df=30 与 df=∞ 两点线性插值（按 30/df 比例外推）
    final t30 = table[29];
    final tInf = _zCritical(alpha);
    if (df >= 1000000) return tInf;
    final ratio = 30.0 / df;
    return tInf + (t30 - tInf) * ratio;
  }

  /// 标准正态分布的单侧分位数（右尾概率为 alpha 的 z 值）。
  static double _zCritical(double alpha) {
    switch (alpha) {
      case 0.05:
        return 1.6448536269514722;
      case 0.025:
        return 1.959963984540054;
      case 0.01:
        return 2.3263478740408408;
      default:
        throw ArgumentError('不支持的 α: $alpha');
    }
  }

  /// t 分布临界值表（单侧右尾概率 alpha）。
  ///
  /// 索引 0..29 对应 df=1..30。数值取自标准 t 分布表。
  /// 使用 final 而非 const，因为 double 不能作为 const Map 的 key。
  static final _tTable = <double, List<double>>{
    // 单侧 α=0.05（双侧 0.10）
    0.05: [
      6.314, 2.920, 2.353, 2.132, 2.015, // df 1-5
      1.943, 1.895, 1.860, 1.833, 1.812, // df 6-10
      1.796, 1.782, 1.771, 1.761, 1.753, // df 11-15
      1.746, 1.740, 1.734, 1.729, 1.725, // df 16-20
      1.721, 1.717, 1.714, 1.711, 1.708, // df 21-25
      1.706, 1.703, 1.701, 1.699, 1.697, // df 26-30
    ],
    // 单侧 α=0.025（双侧 0.05）
    0.025: [
      12.706, 4.303, 3.182, 2.776, 2.571, // df 1-5
      2.447, 2.365, 2.306, 2.262, 2.228, // df 6-10
      2.201, 2.179, 2.160, 2.145, 2.131, // df 11-15
      2.120, 2.110, 2.101, 2.093, 2.086, // df 16-20
      2.080, 2.074, 2.069, 2.064, 2.060, // df 21-25
      2.056, 2.052, 2.048, 2.045, 2.042, // df 26-30
    ],
    // 单侧 α=0.01（双侧 0.02）
    0.01: [
      31.821, 6.965, 4.541, 3.747, 3.365, // df 1-5
      3.143, 2.998, 2.896, 2.821, 2.764, // df 6-10
      2.718, 2.681, 2.650, 2.624, 2.602, // df 11-15
      2.583, 2.567, 2.552, 2.539, 2.528, // df 16-20
      2.518, 2.508, 2.500, 2.492, 2.485, // df 21-25
      2.479, 2.473, 2.467, 2.462, 2.457, // df 26-30
    ],
  };
}
