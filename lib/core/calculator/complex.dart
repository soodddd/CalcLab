import 'dart:math' as math;

/// 复数类，支持加减乘除、模、辐角、共轭、指数（欧拉公式）。
///
/// 表示为 `a + bi`，其中 [real] 为实部，[imaginary] 为虚部。
class Complex {
  /// 实部
  final double real;

  /// 虚部
  final double imaginary;

  const Complex(this.real, this.imaginary);

  /// 实数构造（虚部为 0）
  const Complex.real(double value) : this(value, 0);

  /// 纯虚数构造（实部为 0）
  const Complex.imag(double value) : this(0, value);

  /// 虚数单位 i
  static const Complex i = Complex(0, 1);

  /// 加法
  Complex operator +(Complex other) =>
      Complex(real + other.real, imaginary + other.imaginary);

  /// 减法
  Complex operator -(Complex other) =>
      Complex(real - other.real, imaginary - other.imaginary);

  /// 乘法：(a+bi)(c+di) = (ac-bd) + (ad+bc)i
  Complex operator *(Complex other) => Complex(
        real * other.real - imaginary * other.imaginary,
        real * other.imaginary + imaginary * other.real,
      );

  /// 除法：分子分母同乘分母共轭
  Complex operator /(Complex other) {
    final denom = other.real * other.real + other.imaginary * other.imaginary;
    if (denom == 0) {
      throw const _ComplexException('复数除法分母为零');
    }
    final r = real * other.real + imaginary * other.imaginary;
    final im = -real * other.imaginary + imaginary * other.real;
    return Complex(r / denom, im / denom);
  }

  /// 取反
  Complex operator -() => Complex(-real, -imaginary);

  /// 相等：实部与虚部都相等（使用容差比较）
  @override
  bool operator ==(Object other) {
    if (other is! Complex) return false;
    return (real - other.real).abs() < 1e-9 &&
        (imaginary - other.imaginary).abs() < 1e-9;
  }

  @override
  int get hashCode => Object.hash(real, imaginary);

  /// 模 |z| = √(a² + b²)
  double modulus() => math.sqrt(real * real + imaginary * imaginary);

  /// 辐角 arg(z) = atan2(b, a)，单位弧度，范围 (-π, π]
  double argument() => math.atan2(imaginary, real);

  /// 共轭复数 a - bi
  Complex conjugate() => Complex(real, -imaginary);

  /// 指数 e^(a+bi) = e^a · (cos b + i sin b)（欧拉公式）
  Complex exp() {
    final ea = math.exp(real);
    return Complex(ea * math.cos(imaginary), ea * math.sin(imaginary));
  }

  /// 格式化为字符串：
  /// - 虚部为 0：`a`
  /// - 实部为 0：`bi`（b=1 时为 `i`，b=-1 时为 `-i`）
  /// - 一般：`a+bi` 或 `a-bi`（虚部为 1/-1 时简化为 `a+i` / `a-i`）
  @override
  String toString() {
    // 容差判断是否为零
    final realIsZero = real.abs() < 1e-10;
    final imagIsZero = imaginary.abs() < 1e-10;
    final imagIsOne = (imaginary - 1).abs() < 1e-10;
    final imagIsMinusOne = (imaginary + 1).abs() < 1e-10;

    if (imagIsZero) return _fmt(real);
    if (realIsZero) {
      if (imagIsOne) return 'i';
      if (imagIsMinusOne) return '-i';
      return '${_fmt(imaginary)}i';
    }
    final imagAbs = imaginary.abs();
    final sign = imaginary < 0 ? '-' : '+';
    final imagStr = imagIsOne
        ? 'i'
        : imagIsMinusOne
            ? 'i'
            : '${_fmt(imagAbs)}i';
    return '${_fmt(real)}$sign$imagStr';
  }

  /// 解析字符串为复数。
  ///
  /// 支持格式：
  /// - `3+4i`、`3-4i`、`3+4i`
  /// - `i`、`-i`、`+i`
  /// - `2`（实数）
  /// - `5i`、`-5i`
  /// - `2.5+3.7i`
  static Complex parse(String input) {
    final s = input.trim().replaceAll(' ', '');
    if (s.isEmpty) {
      throw const FormatException('空字符串无法解析为复数');
    }

    // 纯虚数单位 i / -i / +i
    if (s == 'i') return const Complex(0, 1);
    if (s == '-i') return const Complex(0, -1);
    if (s == '+i') return const Complex(0, 1);

    // 末尾以 i 结尾：可能是纯虚数或带虚部
    if (s.endsWith('i')) {
      // 查找最后一个 + 或 -（不在首位）作为实部与虚部分隔
      int? splitIndex;
      for (var idx = s.length - 2; idx > 0; idx--) {
        final c = s[idx];
        if (c == '+' || c == '-') {
          splitIndex = idx;
          break;
        }
      }
      if (splitIndex == null) {
        // 纯虚数：5i、-5i、2.5i
        final imagPart = s.substring(0, s.length - 1);
        if (imagPart.isEmpty || imagPart == '+') {
          return const Complex(0, 1);
        }
        if (imagPart == '-') {
          return const Complex(0, -1);
        }
        final v = double.tryParse(imagPart);
        if (v == null) {
          throw FormatException('无法解析虚部: "$imagPart"');
        }
        return Complex(0, v);
      }
      // a+bi 形式
      final realPart = s.substring(0, splitIndex);
      final imagPartStr = s.substring(splitIndex, s.length - 1);
      final realVal = double.tryParse(realPart);
      final imagVal = imagPartStr == '+'
          ? 1.0
          : imagPartStr == '-'
              ? -1.0
              : double.tryParse(imagPartStr);
      if (realVal == null || imagVal == null) {
        throw FormatException('无法解析复数: "$input"');
      }
      return Complex(realVal, imagVal);
    }

    // 纯实数
    final v = double.tryParse(s);
    if (v == null) {
      throw FormatException('无法解析复数: "$input"');
    }
    return Complex.real(v);
  }

  /// 格式化 double：整数去小数点，否则保留 6 位并去尾零
  static String _fmt(double v) {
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
}

/// 复数运算异常
class _ComplexException implements Exception {
  final String message;
  const _ComplexException(this.message);
  @override
  String toString() => message;
}
