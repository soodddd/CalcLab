import 'package:flutter_test/flutter_test.dart';

import 'package:calclab/core/ai/ai_service.dart';
import 'package:calclab/core/ai/local_rule_engine.dart';

void main() {
  group('LocalRuleEngine.suggestCleaning', () {
    const engine = LocalRuleEngine();

    test('正常数据 [1,2,3,4,5] 无离群点且推荐方法为 none', () {
      final s = engine.suggestCleaning([1, 2, 3, 4, 5]);
      expect(s.outlierIndices, isEmpty);
      expect(s.recommendedMethod, 'none');
    });

    test('含离群点 [1,2,2,3,3,4,100] 检出 100 且推荐 3sigma', () {
      final s = engine.suggestCleaning([1, 2, 2, 3, 3, 4, 100]);
      expect(s.outlierIndices, isNotEmpty);
      expect(s.outlierValues, contains(closeTo(100, 1e-9)));
      expect(s.recommendedMethod, '3sigma');
    });

    test('explanation 包含 3σ 字样', () {
      final s = engine.suggestCleaning([1, 2, 2, 3, 3, 4, 100]);
      expect(s.explanation, contains('3σ'));
    });

    test('cleanedData 长度 = 原数据长度 - 离群点数', () {
      const data = [1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 100.0];
      final s = engine.suggestCleaning(data);
      expect(
        s.cleanedData.length,
        data.length - s.outlierIndices.length,
      );
    });

    test('metadata 包含 mean 与 std 双精度字段', () {
      final s = engine.suggestCleaning([1, 2, 2, 3, 3, 4, 100]);
      expect(s.metadata, contains('mean'));
      expect(s.metadata, contains('std'));
      expect(s.metadata['mean'], isA<double>());
      expect(s.metadata['std'], isA<double>());
    });

    test('describeDistribution 返回非空字符串', () {
      final desc = engine.describeDistribution([1, 2, 3, 4, 5]);
      expect(desc, isA<String>());
      expect(desc.isNotEmpty, isTrue);
    });
  });

  group('createDefaultAIService', () {
    test('返回 LocalRuleEngine 实例', () {
      final svc = createDefaultAIService();
      expect(svc, isA<LocalRuleEngine>());
    });
  });
}
