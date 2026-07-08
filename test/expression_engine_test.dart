import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:calclab/core/calculator/expression_engine.dart';

void main() {
  const eps = 1e-9;
  const engine = ExpressionEngine();

  group('四则运算', () {
    test('2+3 = 5', () {
      expect(engine.evaluate('2+3'), closeTo(5.0, eps));
    });
    test('2*3 = 6', () {
      expect(engine.evaluate('2*3'), closeTo(6.0, eps));
    });
    test('10/4 = 2.5', () {
      expect(engine.evaluate('10/4'), closeTo(2.5, eps));
    });
    test('(2+3)*4 = 20', () {
      expect(engine.evaluate('(2+3)*4'), closeTo(20.0, eps));
    });
    test('-5 = -5（一元负号）', () {
      expect(engine.evaluate('-5'), closeTo(-5.0, eps));
    });
    test('3.14 = 3.14', () {
      expect(engine.evaluate('3.14'), closeTo(3.14, eps));
    });
  });

  group('幂运算', () {
    test('2^3 = 8', () {
      expect(engine.evaluate('2^3'), closeTo(8.0, eps));
    });
    test('2^3^2 = 512（右结合）', () {
      expect(engine.evaluate('2^3^2'), closeTo(512.0, eps));
    });
  });

  group('三角函数（弧度）', () {
    test('sin(0) = 0', () {
      expect(engine.evaluate('sin(0)'), closeTo(0.0, eps));
    });
    test('cos(0) = 1', () {
      expect(engine.evaluate('cos(0)'), closeTo(1.0, eps));
    });
  });

  group('三角函数（角度）', () {
    test('sin(90) = 1', () {
      expect(
        engine.evaluate('sin(90)', angleMode: true),
        closeTo(1.0, eps),
      );
    });
    test('cos(180) = -1', () {
      expect(
        engine.evaluate('cos(180)', angleMode: true),
        closeTo(-1.0, eps),
      );
    });
    test('2sin(30) = 1（隐式乘法）', () {
      expect(
        engine.evaluate('2sin(30)', angleMode: true),
        closeTo(1.0, eps),
      );
    });
  });

  group('常数与隐式乘法', () {
    test('2π = 2*pi', () {
      expect(engine.evaluate('2π'), closeTo(2 * math.pi, eps));
    });
    test('3(4+5) = 27', () {
      expect(engine.evaluate('3(4+5)'), closeTo(27.0, eps));
    });
  });

  group('函数', () {
    test('sqrt(16) = 4', () {
      expect(engine.evaluate('sqrt(16)'), closeTo(4.0, eps));
    });
    test('ln(e) = 1', () {
      expect(engine.evaluate('ln(e)'), closeTo(1.0, eps));
    });
    test('log(100) = 2', () {
      expect(engine.evaluate('log(100)'), closeTo(2.0, eps));
    });
  });

  group('阶乘', () {
    test('5! = 120', () {
      expect(engine.evaluate('5!'), closeTo(120.0, eps));
    });
  });

  group('错误处理', () {
    test('2++3 抛出 ExpressionException', () {
      expect(
        () => engine.evaluate('2++3'),
        throwsA(isA<ExpressionException>()),
      );
    });
  });
}
