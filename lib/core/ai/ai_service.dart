import 'local_rule_engine.dart';

/// AI 驱动的数据清洗建议结果。
///
/// 由 [AIService.suggestCleaning] 返回，描述检测到的离群点、推荐的处理方法、
/// 原理说明以及清洗后的数据。所有字段对调用方均为只读。
class CleaningSuggestion {
  /// 离群点在原始数据中的索引（0-based）。
  final List<int> outlierIndices;

  /// 离群点对应的数值，与 [outlierIndices] 一一对应。
  final List<double> outlierValues;

  /// 推荐使用的清洗方法，例如 `'3sigma'`、`'grubbs'` 或 `'none'`。
  final String recommendedMethod;

  /// 面向用户的简短总结。
  final String summary;

  /// 方法原理与检测细节的多段说明文本。
  final String explanation;

  /// 按建议剔除离群点后的数据，保持原始顺序。
  final List<double> cleanedData;

  /// 附加诊断信息，如 `mean`、`std`、`lowerBound`、`upperBound`。
  final Map<String, dynamic> metadata;

  const CleaningSuggestion({
    required this.outlierIndices,
    required this.outlierValues,
    required this.recommendedMethod,
    required this.summary,
    required this.explanation,
    required this.cleanedData,
    required this.metadata,
  });
}

/// AI 服务抽象接口。
///
/// 不同实现可以基于本地规则、统计模型或云端大模型给出数据清洗建议。
/// 默认实现见 [createDefaultAIService]，返回 [LocalRuleEngine]。
abstract class AIService {
  /// 根据输入数据 [data] 生成清洗建议。
  ///
  /// [data] 必须非空；实现可对最小样本量有额外要求。
  CleaningSuggestion suggestCleaning(List<double> data);

  /// 生成数据分布的简短文字描述。
  ///
  /// 默认实现可基于均值、标准差与极差给出近似描述。
  String describeDistribution(List<double> data);
}

/// 创建默认的 [AIService] 实例。
///
/// 当前返回基于统计规则的 [LocalRuleEngine]，无需网络访问与外部 API。
AIService createDefaultAIService() => LocalRuleEngine();
