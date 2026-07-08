import 'dart:math' as math;

import 'complex.dart';

/// 一元二次方程求解结果。
class QuadraticResult {
  /// 判别式 Δ = b² - 4ac
  final double discriminant;

  /// 两根（实根或复根）。当 Δ≥0 时为实根（imaginary=0），否则为共轭复根。
  final Complex root1;
  final Complex root2;

  /// 是否为实根
  final bool isReal;

  const QuadraticResult({
    required this.discriminant,
    required this.root1,
    required this.root2,
    required this.isReal,
  });

  @override
  String toString() {
    if (isReal) {
      return 'x1=${_fmt(root1.real)}, x2=${_fmt(root2.real)}';
    }
    return 'x1=${root1.toString()}, x2=${root2.toString()}';
  }
}

/// 二元一次方程组求解结果。
class Linear2Result {
  final double x;
  final double y;

  const Linear2Result({required this.x, required this.y});

  @override
  String toString() => 'x=${_fmt(x)}, y=${_fmt(y)}';
}

/// 方程求解器。
class EquationSolver {
  EquationSolver._();

  /// 求解一元二次方程 ax² + bx + c = 0。
  ///
  /// - a ≠ 0（否则抛 [ArgumentError]）
  /// - 判别式 Δ = b² - 4ac
  ///   - Δ > 0：两不相等实根
  ///   - Δ = 0：两相等实根（重根）
  ///   - Δ < 0：两共轭复根
  static QuadraticResult solveQuadratic(double a, double b, double c) {
    if (a.abs() < 1e-12) {
      throw ArgumentError('二次项系数 a 不能为零');
    }
    final delta = b * b - 4 * a * c;
    if (delta >= 0) {
      final sqrtDelta = math.sqrt(delta);
      final x1 = (-b + sqrtDelta) / (2 * a);
      final x2 = (-b - sqrtDelta) / (2 * a);
      return QuadraticResult(
        discriminant: delta,
        root1: Complex.real(x1),
        root2: Complex.real(x2),
        isReal: true,
      );
    }
    // 复根：x = (-b ± i√|Δ|) / (2a)
    final sqrtAbsDelta = math.sqrt(-delta);
    final realPart = -b / (2 * a);
    final imagPart = sqrtAbsDelta / (2 * a);
    return QuadraticResult(
      discriminant: delta,
      root1: Complex(realPart, imagPart),
      root2: Complex(realPart, -imagPart),
      isReal: false,
    );
  }

  /// 求解二元一次方程组：
  /// ```
  /// a1·x + b1·y = c1
  /// a2·x + b2·y = c2
  /// ```
  ///
  /// 行列式 D = a1·b2 - a2·b1。D=0 时抛 [ArgumentError]（无唯一解）。
  static Linear2Result solveLinear2(
    double a1, double b1, double c1,
    double a2, double b2, double c2,
  ) {
    final d = a1 * b2 - a2 * b1;
    if (d.abs() < 1e-12) {
      throw ArgumentError('方程组无唯一解（行列式为零）');
    }
    final dx = c1 * b2 - c2 * b1;
    final dy = a1 * c2 - a2 * c1;
    return Linear2Result(x: dx / d, y: dy / d);
  }
}

String _fmt(double v) {
  if (v.isNaN) return 'NaN';
  if (v.isInfinite) return v > 0 ? '∞' : '-∞';
  if (v == v.truncateToDouble()) {
    return v.toInt().toString();
  }
  var s = v.toStringAsFixed(6);
  s = s.replaceAll(RegExp(r'0+$'), '');
  s = s.replaceAll(RegExp(r'\.$'), '');
  return s;
}
