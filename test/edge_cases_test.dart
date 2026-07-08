// 覆盖代码审查修复期间引入的边界用例测试。
// 这些用例针对修复的 bug：阶乘溢出、科学计数法、format(infinity)、
// 并发写入、损坏 JSON 恢复、NaN/Infinity 防御、负底数非整数指数等。

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calclab/core/calculator/expression_engine.dart';
import 'package:calclab/core/statistics/descriptive.dart';
import 'package:calclab/core/statistics/significant_figures.dart';
import 'package:calclab/core/statistics/uncertainty.dart';
import 'package:calclab/core/statistics/outliers.dart';
import 'package:calclab/core/statistics/regression.dart';
import 'package:calclab/core/statistics/histogram.dart';
import 'package:calclab/core/storage/history_model.dart';
import 'package:calclab/core/storage/history_store.dart';

void main() {
  const engine = ExpressionEngine();

  group('ExpressionEngine 边界用例', () {
    test('科学计数法 1e5 = 100000', () {
      expect(engine.evaluate('1e5'), closeTo(100000.0, 1e-6));
    });

    test('科学计数法 1.2e-3 = 0.0012', () {
      expect(engine.evaluate('1.2e-3'), closeTo(0.0012, 1e-9));
    });

    test('科学计数法大写 E 3E4 = 30000', () {
      expect(engine.evaluate('3E4'), closeTo(30000.0, 1e-6));
    });

    test('科学计数法带正号 2e+3 = 2000', () {
      expect(engine.evaluate('2e+3'), closeTo(2000.0, 1e-6));
    });

    test('− U+2212 减号被规范化为 -', () {
      expect(engine.evaluate('5\u22123'), closeTo(2.0, 1e-9));
    });

    test('-2^2 = -4（一元负号优先级低于幂运算）', () {
      expect(engine.evaluate('-2^2'), closeTo(-4.0, 1e-9));
    });

    test('2^3^2 = 512（右结合）', () {
      expect(engine.evaluate('2^3^2'), closeTo(512.0, 1e-9));
    });

    test('fact(170) 不溢出', () {
      // 170! ≈ 7.257e306，是 double 可表示的最大阶乘
      expect(engine.evaluate('fact(170)'), greaterThan(1e306));
    });

    test('fact(171) 抛出溢出异常', () {
      expect(
        () => engine.evaluate('fact(171)'),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('fact(1e20) 抛出异常而非死循环', () {
      expect(
        () => engine.evaluate('fact(1e20)'),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('asin(1.1) 抛出异常（参数越界）', () {
      expect(
        () => engine.evaluate('asin(1.1)'),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('acos(-1.1) 抛出异常（参数越界）', () {
      expect(
        () => engine.evaluate('acos(-1.1)'),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('exp(1000) 抛出溢出异常', () {
      expect(
        () => engine.evaluate('exp(1000)'),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('空表达式抛出异常', () {
      expect(
        () => engine.evaluate(''),
        throwsA(isA<ExpressionException>()),
      );
    });
  });

  group('SignificantFigures 边界用例', () {
    test('format(NaN) == "NaN"', () {
      expect(SignificantFigures.format(double.nan, 4), 'NaN');
    });

    test('format(Infinity) == "∞"', () {
      expect(SignificantFigures.format(double.infinity, 4), '∞');
    });

    test('format(-Infinity) == "-∞"', () {
      expect(SignificantFigures.format(double.negativeInfinity, 4), '-∞');
    });

    test('truncate(NaN) 仍为 NaN', () {
      expect(SignificantFigures.truncate(double.nan, 4).isNaN, isTrue);
    });

    test('count(NaN) == 0', () {
      expect(SignificantFigures.count(double.nan), 0);
    });

    test('count(Infinity) == 0', () {
      expect(SignificantFigures.count(double.infinity), 0);
    });

    test('count(0) == 1', () {
      expect(SignificantFigures.count(0), 1);
    });
  });

  group('DescriptiveStats NaN/Infinity 防御', () {
    test('含 NaN 的数据抛出 ArgumentError', () {
      expect(
        () => DescriptiveStats.compute([1.0, double.nan, 3.0]),
        throwsArgumentError,
      );
    });

    test('含 Infinity 的数据抛出 ArgumentError', () {
      expect(
        () => DescriptiveStats.compute([1.0, double.infinity, 3.0]),
        throwsArgumentError,
      );
    });

    test('超大数求和溢出抛出 ArgumentError', () {
      // 1e308 * 3 会溢出到 Infinity
      expect(
        () => DescriptiveStats.compute([1e308, 1e308, 1e308]),
        throwsArgumentError,
      );
    });
  });

  group('UncertaintyPropagation 边界用例', () {
    test('multiply 接受零值因子（返回 0）', () {
      final z = UncertaintyPropagation.multiply([
        Uncertainty(0, 0),
        Uncertainty(10, 0.1),
      ]);
      expect(z.value, 0);
      expect(z.uncertainty, 0);
    });

    test('power 处理 base=0 且 exponent>0', () {
      final z = UncertaintyPropagation.power(Uncertainty(0, 0), 3);
      expect(z.value, 0);
      expect(z.uncertainty, 0);
    });

    test('power 抛出 base=0 且 exponent<=0', () {
      expect(
        () => UncertaintyPropagation.power(Uncertainty(0, 0), 0),
        throwsArgumentError,
      );
      expect(
        () => UncertaintyPropagation.power(Uncertainty(0, 0), -1),
        throwsArgumentError,
      );
    });

    test('power 负底数非整数指数抛出异常', () {
      expect(
        () => UncertaintyPropagation.power(Uncertainty(-2, 0.1), 0.5),
        throwsArgumentError,
      );
    });

    test('power 负底数整数指数正常计算', () {
      final z = UncertaintyPropagation.power(Uncertainty(-2, 0.1), 3);
      expect(z.value, closeTo(-8, 1e-9));
    });
  });

  group('OutlierDetector Grubbs 边界用例', () {
    test('Grubbs n>100 使用温和外推（不返回 Infinity）', () {
      // 构造 101 个点，无离群点
      final data = List<double>.generate(101, (i) => i.toDouble());
      final result = OutlierDetector.detectByGrubbs(data);
      expect(result.indices, isEmpty);
      expect(result.explanation, isNotEmpty);
    });

    test('Grubbs alpha != 0.05 抛出 ArgumentError', () {
      expect(
        () => OutlierDetector.detectByGrubbs([1, 2, 3, 4, 100],
            alpha: 0.01),
        throwsArgumentError,
      );
    });
  });

  group('LinearRegression 边界用例', () {
    test('含 NaN 的 x 抛出异常', () {
      expect(
        () => LinearRegression.compute([1, double.nan, 3], [1, 2, 3]),
        throwsArgumentError,
      );
    });

    test('含 Infinity 的 y 抛出异常', () {
      expect(
        () => LinearRegression.compute([1, 2, 3], [1, double.infinity, 3]),
        throwsArgumentError,
      );
    });

    test('所有 x 相等（sxx=0）抛出异常', () {
      expect(
        () => LinearRegression.compute([5, 5, 5], [1, 2, 3]),
        throwsArgumentError,
      );
    });
  });

  group('Histogram 边界用例', () {
    test('过滤 NaN/Infinity 数据', () {
      final bins = Histogram.compute([1.0, double.nan, 2.0, double.infinity, 3.0], 3);
      // 仅 1.0、2.0、3.0 三点有效
      final total = bins.fold<int>(0, (a, b) => a + b.count);
      expect(total, 3);
    });

    test('全 NaN 数据返回空列表', () {
      final bins = Histogram.compute(
          [double.nan, double.nan, double.infinity], 3);
      expect(bins, isEmpty);
    });
  });

  group('HistoryStore 容错与并发', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('损坏 JSON 恢复为空列表', () async {
      // 直接写入损坏的 JSON 到 SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('calclab_history', '这不是合法 JSON {');
      final store = HistoryStore();
      final all = await store.getAll();
      expect(all, isEmpty);
    });

    test('JSON 数组中混有坏记录时跳过坏记录保留好记录', () async {
      final prefs = await SharedPreferences.getInstance();
      // 一个好记录 + 两个坏记录（非 Map 项：字符串和数字）+ 另一个好记录
      // fromJson 防御性解析会回退到默认值，因此只有非 Map 项会被 _readAll 跳过。
      final brokenJson = jsonEncode([
        {
          'id': 'good-1',
          'type': 'calculation',
          'expression': '1+1',
          'result': '2',
          'timestamp': '2026-07-06T10:00:00.000',
        },
        'i-am-not-a-map',
        42,
        {
          'id': 'good-2',
          'type': 'calculation',
          'expression': '2+2',
          'result': '4',
          'timestamp': '2026-07-06T12:00:00.000',
        },
      ]);
      await prefs.setString('calclab_history', brokenJson);

      final store = HistoryStore();
      final all = await store.getAll();
      expect(all.length, 2);
      expect(all.map((e) => e.id).toSet(), {'good-1', 'good-2'});
    });

    test('并发 add 不丢失记录（写入串行化）', () async {
      final store = HistoryStore();
      // 同时发起 50 个 add，最终应有 50 条
      final futures = List.generate(50, (i) {
        return store.add(HistoryEntry(
          id: 'concurrent-$i',
          type: HistoryEntryType.calculation,
          expression: '$i',
          result: '$i',
          timestamp: DateTime(2026, 7, 6, 10, 0, 0, i),
        ));
      });
      await Future.wait(futures);
      final all = await store.getAll();
      expect(all.length, 50);
    });

    test('记录数超过上限时自动剔除最旧记录', () async {
      final store = HistoryStore();
      // 写入 1005 条记录，上限 1000
      for (var i = 0; i < 1005; i++) {
        await store.add(HistoryEntry(
          id: 'r-$i',
          type: HistoryEntryType.calculation,
          expression: '$i',
          result: '$i',
          timestamp: DateTime(2026, 7, 1, 10, 0, 0, i),
        ));
      }
      final all = await store.getAll();
      expect(all.length, 1000);
      // 最旧的 5 条应被剔除
      expect(all.any((e) => e.id == 'r-0'), isFalse);
      expect(all.any((e) => e.id == 'r-4'), isFalse);
      expect(all.any((e) => e.id == 'r-5'), isTrue);
      expect(all.any((e) => e.id == 'r-1004'), isTrue);
    });
  });

  group('HistoryEntry ID 生成与容错', () {
    test('generateId 同毫秒不碰撞（单调计数器）', () {
      final ids = <String>{};
      for (var i = 0; i < 1000; i++) {
        ids.add(HistoryEntry.generateId());
      }
      expect(ids.length, 1000);
    });

    test('fromJson type 字段错误时回退到 calculation', () {
      final entry = HistoryEntry.fromJson({
        'id': 'x',
        'type': 'not_a_valid_type',
        'expression': '1+1',
        'result': '2',
        'timestamp': '2026-07-06T10:00:00.000',
      });
      expect(entry.type, HistoryEntryType.calculation);
    });

    test('fromJson timestamp 字段错误时回退到当前时间', () {
      final before = DateTime.now();
      final entry = HistoryEntry.fromJson({
        'id': 'x',
        'type': 'calculation',
        'expression': '1+1',
        'result': '2',
        'timestamp': 'invalid-timestamp',
      });
      final after = DateTime.now();
      expect(entry.timestamp.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
      expect(entry.timestamp.isBefore(after.add(const Duration(seconds: 1))), isTrue);
    });

    test('copyWith sentinel 模式：未传入字段保持原值', () {
      final original = HistoryEntry(
        id: 'x',
        type: HistoryEntryType.calculation,
        expression: '1+1',
        result: '2',
        timestamp: DateTime(2026, 7, 6),
        group: 'g1',
        note: 'n1',
      );
      final copy = original.copyWith(note: 'updated');
      expect(copy.group, 'g1'); // 未传入，保持原值
      expect(copy.note, 'updated');
    });

    test('copyWith sentinel 模式：可显式置 null', () {
      final original = HistoryEntry(
        id: 'x',
        type: HistoryEntryType.calculation,
        expression: '1+1',
        result: '2',
        timestamp: DateTime(2026, 7, 6),
        group: 'g1',
        note: 'n1',
      );
      final copy = original.copyWith(note: null);
      expect(copy.group, 'g1');
      expect(copy.note, isNull);
    });
  });
}
