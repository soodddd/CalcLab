import 'package:calclab/core/calculator/equation_solver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('一元二次方程', () {
    test('实根 x²-5x+6=0 → x1=3, x2=2', () {
      final r = EquationSolver.solveQuadratic(1, -5, 6);
      expect(r.isReal, isTrue);
      expect(r.discriminant, closeTo(1, 1e-10));
      expect(r.root1.real, closeTo(3, 1e-10));
      expect(r.root2.real, closeTo(2, 1e-10));
    });

    test('重根 x²-2x+1=0 → x1=x2=1', () {
      final r = EquationSolver.solveQuadratic(1, -2, 1);
      expect(r.isReal, isTrue);
      expect(r.discriminant, closeTo(0, 1e-10));
      expect(r.root1.real, closeTo(1, 1e-10));
      expect(r.root2.real, closeTo(1, 1e-10));
    });

    test('复根 x²+1=0 → x1=i, x2=-i', () {
      final r = EquationSolver.solveQuadratic(1, 0, 1);
      expect(r.isReal, isFalse);
      expect(r.discriminant, closeTo(-4, 1e-10));
      expect(r.root1.real, closeTo(0, 1e-10));
      expect(r.root1.imaginary, closeTo(1, 1e-10));
      expect(r.root2.real, closeTo(0, 1e-10));
      expect(r.root2.imaginary, closeTo(-1, 1e-10));
    });

    test('a=0 抛异常', () {
      expect(
        () => EquationSolver.solveQuadratic(0, 2, 3),
        throwsArgumentError,
      );
    });

    test('toString 实根', () {
      final r = EquationSolver.solveQuadratic(1, -5, 6);
      expect(r.toString(), 'x1=3, x2=2');
    });

    test('toString 复根', () {
      final r = EquationSolver.solveQuadratic(1, 0, 1);
      expect(r.toString(), contains('i'));
    });
  });

  group('二元一次方程组', () {
    test('2x+3y=8; x-y=1 → x=2.2, y=1.2', () {
      final r = EquationSolver.solveLinear2(2, 3, 8, 1, -1, 1);
      expect(r.x, closeTo(2.2, 1e-10));
      expect(r.y, closeTo(1.2, 1e-10));
    });

    test('x+y=3; 2x+2y=6 → 无唯一解', () {
      expect(
        () => EquationSolver.solveLinear2(1, 1, 3, 2, 2, 6),
        throwsArgumentError,
      );
    });

    test('toString', () {
      final r = EquationSolver.solveLinear2(1, 1, 5, 1, -1, 1);
      // x=3, y=2
      expect(r.toString(), 'x=3, y=2');
    });

    test('简单方程组 x=2; y=3', () {
      // 1x + 0y = 2; 0x + 1y = 3
      final r = EquationSolver.solveLinear2(1, 0, 2, 0, 1, 3);
      expect(r.x, closeTo(2, 1e-10));
      expect(r.y, closeTo(3, 1e-10));
    });
  });
}
