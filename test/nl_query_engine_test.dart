import 'package:calclab/core/ai/nl_query_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NlQueryEngine', () {
    test('空查询返回 unknown', () {
      final result = NlQueryEngine.parse('');
      expect(result.operation, NlQueryOperation.unknown);
      expect(result.isSuccess, isFalse);
    });

    test('仅空格返回 unknown', () {
      final result = NlQueryEngine.parse('   ');
      expect(result.operation, NlQueryOperation.unknown);
    });

    // ── 统计查询 ────────────────────────────────────────

    test('标准差与 A 类不确定度查询', () {
      final result = NlQueryEngine.parse('1.2 1.3 1.4 1.5 的标准差与 A 类不确定度');
      expect(result.operation, NlQueryOperation.stats);
      expect(result.data, [1.2, 1.3, 1.4, 1.5]);
      final stats = result.result as Map<String, double>;
      expect(stats, contains('sampleStd'));
      expect(stats, contains('typeA'));
      expect(stats['sampleStd']!, greaterThan(0));
    });

    test('平均值查询（中文）', () {
      final result = NlQueryEngine.parse('1 2 3 4 5 的平均值');
      expect(result.operation, NlQueryOperation.stats);
      expect(result.data, [1, 2, 3, 4, 5]);
      final stats = result.result as Map<String, double>;
      expect(stats, contains('mean'));
      expect(stats['mean'], 3.0);
    });

    test('均值查询（mean 关键词）', () {
      final result = NlQueryEngine.parse('1 2 3 4 5 mean');
      expect(result.operation, NlQueryOperation.stats);
      final stats = result.result as Map<String, double>;
      expect(stats['mean'], 3.0);
    });

    test('中位数查询', () {
      final result = NlQueryEngine.parse('1 2 3 4 5 的中位数');
      expect(result.operation, NlQueryOperation.stats);
      final stats = result.result as Map<String, double>;
      expect(stats['median'], 3.0);
    });

    test('方差查询', () {
      final result = NlQueryEngine.parse('1 2 3 4 5 的方差');
      expect(result.operation, NlQueryOperation.stats);
      final stats = result.result as Map<String, double>;
      expect(stats, contains('variance'));
    });

    test('极差查询', () {
      final result = NlQueryEngine.parse('1 2 3 4 5 的极差');
      expect(result.operation, NlQueryOperation.stats);
      final stats = result.result as Map<String, double>;
      expect(stats['range'], 4.0); // 5-1=4
    });

    test('纯数字无关键词 → 默认统计', () {
      final result = NlQueryEngine.parse('1 2 3 4 5');
      expect(result.operation, NlQueryOperation.stats);
      final stats = result.result as Map<String, double>;
      expect(stats.length, greaterThanOrEqualTo(1));
    });

    test('单个数字不视为统计', () {
      // 单个数字 + 无关键词 → 不是统计，也不是表达式 → unknown
      final result = NlQueryEngine.parse('42');
      expect(result.operation, NlQueryOperation.unknown);
    });

    test('逗号分隔的数据', () {
      final result = NlQueryEngine.parse('1, 2, 3, 4, 5 的平均值');
      expect(result.operation, NlQueryOperation.stats);
      expect(result.data, [1, 2, 3, 4, 5]);
    });

    test('负数数据', () {
      final result = NlQueryEngine.parse('-1 -2 -3 的平均值');
      expect(result.operation, NlQueryOperation.stats);
      expect(result.data, [-1, -2, -3]);
      final stats = result.result as Map<String, double>;
      expect(stats['mean'], -2.0);
    });

    // ── 阶乘查询 ────────────────────────────────────────

    test('阶乘查询 5的阶乘', () {
      final result = NlQueryEngine.parse('5的阶乘');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.expression, 'fact(5)');
      expect(result.result, 120.0);
    });

    test('阶乘查询 5!', () {
      final result = NlQueryEngine.parse('5!');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.expression, 'fact(5)');
      expect(result.result, 120.0);
    });

    test('阶乘查询 0的阶乘', () {
      final result = NlQueryEngine.parse('0的阶乘');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.result, 1.0);
    });

    // ── 表达式查询 ──────────────────────────────────────

    test('表达式查询 sin(30)+cos(60)', () {
      final result = NlQueryEngine.parse('sin(30)+cos(60)');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.expression, 'sin(30)+cos(60)');
      expect(result.result, isA<double>());
    });

    test('表达式查询 sqrt(2)', () {
      final result = NlQueryEngine.parse('sqrt(2)');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.expression, 'sqrt(2)');
      expect((result.result as double), closeTo(1.4142, 0.001));
    });

    test('表达式查询 含 π', () {
      final result = NlQueryEngine.parse('π');
      expect(result.operation, NlQueryOperation.calculate);
      expect((result.result as double), closeTo(3.14159, 0.001));
    });

    test('表达式查询 1+2+3', () {
      final result = NlQueryEngine.parse('1+2+3');
      expect(result.operation, NlQueryOperation.calculate);
      expect(result.result, 6.0);
    });

    // ── 无法识别 ────────────────────────────────────────

    test('无法识别 今天天气怎么样', () {
      final result = NlQueryEngine.parse('今天天气怎么样');
      expect(result.operation, NlQueryOperation.unknown);
      expect(result.isSuccess, isFalse);
      expect(result.explanation, contains('无法理解'));
    });

    test('无法识别 hello world', () {
      final result = NlQueryEngine.parse('hello world');
      expect(result.operation, NlQueryOperation.unknown);
    });

    // ── 边界情况 ────────────────────────────────────────

    test('含运算符的数据不被视为统计', () {
      // 1+2+3 含 + 号 → 视为表达式而非统计
      final result = NlQueryEngine.parse('1+2+3');
      expect(result.operation, NlQueryOperation.calculate);
    });

    test('解释文本非空', () {
      final result = NlQueryEngine.parse('1 2 3 的平均值');
      expect(result.explanation, isNotEmpty);
    });
  });
}
