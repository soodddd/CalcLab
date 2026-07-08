import 'ai_service.dart';
import '../statistics/data_cleaning.dart';
import '../statistics/descriptive.dart';
import '../statistics/outliers.dart';

/// 基于本地统计规则的 [AIService] 实现。
///
/// 不依赖任何云端 API：复用 [OutlierDetector] 与 [DataCleaning] 提供的
/// 统计学方法给出清洗建议与分布描述。
class LocalRuleEngine implements AIService {
  const LocalRuleEngine();

  @override
  CleaningSuggestion suggestCleaning(List<double> data) {
    if (data.isEmpty) {
      throw ArgumentError('data must not be empty');
    }
    // DescriptiveStats.compute throws ArgumentError on NaN/Infinity, which
    // we let propagate to callers (UI shows SnackBar).
    final stats = DescriptiveStats.compute(data);
    final detection = OutlierDetector.detectBy3Sigma(data);

    final mean = stats.mean;
    final std = stats.sampleStd;
    final lowerBound = mean - 3 * std;
    final upperBound = mean + 3 * std;

    final metadata = <String, dynamic>{
      'mean': mean,
      'std': std,
      'lowerBound': lowerBound,
      'upperBound': upperBound,
      'n': stats.n,
      'median': stats.median,
    };

    if (!detection.hasOutliers) {
      // Special-case zero-dispersion data so the explanation does not claim
      // a meaningful "μ±3σ" interval when σ == 0.
      final String noOutlierExplanation;
      if (std == 0) {
        noOutlierExplanation = '3σ 检测未识别到离群点。注意：样本标准差 σ=0，'
            '所有数据点均等于 μ=${_fmt(mean)}，无离散度可言，3σ 区间退化为单点。'
            '在数据量充足且存在测量波动前，离群点检测不具备统计意义。';
      } else {
        noOutlierExplanation = '3σ 检测未识别到离群点。所有数据点均位于 '
            'μ±3σ（μ=${_fmt(mean)}，σ=${_fmt(std)}）的预期范围内，'
            '在近似正态分布假设下属于正常波动，无需清洗。';
      }
      return CleaningSuggestion(
        outlierIndices: const <int>[],
        outlierValues: const <double>[],
        recommendedMethod: 'none',
        summary: '数据正常：未检测到离群点（n=${stats.n}）。',
        explanation: noOutlierExplanation,
        cleanedData: List<double>.from(data),
        metadata: metadata,
      );
    }

    final cleaning = DataCleaning.removeOutliers3Sigma(data);

    final valuesStr = detection.values.map(_fmt).join(', ');
    final summary = '检测到 ${detection.indices.length} 个离群点'
        '（值：[$valuesStr]），建议用 3σ 准则剔除。';

    final explanation = '3σ 准则原理：在数据近似服从正态分布 N(μ, σ²) 的假设下，'
        '约 99.7% 的样本会落在 μ±3σ 区间内，区间外的数据出现概率不足 0.3%，'
        '通常被视为异常值。\n'
        '检测结果：基于稳健中位数与 MAD 估计的 3σ 检测识别到 '
        '${detection.indices.length} 个离群点。'
        '原始均值 μ=${_fmt(mean)}，样本标准差 σ=${_fmt(std)}，'
        '对应 μ±3σ 阈值范围为 [${_fmt(lowerBound)}, ${_fmt(upperBound)}]。\n'
        '操作建议：剔除上述离群点后剩余 ${cleaning.cleanedData.length} 个数据点'
        '（原 ${stats.n} 个），可在此基础上重新计算统计量。';

    return CleaningSuggestion(
      outlierIndices: List<int>.from(detection.indices),
      outlierValues: List<double>.from(detection.values),
      recommendedMethod: '3sigma',
      summary: summary,
      explanation: explanation,
      cleanedData: cleaning.cleanedData,
      metadata: metadata,
    );
  }

  @override
  String describeDistribution(List<double> data) {
    if (data.isEmpty) {
      throw ArgumentError('data must not be empty');
    }
    final stats = DescriptiveStats.compute(data);
    final range = stats.max - stats.min;
    return '数据均值 ${_fmt(stats.mean)}，标准差 ${_fmt(stats.sampleStd)}，'
        '范围 [${_fmt(stats.min)}, ${_fmt(stats.max)}]'
        '（极差 ${_fmt(range)}），中位数 ${_fmt(stats.median)}，'
        'n=${stats.n}。';
  }

  static String _fmt(double v) => v.toStringAsFixed(4);
}
