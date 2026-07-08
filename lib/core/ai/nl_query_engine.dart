import '../calculator/expression_engine.dart';
import '../statistics/descriptive.dart';
import '../statistics/significant_figures.dart';

/// 自然语言查询的操作类型。
enum NlQueryOperation { stats, calculate, unknown }

/// 自然语言查询结果。
///
/// 由 [NlQueryEngine.parse] 返回，描述解析出的操作类型、表达式或数据、
/// 执行结果与说明文本。
class NlQueryResult {
  /// 操作类型。
  final NlQueryOperation operation;

  /// 解析出的表达式（仅 [NlQueryOperation.calculate] 时有效）。
  final String expression;

  /// 解析出的数据列表（仅 [NlQueryOperation.stats] 时有效）。
  final List<double> data;

  /// 执行结果。
  ///
  /// - [NlQueryOperation.stats]：`Map<String, double>`，键为统计量名（如
  ///   `mean`、`sampleStd`、`typeA`），值为对应数值。
  /// - [NlQueryOperation.calculate]：`double`，求值结果。
  /// - [NlQueryOperation.unknown]：null。
  final Object? result;

  /// 面向用户的说明文本。
  final String explanation;

  const NlQueryResult({
    required this.operation,
    required this.expression,
    required this.data,
    required this.result,
    required this.explanation,
  });

  /// 是否解析成功（非 unknown）。
  bool get isSuccess => operation != NlQueryOperation.unknown;
}

/// 自然语言查询引擎（本地实现）。
///
/// 将中文/英文自然语言查询解析为统计操作或表达式求值。
/// 完全本地实现（关键词 + 正则匹配），不依赖云端 NLP。
///
/// 支持的查询格式：
/// - 统计查询：`"1.2 1.3 1.4 的标准差与 A 类不确定度"`
/// - 表达式查询：`"sin(30) + cos(60)"`
/// - 阶乘查询：`"5 的阶乘"` 或 `"5!"`
/// - 无法识别：operation=unknown
class NlQueryEngine {
  NlQueryEngine._();

  /// 默认角度模式（弧度）。UI 层可自行切换。
  static const bool defaultAngleMode = false;

  /// 解析 [query] 并返回 [NlQueryResult]。
  static NlQueryResult parse(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const NlQueryResult(
        operation: NlQueryOperation.unknown,
        expression: '',
        data: <double>[],
        result: null,
        explanation: '查询为空。请输入表达式或"数据 + 统计关键词"格式的查询。',
      );
    }

    // 1. 尝试阶乘识别："<n>的阶乘" 或 "<n>!"
    final factorialResult = _tryFactorial(trimmed);
    if (factorialResult != null) return factorialResult;

    // 2. 尝试统计查询：提取数据 + 统计关键词
    final statsResult = _tryStats(trimmed);
    if (statsResult != null) return statsResult;

    // 3. 尝试表达式识别：含数学符号 → 交给 ExpressionEngine
    final calcResult = _tryCalculate(trimmed);
    if (calcResult != null) return calcResult;

    // 4. 无法识别
    return NlQueryResult(
      operation: NlQueryOperation.unknown,
      expression: '',
      data: const <double>[],
      result: null,
      explanation: '无法理解查询"$trimmed"。\n'
          '支持的格式：\n'
          '1. 表达式：sin(30)+cos(60)\n'
          '2. 阶乘：5的阶乘 或 5!\n'
          '3. 统计：1.2 1.3 1.4 的标准差与 A 类不确定度',
    );
  }

  // ── 阶乘识别 ──────────────────────────────────────────

  static NlQueryResult? _tryFactorial(String query) {
    // 模式 1："<n>的阶乘" 或 "<n> 的阶乘"
    final match1 = RegExp(r'^(\d+)\s*的阶乘$').firstMatch(query);
    if (match1 != null) {
      final n = int.parse(match1.group(1)!);
      return _buildFactorialResult(n, query);
    }
    // 模式 2："<n>!"（数字后直接跟 !）
    final match2 = RegExp(r'^(\d+)!$').firstMatch(query);
    if (match2 != null) {
      final n = int.parse(match2.group(1)!);
      return _buildFactorialResult(n, query);
    }
    return null;
  }

  static NlQueryResult _buildFactorialResult(int n, String query) {
    final expression = 'fact($n)';
    try {
      final engine = const ExpressionEngine();
      final value = engine.evaluate(expression);
      return NlQueryResult(
        operation: NlQueryOperation.calculate,
        expression: expression,
        data: const <double>[],
        result: value,
        explanation: '已将"$query"识别为阶乘运算 $expression。',
      );
    } catch (e) {
      return NlQueryResult(
        operation: NlQueryOperation.calculate,
        expression: expression,
        data: const <double>[],
        result: null,
        explanation: '阶乘运算失败：$e',
      );
    }
  }

  // ── 统计查询 ──────────────────────────────────────────

  /// 统计关键词 → 是否请求该统计量。
  static final Map<RegExp, String> _statsKeywords = {
    RegExp(r'平均值|均值|mean', caseSensitive: false): 'mean',
    RegExp(r'标准差|标准偏差|std|sampleStd', caseSensitive: false): 'sampleStd',
    RegExp(r'方差|variance', caseSensitive: false): 'variance',
    RegExp(r'中位数|median', caseSensitive: false): 'median',
    RegExp(r'A\s*类不确定度|typeA|不确定度', caseSensitive: false): 'typeA',
    RegExp(r'极差|range', caseSensitive: false): 'range',
    RegExp(r'总体标准差|populationStd', caseSensitive: false): 'populationStd',
    RegExp(r'求和|总和|sum', caseSensitive: false): 'sum',
  };

  static NlQueryResult? _tryStats(String query) {
    // 提取所有数字（支持负数、小数、科学计数法）
    final numberRegex = RegExp(r'-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?');
    final matches = numberRegex.allMatches(query);
    final data = <double>[];
    for (final m in matches) {
      final v = double.tryParse(m.group(0)!);
      if (v != null) data.add(v);
    }

    // 至少 2 个数字才视为统计数据
    if (data.length < 2) return null;

    // 检测是否包含统计关键词
    final requested = <String>{};
    for (final entry in _statsKeywords.entries) {
      if (entry.key.hasMatch(query)) {
        requested.add(entry.value);
      }
    }

    // 若无关键词但有多个数字，也视为默认统计（输出全部统计量）
    if (requested.isEmpty) {
      // 但要排除"纯表达式"场景，如 "1+2+3"（含运算符）
      // 若查询含运算符 + - * / ^ 或函数名，则不视为统计
      if (RegExp(r'[+\-*/^]').hasMatch(query) ||
          RegExp(r'sin|cos|tan|sqrt|log|ln|exp|abs|fact',
                  caseSensitive: false)
              .hasMatch(query)) {
        return null;
      }
    }

    try {
      final stats = DescriptiveStats.compute(data);
      final result = <String, double>{};

      // 若无特定关键词，输出全部统计量
      final keys = requested.isEmpty
          ? <String>['mean', 'sampleStd', 'variance', 'median', 'typeA', 'range']
          : requested.toList();

      for (final key in keys) {
        switch (key) {
          case 'mean':
            result['mean'] = stats.mean;
          case 'sampleStd':
            result['sampleStd'] = stats.sampleStd;
          case 'variance':
            result['variance'] = stats.variance;
          case 'median':
            result['median'] = stats.median;
          case 'typeA':
            result['typeA'] = stats.typeAUncertainty;
          case 'range':
            result['range'] = stats.max - stats.min;
          case 'populationStd':
            result['populationStd'] = stats.populationStd;
          case 'sum':
            result['sum'] = stats.sum;
        }
      }

      final dataStr = data.map((v) => SignificantFigures.format(v, 6)).join(', ');
      return NlQueryResult(
        operation: NlQueryOperation.stats,
        expression: '',
        data: data,
        result: result,
        explanation: '已识别 ${data.length} 个数据点：[$dataStr]，'
            '计算了 ${result.length} 个统计量。',
      );
    } catch (e) {
      return NlQueryResult(
        operation: NlQueryOperation.unknown,
        expression: '',
        data: data,
        result: null,
        explanation: '统计计算失败：$e',
      );
    }
  }

  // ── 表达式识别 ────────────────────────────────────────

  /// 判断是否为表达式并求值。
  static NlQueryResult? _tryCalculate(String query) {
    // 表达式特征：含数学运算符或函数名
    final hasMathOp = RegExp(r'[+\-*/^]').hasMatch(query);
    final hasFunc = RegExp(r'sin|cos|tan|sqrt|log|ln|exp|abs|fact|pi|π',
            caseSensitive: false)
        .hasMatch(query);
    final hasParen = query.contains('(') || query.contains(')');

    if (!hasMathOp && !hasFunc && !hasParen) return null;

    // ExpressionEngine 内部已处理 × ÷ − π 等符号替换，直接传入即可。
    // 此处仅移除多余空格作为规范化展示。
    final expr = query.replaceAll(' ', '');

    try {
      final engine = const ExpressionEngine();
      final value = engine.evaluate(expr);
      return NlQueryResult(
        operation: NlQueryOperation.calculate,
        expression: expr,
        data: const <double>[],
        result: value,
        explanation: '已识别为表达式 $expr 并求值。',
      );
    } catch (e) {
      // 表达式求值失败 → 视为无法识别
      return NlQueryResult(
        operation: NlQueryOperation.unknown,
        expression: expr,
        data: const <double>[],
        result: null,
        explanation: '表达式求值失败：$e',
      );
    }
  }
}
