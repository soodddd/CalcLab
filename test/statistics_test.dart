import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:calclab/core/statistics/descriptive.dart';
import 'package:calclab/core/statistics/uncertainty.dart';
import 'package:calclab/core/statistics/significant_figures.dart';
import 'package:calclab/core/statistics/outliers.dart';

void main() {
  group('DescriptiveStats', () {
    test('n is correct for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.n, 5);
    });

    test('sum is correct for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.sum, closeTo(15, 1e-9));
    });

    test('mean is 3 for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.mean, closeTo(3, 1e-9));
    });

    test('sample std ≈ 1.5811 for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.sampleStd, closeTo(1.5811, 1e-4));
    });

    test('type A uncertainty ≈ 0.7071 for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.typeAUncertainty, closeTo(0.7071, 1e-4));
    });

    test('population variance differs from sample variance', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      // sum of squared deviations = 10
      expect(s.populationVariance, closeTo(2.0, 1e-9)); // 10/5
      expect(s.variance, closeTo(2.5, 1e-9)); // 10/4
    });

    test('population std ≈ 1.4142 for [1,2,3,4,5]', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.populationStd, closeTo(1.4142, 1e-4));
    });

    test('min and max are correct', () {
      final s = DescriptiveStats.compute([3, 1, 4, 1, 5, 9, 2, 6]);
      expect(s.min, 1);
      expect(s.max, 9);
    });

    test('median for odd count [1,2,3,4,5] is 3', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4, 5]);
      expect(s.median, 3);
    });

    test('median for even count [1,2,3,4] is 2.5', () {
      final s = DescriptiveStats.compute([1, 2, 3, 4]);
      expect(s.median, closeTo(2.5, 1e-9));
    });

    test('empty data throws ArgumentError', () {
      expect(() => DescriptiveStats.compute([]), throwsArgumentError);
    });

    test('single element: sample std and type A are zero', () {
      final s = DescriptiveStats.compute([42]);
      expect(s.n, 1);
      expect(s.mean, 42);
      expect(s.sampleStd, 0);
      expect(s.typeAUncertainty, 0);
      expect(s.median, 42);
    });
  });

  group('UncertaintyPropagation', () {
    test('add: u(z) ≈ 0.2236 for x=10±0.1, y=5±0.2', () {
      final z = UncertaintyPropagation.add([
        Uncertainty(10, 0.1),
        Uncertainty(5, 0.2),
      ]);
      expect(z.value, closeTo(15, 1e-9));
      expect(z.uncertainty, closeTo(0.2236, 1e-4));
    });

    test('add: three terms combined', () {
      final z = UncertaintyPropagation.add([
        Uncertainty(10, 0.1),
        Uncertainty(5, 0.2),
        Uncertainty(2, 0.05),
      ]);
      expect(z.value, closeTo(17, 1e-9));
      expect(z.uncertainty, closeTo(sqrt(0.01 + 0.04 + 0.0025), 1e-9));
    });

    test('multiply: u(z) ≈ 2.0616 for x=10±0.1, y=5±0.2', () {
      final z = UncertaintyPropagation.multiply([
        Uncertainty(10, 0.1),
        Uncertainty(5, 0.2),
      ]);
      expect(z.value, closeTo(50, 1e-9));
      expect(z.uncertainty, closeTo(2.0616, 1e-4));
    });

    test('power: u(z) = 1.2 for x=2±0.1, z=x^3', () {
      final z = UncertaintyPropagation.power(Uncertainty(2, 0.1), 3);
      expect(z.value, closeTo(8, 1e-9));
      expect(z.uncertainty, closeTo(1.2, 1e-4));
    });

    test('power: negative exponent z = x^-1', () {
      final z = UncertaintyPropagation.power(Uncertainty(2, 0.1), -1);
      expect(z.value, closeTo(0.5, 1e-9));
      // u/z = |-1| * 0.1/2 = 0.05; u = 0.5 * 0.05 = 0.025
      expect(z.uncertainty, closeTo(0.025, 1e-4));
    });

    test('typeB uniform: 0.5/sqrt(3) ≈ 0.2887', () {
      final uB = UncertaintyPropagation.typeB(0.5);
      expect(uB, closeTo(0.2887, 1e-4));
    });

    test('typeB triangular: 0.5/sqrt(6) ≈ 0.2041', () {
      final uB = UncertaintyPropagation.typeB(0.5,
          distribution: Distribution.triangular);
      expect(uB, closeTo(0.2041, 1e-4));
    });

    test('combine: sqrt(uA² + uB²)', () {
      final combined = UncertaintyPropagation.combine(0.3, 0.4);
      expect(combined, closeTo(0.5, 1e-9));
    });
  });

  group('SignificantFigures', () {
    test('truncate(3.14159265, 4) ≈ 3.142', () {
      expect(SignificantFigures.truncate(3.14159265, 4), closeTo(3.142, 1e-4));
    });

    test('format(3.14159265, 4) == "3.142"', () {
      expect(SignificantFigures.format(3.14159265, 4), '3.142');
    });

    test('format(1234, 3) == "1230"', () {
      expect(SignificantFigures.format(1234, 3), '1230');
    });

    test('format(0.005678, 2) == "0.0057"', () {
      expect(SignificantFigures.format(0.005678, 2), '0.0057');
    });

    test('truncate(0.00123, 2) ≈ 0.0012', () {
      expect(SignificantFigures.truncate(0.00123, 2), closeTo(0.0012, 1e-4));
    });

    test('format handles negative numbers', () {
      expect(SignificantFigures.format(-3.14159265, 4), '-3.142');
    });

    test('count returns positive for non-zero value', () {
      expect(SignificantFigures.count(3.14159), greaterThanOrEqualTo(1));
    });

    test('count(1234) == 4', () {
      expect(SignificantFigures.count(1234), 4);
    });

    test('sigfigs < 1 throws ArgumentError', () {
      expect(() => SignificantFigures.format(1.0, 0), throwsArgumentError);
      expect(() => SignificantFigures.truncate(1.0, 0), throwsArgumentError);
    });
  });

  group('OutlierDetector', () {
    test('3σ detects 100 in [1,2,2,3,3,4,100]', () {
      final result = OutlierDetector.detectBy3Sigma([1, 2, 2, 3, 3, 4, 100]);
      expect(result.indices, isNotEmpty);
      expect(result.values, contains(100));
    });

    test('3σ explanation contains "3σ"', () {
      final result = OutlierDetector.detectBy3Sigma([1, 2, 2, 3, 3, 4, 100]);
      expect(result.explanation, isNotEmpty);
      expect(result.explanation, contains('3σ'));
    });

    test('3σ method name is "3σ"', () {
      final result = OutlierDetector.detectBy3Sigma([1, 2, 3, 4, 5]);
      expect(result.method, '3σ');
    });

    test('3σ no outlier for [1,2,3,4,5]', () {
      final result = OutlierDetector.detectBy3Sigma([1, 2, 3, 4, 5]);
      expect(result.indices, isEmpty);
      expect(result.hasOutliers, isFalse);
    });

    test('3σ handles single element (no outlier)', () {
      final result = OutlierDetector.detectBy3Sigma([42]);
      expect(result.indices, isEmpty);
    });

    test('Grubbs detects 100 in [1,2,2,3,3,4,100]', () {
      final result =
          OutlierDetector.detectByGrubbs([1, 2, 2, 3, 3, 4, 100]);
      expect(result.indices, isNotEmpty);
      expect(result.values, contains(100));
    });

    test('Grubbs no outlier for [1,2,3,4,5]', () {
      final result = OutlierDetector.detectByGrubbs([1, 2, 3, 4, 5]);
      // G = 2 / 1.5811 ≈ 1.2649 < 1.672 (critical for n=5)
      expect(result.indices, isEmpty);
    });

    test('Grubbs explanation mentions critical value and n', () {
      final result =
          OutlierDetector.detectByGrubbs([1, 2, 2, 3, 3, 4, 100]);
      expect(result.explanation, contains('临界值'));
      expect(result.explanation, contains('n=7'));
    });

    test('Grubbs returns empty for n < 3', () {
      final result = OutlierDetector.detectByGrubbs([1, 2]);
      expect(result.indices, isEmpty);
    });
  });
}
