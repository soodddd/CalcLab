import 'package:flutter_test/flutter_test.dart';

import 'package:calclab/core/statistics/regression.dart';
import 'package:calclab/core/statistics/data_cleaning.dart';
import 'package:calclab/core/statistics/histogram.dart';

void main() {
  group('LinearRegression', () {
    test('slope ≈ 0.6 for x=[1..5], y=[2,4,5,4,5]', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0, 4.0, 5.0],
        [2.0, 4.0, 5.0, 4.0, 5.0],
      );
      expect(r.slope, closeTo(0.6, 1e-4));
    });

    test('intercept ≈ 2.2 for x=[1..5], y=[2,4,5,4,5]', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0, 4.0, 5.0],
        [2.0, 4.0, 5.0, 4.0, 5.0],
      );
      expect(r.intercept, closeTo(2.2, 1e-4));
    });

    test('R² ≈ 0.6 for x=[1..5], y=[2,4,5,4,5]', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0, 4.0, 5.0],
        [2.0, 4.0, 5.0, 4.0, 5.0],
      );
      expect(r.rSquared, closeTo(0.6, 1e-4));
    });

    test('perfect fit x=[1,2,3], y=[2,4,6] → slope=2, intercept=0, R²=1', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0],
        [2.0, 4.0, 6.0],
      );
      expect(r.slope, closeTo(2.0, 1e-4));
      expect(r.intercept, closeTo(0.0, 1e-4));
      expect(r.rSquared, closeTo(1.0, 1e-4));
    });

    test('equation format "y = 0.6x + 2.2" for the standard case', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0, 4.0, 5.0],
        [2.0, 4.0, 5.0, 4.0, 5.0],
      );
      expect(r.equation, 'y = 0.6x + 2.2');
    });

    test('equation format "y = 2x" when intercept is zero', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0],
        [2.0, 4.0, 6.0],
      );
      expect(r.equation, 'y = 2x');
    });

    test('equation uses minus sign for negative intercept', () {
      // y = 2x - 1
      final r = LinearRegression.compute(
        [0.0, 1.0, 2.0],
        [-1.0, 1.0, 3.0],
      );
      expect(r.slope, closeTo(2.0, 1e-4));
      expect(r.intercept, closeTo(-1.0, 1e-4));
      expect(r.equation, 'y = 2x - 1');
    });

    test('residuals sum to ≈ 0', () {
      final r = LinearRegression.compute(
        [1.0, 2.0, 3.0, 4.0, 5.0],
        [2.0, 4.0, 5.0, 4.0, 5.0],
      );
      final sum = r.residuals.reduce((a, b) => a + b);
      expect(sum, closeTo(0.0, 1e-4));
    });

    test('fitted values equal slope*x + intercept', () {
      final x = [1.0, 2.0, 3.0, 4.0, 5.0];
      final y = [2.0, 4.0, 5.0, 4.0, 5.0];
      final r = LinearRegression.compute(x, y);
      for (var i = 0; i < x.length; i++) {
        expect(r.fitted[i], closeTo(r.slope * x[i] + r.intercept, 1e-4));
        expect(r.residuals[i], closeTo(y[i] - r.fitted[i], 1e-4));
      }
    });

    test('throws ArgumentError when x and y have different lengths', () {
      expect(
        () => LinearRegression.compute([1.0, 2.0, 3.0], [1.0, 2.0]),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when fewer than 2 points', () {
      expect(
        () => LinearRegression.compute([1.0], [2.0]),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError when all x values are identical', () {
      expect(
        () => LinearRegression.compute([3.0, 3.0, 3.0], [1.0, 2.0, 3.0]),
        throwsArgumentError,
      );
    });
  });

  group('DataCleaning.removeOutliers3Sigma', () {
    test('removes 100 from [1,2,2,3,3,4,100] → [1,2,2,3,3,4]', () {
      final result = DataCleaning.removeOutliers3Sigma(
        [1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 100.0],
      );
      expect(result.cleanedData, [1.0, 2.0, 2.0, 3.0, 3.0, 4.0]);
      expect(result.removedIndices, [6]);
      expect(result.method, '3sigma');
    });

    test('leaves normal data without outliers untouched', () {
      final data = [1.0, 2.0, 3.0, 4.0, 5.0];
      final result = DataCleaning.removeOutliers3Sigma(data);
      expect(result.cleanedData, data);
      expect(result.removedIndices, isEmpty);
    });

    test('returns empty removals for fewer than 3 points', () {
      final result = DataCleaning.removeOutliers3Sigma([1.0, 2.0]);
      expect(result.cleanedData, [1.0, 2.0]);
      expect(result.removedIndices, isEmpty);
    });
  });

  group('DataCleaning.removeOutliersGrubbs', () {
    test('removes 100 from [1,2,2,3,3,4,100] via Grubbs', () {
      final result = DataCleaning.removeOutliersGrubbs(
        [1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 100.0],
      );
      expect(result.cleanedData, [1.0, 2.0, 2.0, 3.0, 3.0, 4.0]);
      expect(result.removedIndices, [6]);
      expect(result.method, 'grubbs');
    });

    test('does not remove anything from clean data', () {
      final data = [1.0, 2.0, 3.0, 4.0, 5.0];
      final result = DataCleaning.removeOutliersGrubbs(data);
      expect(result.cleanedData, data);
      expect(result.removedIndices, isEmpty);
    });
  });

  group('DataCleaning.movingAverage', () {
    test('movingAverage([1,2,3,4,5], 3) == [2.0, 3.0, 4.0]', () {
      final result = DataCleaning.movingAverage([1.0, 2.0, 3.0, 4.0, 5.0], 3);
      expect(result, [2.0, 3.0, 4.0]);
    });

    test('movingAverage with window=1 returns the input unchanged', () {
      final result = DataCleaning.movingAverage([1.0, 2.0, 3.0], 1);
      expect(result, [1.0, 2.0, 3.0]);
    });

    test('movingAverage with window > data length returns empty list', () {
      final result = DataCleaning.movingAverage([1.0, 2.0], 5);
      expect(result, isEmpty);
    });

    test('movingAverage throws on non-positive window size', () {
      expect(() => DataCleaning.movingAverage([1.0, 2.0], 0),
          throwsArgumentError);
      expect(() => DataCleaning.movingAverage([1.0, 2.0], -1),
          throwsArgumentError);
    });
  });

  group('Histogram.compute', () {
    test('[1..10] with binCount=2 → two bins of 5 each', () {
      final data = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
      final bins = Histogram.compute(data, 2);
      expect(bins.length, 2);
      expect(bins[0].lower, closeTo(1.0, 1e-4));
      expect(bins[0].upper, closeTo(5.5, 1e-4));
      expect(bins[0].count, 5);
      expect(bins[1].lower, closeTo(5.5, 1e-4));
      expect(bins[1].upper, closeTo(10.0, 1e-4));
      expect(bins[1].count, 5);
    });

    test('frequencies sum to 1', () {
      final data = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
      final bins = Histogram.compute(data, 4);
      final sum = bins.map((b) => b.frequency).reduce((a, b) => a + b);
      expect(sum, closeTo(1.0, 1e-4));
    });

    test('throws ArgumentError for non-positive binCount', () {
      expect(() => Histogram.compute([1.0, 2.0], 0), throwsArgumentError);
    });

    test('returns empty list for empty data', () {
      expect(Histogram.compute([], 3), isEmpty);
    });
  });

  group('Histogram.computeAuto', () {
    test('100 data points → 8 bins (Sturges rule)', () {
      final data = List<double>.generate(100, (i) => i.toDouble());
      final bins = Histogram.computeAuto(data);
      expect(bins.length, 8);
    });

    test('total count across auto bins equals n', () {
      final data = List<double>.generate(50, (i) => i.toDouble());
      final bins = Histogram.computeAuto(data);
      final total = bins.map((b) => b.count).reduce((a, b) => a + b);
      expect(total, data.length);
    });
  });
}
