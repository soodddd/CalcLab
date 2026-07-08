import '../calculator/latex_to_expression.dart';

/// 公式识别结果。
///
/// 由 [FormulaRecognizer.recognize] 返回，描述识别出的 LaTeX、转换后的
/// 计算器表达式、置信度（0.0-1.0）以及说明文本。
class FormulaRecognitionResult {
  /// 识别出的原始 LaTeX 字符串（已 trim）。
  final String latex;

  /// 转换后的计算器可执行表达式。
  ///
  /// 若转换失败（如 LaTeX 不支持），为空字符串。
  final String expression;

  /// 置信度，0.0-1.0。本地实现中成功转换为 1.0，失败为 0.0。
  final double confidence;

  /// 面向用户的说明文本（成功/失败原因）。
  final String explanation;

  const FormulaRecognitionResult({
    required this.latex,
    required this.expression,
    required this.confidence,
    required this.explanation,
  });

  /// 是否识别成功（confidence > 0 且 expression 非空）。
  bool get isSuccess => confidence > 0 && expression.isNotEmpty;
}

/// 公式识别抽象接口。
///
/// 不同实现可基于本地 LaTeX 解析或云端 OCR/大模型。
/// 默认实现见 [createDefaultRecognizer]，返回 [LocalFormulaRecognizer]。
abstract class FormulaRecognizer {
  /// 识别输入的 [input]（LaTeX 字符串）并返回结果。
  ///
  /// [input] 为空或仅空白时抛 [ArgumentError]。
  Future<FormulaRecognitionResult> recognize(String input);
}

/// 本地公式识别器。
///
/// 不依赖任何云端 API：通过 [LatexToExpression] 将 LaTeX 字符串转换为
/// 计算器表达式。这是"AI 公式识别 → 计算闭环"的本地兜底实现。
///
/// 云端实现可后续注入 [FormulaRecognizer] 接口，提供基于 OCR 的图像识别。
class LocalFormulaRecognizer implements FormulaRecognizer {
  const LocalFormulaRecognizer();

  /// 内置示例公式，供 UI 展示快捷选择。
  static const List<String> sampleFormulas = [
    r'\frac{1}{2}',
    r'\sqrt{2}',
    r'\pi',
    r'2^{10}',
    r'\frac{\sqrt{2}}{2}',
    r'\pi \times 2',
    r'\sqrt{1+2}',
    r'\frac{1}{2} + \frac{1}{3}',
  ];

  @override
  Future<FormulaRecognitionResult> recognize(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('input must not be empty');
    }
    try {
      final expression = LatexToExpression.convert(trimmed);
      return FormulaRecognitionResult(
        latex: trimmed,
        expression: expression,
        confidence: 1.0,
        explanation: '已通过本地 LaTeX 解析成功转换为表达式：$expression',
      );
    } on FormatException catch (e) {
      return FormulaRecognitionResult(
        latex: trimmed,
        expression: '',
        confidence: 0.0,
        explanation: 'LaTeX 解析失败：${e.message}\n'
            '当前本地实现支持：\\frac、\\sqrt、\\pi、^、\\times、\\cdot、\\div、'
            '\\left( \\right) 等。矩阵、积分、求和等复杂结构暂不支持。',
      );
    }
  }
}

/// 创建默认的 [FormulaRecognizer] 实例。
///
/// 当前返回 [LocalFormulaRecognizer]，无需网络访问与外部 API。
/// 后续可替换为云端实现。
FormulaRecognizer createDefaultRecognizer() => const LocalFormulaRecognizer();
