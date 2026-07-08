import '../storage/history_model.dart';

/// AI 实验报告草稿生成器（本地模板，不依赖云端 API）。
///
/// 基于历史记录生成本地 LaTeX 段落，包含 4 节：
/// 1. 实验目的
/// 2. 数据处理过程（按时间顺序列出每条记录）
/// 3. 结果与误差分析（识别统计/清洗/回归记录并归纳）
/// 4. 结论
class ReportGenerator {
  ReportGenerator._();

  /// 根据历史记录生成 LaTeX 报告字符串。
  ///
  /// 空列表返回空字符串。
  static String generate(List<HistoryEntry> entries) {
    if (entries.isEmpty) return '';

    // 按时间升序排序
    final sorted = List<HistoryEntry>.from(entries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final buf = StringBuffer();
    buf.writeln('% CalcLab 自动生成实验报告草稿');
    buf.writeln('% 生成时间：${DateTime.now().toIso8601String()}');
    buf.writeln();
    buf.writeln(r'\section{实验目的}');
    buf.writeln('使用 CalcLab 进行实验数据的处理与分析，'
        '包括计算、统计、清洗与回归等环节，'
        '并将处理过程与结果记录于本报告中。');
    buf.writeln();

    buf.writeln(r'\section{数据处理过程}');
    buf.writeln('按时间顺序，本实验共记录 ${sorted.length} 步操作：');
    buf.writeln(r'\begin{enumerate}');
    for (final e in sorted) {
      buf.writeln('  \\item \\textbf{${_typeName(e.type)}：}'
          '${_escape(e.expression)} \\\\ 结果：${_escape(e.result)}'
          '${e.note != null && e.note!.isNotEmpty ? '（注：${_escape(e.note!)}）' : ''}');
    }
    buf.writeln(r'\end{enumerate}');
    buf.writeln();

    buf.writeln(r'\section{结果与误差分析}');
    _writeAnalysisSection(buf, sorted);
    buf.writeln();

    buf.writeln(r'\section{结论}');
    buf.writeln('本次实验共完成 ${sorted.length} 步计算/处理，'
        '所有过程均已记录并可追溯。'
        '建议后续实验继续使用 CalcLab 进行数据处理，'
        '以便复用历史记录与误差分析方法。');
    buf.writeln();

    return buf.toString();
  }

  /// 根据历史记录类型归纳分析段落。
  static void _writeAnalysisSection(StringBuffer buf, List<HistoryEntry> sorted) {
    final calcCount = sorted
        .where((e) => e.type == HistoryEntryType.calculation)
        .length;
    final statCount = sorted
        .where((e) => e.type == HistoryEntryType.statistics)
        .length;
    final cleanCount = sorted
        .where((e) => e.type == HistoryEntryType.cleaning)
        .length;
    final regCount = sorted
        .where((e) => e.type == HistoryEntryType.regression)
        .length;

    if (calcCount > 0) {
      buf.writeln('本次实验共完成 $calcCount 次基础计算，'
          '涵盖表达式求值与常数/函数运算。');
    }
    if (statCount > 0) {
      buf.writeln('统计处理共 $statCount 次，'
          '包括均值、方差、标准差与 A 类不确定度计算。'
          'A 类不确定度来源于有限次测量的统计涨落，'
          '反映了测量结果的精密度。');
    }
    if (cleanCount > 0) {
      buf.writeln('数据清洗共 $cleanCount 次，'
          r'使用 3$\sigma$ 准则或格拉布斯准则剔除离群点，'
          '提高数据集的可靠性。'
          '剔除前应核对原始数据，避免误删有效测量值。');
    }
    if (regCount > 0) {
      buf.writeln('线性回归共 $regCount 次，'
          r'通过最小二乘法拟合得到斜率、截距与决定系数 $R^2$。'
          r'$R^2$ 越接近 1 表明线性关系越显著；'
          r'若 $R^2$ 偏低，应考虑非线性模型或检查数据质量。');
    }
    if (calcCount == 0 &&
        statCount == 0 &&
        cleanCount == 0 &&
        regCount == 0) {
      buf.writeln('暂无可归纳的统计/清洗/回归分析。');
    }
  }

  /// 历史记录类型的中文名。
  static String _typeName(HistoryEntryType type) {
    switch (type) {
      case HistoryEntryType.calculation:
        return '计算';
      case HistoryEntryType.statistics:
        return '统计';
      case HistoryEntryType.cleaning:
        return '清洗';
      case HistoryEntryType.regression:
        return '回归';
    }
  }

  /// LaTeX 特殊字符转义：%, &, _, #, $, {, }, ~, ^, \
  static String _escape(String input) {
    var result = input;
    // 反斜杠必须最先处理，避免后续转义被二次处理
    result = result.replaceAll(r'\', r'\textbackslash{}');
    result = result.replaceAll('%', r'\%');
    result = result.replaceAll('&', r'\&');
    result = result.replaceAll('_', r'\_');
    result = result.replaceAll('#', r'\#');
    result = result.replaceAll(r'$', r'\$');
    result = result.replaceAll('{', r'\{');
    result = result.replaceAll('}', r'\}');
    result = result.replaceAll('~', r'\textasciitilde{}');
    result = result.replaceAll('^', r'\textasciicircum{}');
    return result;
  }
}
