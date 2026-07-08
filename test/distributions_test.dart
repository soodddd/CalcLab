import 'package:calclab/core/statistics/distributions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:math' as math;

void main() {
  group('正态分布 PDF', () {
    test('PDF(0) = 1/√(2π) ≈ 0.3989', () {
      expect(Distributions.normalPdf(0), closeTo(1 / math.sqrt(2 * math.pi), 1e-10));
    });

    test('PDF(1) ≈ 0.2420', () {
      expect(Distributions.normalPdf(1), closeTo(0.24197072451914337, 1e-10));
    });

    test('PDF 对称性 PDF(-z) = PDF(z)', () {
      expect(Distributions.normalPdf(-1.5), closeTo(Distributions.normalPdf(1.5), 1e-10));
    });

    test('PDF 衰减 PDF(5) ≈ 1.487e-6', () {
      expect(Distributions.normalPdf(5), lessThan(1e-5));
      expect(Distributions.normalPdf(5), greaterThan(1e-7));
    });
  });

  group('正态分布 CDF', () {
    test('CDF(0) = 0.5', () {
      expect(Distributions.normalCdf(0), closeTo(0.5, 1e-7));
    });

    test('CDF(1.96) ≈ 0.975', () {
      expect(Distributions.normalCdf(1.96), closeTo(0.975, 1e-4));
    });

    test('CDF(-1.96) ≈ 0.025', () {
      expect(Distributions.normalCdf(-1.96), closeTo(0.025, 1e-4));
    });

    test('CDF(3) ≈ 0.99865', () {
      expect(Distributions.normalCdf(3), closeTo(0.99865, 1e-4));
    });

    test('CDF 对称性 CDF(-z) = 1 - CDF(z)', () {
      final a = Distributions.normalCdf(2.3);
      final b = Distributions.normalCdf(-2.3);
      expect(a + b, closeTo(1, 1e-6));
    });

    test('无穷大返回边界值', () {
      expect(Distributions.normalCdf(double.infinity), 1);
      expect(Distributions.normalCdf(double.negativeInfinity), 0);
    });
  });

  group('t 分布临界值', () {
    test('df=10, α=0.025（单侧）→ 2.228', () {
      expect(Distributions.tCriticalValue(10, 0.025), closeTo(2.228, 1e-3));
    });

    test('df=10, α=0.05 → 1.812', () {
      expect(Distributions.tCriticalValue(10, 0.05), closeTo(1.812, 1e-3));
    });

    test('df=10, α=0.01 → 2.764', () {
      expect(Distributions.tCriticalValue(10, 0.01), closeTo(2.764, 1e-3));
    });

    test('df=1, α=0.025 → 12.706', () {
      expect(Distributions.tCriticalValue(1, 0.025), closeTo(12.706, 1e-3));
    });

    test('df=30, α=0.025 → 2.042', () {
      expect(Distributions.tCriticalValue(30, 0.025), closeTo(2.042, 1e-3));
    });

    test('df=∞（≥1e6）收敛到正态分位数', () {
      // α=0.025 单侧 → z=1.960
      expect(Distributions.tCriticalValue(1000000, 0.025), closeTo(1.960, 1e-3));
    });

    test('df=60 介于 30 与 ∞ 之间', () {
      final v = Distributions.tCriticalValue(60, 0.025);
      // df=30 → 2.042, df=∞ → 1.960；插值后应在 2.001 附近
      expect(v, lessThan(2.042));
      expect(v, greaterThan(1.960));
    });

    test('df < 1 抛异常', () {
      expect(() => Distributions.tCriticalValue(0, 0.025), throwsArgumentError);
    });

    test('不支持的 alpha 抛异常', () {
      expect(
        () => Distributions.tCriticalValue(10, 0.075),
        throwsArgumentError,
      );
    });
  });
}
