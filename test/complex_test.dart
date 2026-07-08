import 'package:calclab/core/calculator/complex.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Complex 运算', () {
    test('加法', () {
      expect(Complex(1, 2) + Complex(3, 4), Complex(4, 6));
      expect(Complex(-1, 0) + Complex(0, 1), Complex(-1, 1));
    });

    test('减法', () {
      expect(Complex(5, 7) - Complex(2, 3), Complex(3, 4));
      expect(Complex(0, 0) - Complex(1, 1), Complex(-1, -1));
    });

    test('乘法 (1+2i)*(3-4i) = 11+2i', () {
      expect(Complex(1, 2) * Complex(3, -4), Complex(11, 2));
    });

    test('除法', () {
      // (1+2i)/(1+2i) = 1
      expect(Complex(1, 2) / Complex(1, 2), const Complex(1, 0));
      // (11+2i)/(3-4i) = 1+2i
      expect(Complex(11, 2) / Complex(3, -4), Complex(1, 2));
    });

    test('除法分母为零抛异常', () {
      expect(() => Complex(1, 1) / Complex(0, 0), throwsException);
    });

    test('取反', () {
      expect(-Complex(3, -4), Complex(-3, 4));
    });
  });

  group('Complex 模与辐角', () {
    test('模 |3+4i| = 5', () {
      expect(Complex(3, 4).modulus(), closeTo(5, 1e-10));
    });

    test('辐角 arg(3+4i) ≈ 0.9273', () {
      expect(Complex(3, 4).argument(), closeTo(0.9272952180016122, 1e-10));
    });

    test('实数辐角为 0', () {
      expect(Complex(5, 0).argument(), closeTo(0, 1e-10));
    });

    test('纯虚数辐角为 π/2', () {
      expect(Complex(0, 5).argument(), closeTo(1.5707963267948966, 1e-10));
    });
  });

  group('Complex 共轭与指数', () {
    test('共轭', () {
      expect(Complex(3, 4).conjugate(), Complex(3, -4));
      expect(Complex(0, 0).conjugate(), const Complex(0, 0));
    });

    test('欧拉公式 e^(iπ) = -1', () {
      final result = Complex(0, 3.141592653589793).exp();
      expect(result.real, closeTo(-1, 1e-10));
      expect(result.imaginary, closeTo(0, 1e-10));
    });

    test('e^(1+0i) = e', () {
      final result = Complex(1, 0).exp();
      expect(result.real, closeTo(2.718281828459045, 1e-10));
      expect(result.imaginary, closeTo(0, 1e-10));
    });
  });

  group('Complex toString', () {
    test('实数', () {
      expect(Complex(5, 0).toString(), '5');
      expect(Complex(-3, 0).toString(), '-3');
    });

    test('纯虚数', () {
      expect(const Complex(0, 1).toString(), 'i');
      expect(const Complex(0, -1).toString(), '-i');
      expect(Complex(0, 5).toString(), '5i');
      expect(Complex(0, -3).toString(), '-3i');
    });

    test('一般复数', () {
      expect(Complex(3, 4).toString(), '3+4i');
      expect(Complex(3, -4).toString(), '3-4i');
      expect(Complex(2, 1).toString(), '2+i');
      expect(Complex(2, -1).toString(), '2-i');
    });
  });

  group('Complex.parse', () {
    test('实数', () {
      expect(Complex.parse('2'), const Complex(2, 0));
      expect(Complex.parse('-3.5'), const Complex(-3.5, 0));
    });

    test('纯虚数单位', () {
      expect(Complex.parse('i'), const Complex(0, 1));
      expect(Complex.parse('-i'), const Complex(0, -1));
      expect(Complex.parse('+i'), const Complex(0, 1));
    });

    test('纯虚数', () {
      expect(Complex.parse('5i'), const Complex(0, 5));
      expect(Complex.parse('-3i'), const Complex(0, -3));
    });

    test('一般复数', () {
      expect(Complex.parse('3+4i'), Complex(3, 4));
      expect(Complex.parse('3-4i'), Complex(3, -4));
      expect(Complex.parse('2.5+3.7i'), Complex(2.5, 3.7));
    });

    test('带空格', () {
      expect(Complex.parse(' 3 + 4i '), Complex(3, 4));
    });

    test('非法输入抛 FormatException', () {
      expect(() => Complex.parse(''), throwsFormatException);
      expect(() => Complex.parse('abc'), throwsFormatException);
    });
  });

  group('Complex 相等与 hashCode', () {
    test('相等容差', () {
      expect(Complex(1, 2) == Complex(1, 2), isTrue);
      expect(Complex(1, 2) == Complex(1.0000000001, 2), isTrue);
      expect(Complex(1, 2) == Complex(1.1, 2), isFalse);
    });

    test('hashCode 一致', () {
      expect(Complex(1, 2).hashCode, Complex(1, 2).hashCode);
    });
  });
}
