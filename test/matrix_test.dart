import 'package:calclab/core/calculator/matrix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Matrix 构造', () {
    test('fromRows 正常', () {
      final m = Matrix.fromRows([
        [1, 2, 3],
        [4, 5, 6],
      ]);
      expect(m.rows, 2);
      expect(m.cols, 3);
      expect(m.at(0, 0), 1);
      expect(m.at(1, 2), 6);
    });

    test('空行抛异常', () {
      expect(() => Matrix.fromRows([]), throwsArgumentError);
    });

    test('列数不一致抛异常', () {
      expect(
        () => Matrix.fromRows([
          [1, 2],
          [3, 4, 5],
        ]),
        throwsArgumentError,
      );
    });

    test('identity 单位矩阵', () {
      final m = Matrix.identity(3);
      expect(m.at(0, 0), 1);
      expect(m.at(0, 1), 0);
      expect(m.at(1, 1), 1);
      expect(m.at(2, 2), 1);
    });
  });

  group('Matrix 加减乘', () {
    test('加法', () {
      final a = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      final b = Matrix.fromRows([
        [5, 6],
        [7, 8],
      ]);
      final c = a + b;
      expect(c.at(0, 0), 6);
      expect(c.at(1, 1), 12);
    });

    test('加法维度不匹配抛异常', () {
      final a = Matrix.fromRows([
        [1, 2]
      ]);
      final b = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      expect(() => a + b, throwsArgumentError);
    });

    test('减法', () {
      final a = Matrix.fromRows([
        [5, 6],
        [7, 8],
      ]);
      final b = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      final c = a - b;
      expect(c.at(0, 0), 4);
      expect(c.at(1, 1), 4);
    });

    test('乘法 [[1,2],[3,4]] * [[5,6],[7,8]] = [[19,22],[43,50]]', () {
      final a = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      final b = Matrix.fromRows([
        [5, 6],
        [7, 8],
      ]);
      final c = a * b;
      expect(c.at(0, 0), 19);
      expect(c.at(0, 1), 22);
      expect(c.at(1, 0), 43);
      expect(c.at(1, 1), 50);
    });

    test('乘法维度不匹配抛异常', () {
      final a = Matrix.fromRows([
        [1, 2, 3]
      ]);
      final b = Matrix.fromRows([
        [1, 2]
      ]);
      expect(() => a * b, throwsArgumentError);
    });
  });

  group('Matrix 转置与行列式', () {
    test('转置 2x3 → 3x2', () {
      final m = Matrix.fromRows([
        [1, 2, 3],
        [4, 5, 6],
      ]);
      final t = m.transpose();
      expect(t.rows, 3);
      expect(t.cols, 2);
      expect(t.at(0, 0), 1);
      expect(t.at(0, 1), 4);
      expect(t.at(2, 1), 6);
    });

    test('行列式 2x2 = -2', () {
      final m = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      expect(m.determinant(), -2);
    });

    test('行列式 3x3', () {
      final m = Matrix.fromRows([
        [2, 1, 3],
        [1, 0, 2],
        [3, 4, 1],
      ]);
      // 2*(0*1-2*4) - 1*(1*1-2*3) + 3*(1*4-0*3) = 2*(-8) - 1*(-5) + 3*4 = -16+5+12 = 1
      expect(m.determinant(), closeTo(1, 1e-10));
    });

    test('行列式 1x1', () {
      final m = Matrix.fromRows([
        [7]
      ]);
      expect(m.determinant(), 7);
    });

    test('非方阵求行列式抛异常', () {
      final m = Matrix.fromRows([
        [1, 2, 3],
        [4, 5, 6],
      ]);
      expect(() => m.determinant(), throwsArgumentError);
    });

    test('4x4 求行列式抛异常', () {
      final m = Matrix.fromRows([
        [1, 2, 3, 4],
        [5, 6, 7, 8],
        [9, 10, 11, 12],
        [13, 14, 15, 16],
      ]);
      expect(() => m.determinant(), throwsArgumentError);
    });
  });

  group('Matrix 求逆', () {
    test('2x2 求逆', () {
      final m = Matrix.fromRows([
        [4, 7],
        [2, 6],
      ]);
      // det = 4*6 - 7*2 = 24-14 = 10
      // inverse = [[6/10, -7/10], [-2/10, 4/10]] = [[0.6, -0.7], [-0.2, 0.4]]
      final inv = m.inverse();
      expect(inv.at(0, 0), closeTo(0.6, 1e-10));
      expect(inv.at(0, 1), closeTo(-0.7, 1e-10));
      expect(inv.at(1, 0), closeTo(-0.2, 1e-10));
      expect(inv.at(1, 1), closeTo(0.4, 1e-10));
    });

    test('奇异矩阵求逆抛异常', () {
      final m = Matrix.fromRows([
        [1, 2],
        [2, 4],
      ]);
      expect(() => m.inverse(), throwsException);
    });

    test('3x3 求逆抛异常（暂不支持）', () {
      final m = Matrix.fromRows([
        [1, 2, 3],
        [0, 1, 4],
        [5, 6, 0],
      ]);
      expect(() => m.inverse(), throwsArgumentError);
    });
  });

  group('Matrix 相等与 toString', () {
    test('相等', () {
      final a = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      final b = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      expect(a == b, isTrue);
    });

    test('toString', () {
      final m = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      expect(m.toString(), '[[1,2],[3,4]]');
    });
  });
}
