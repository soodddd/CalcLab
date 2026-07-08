import 'package:calclab/core/report/report_generator.dart';
import 'package:calclab/core/storage/history_model.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry({
  required HistoryEntryType type,
  required String expression,
  required String result,
  DateTime? timestamp,
  String? note,
}) {
  return HistoryEntry(
    id: HistoryEntry.generateId(),
    type: type,
    expression: expression,
    result: result,
    timestamp: timestamp ?? DateTime(2026, 7, 6, 10, 0, 0),
    note: note,
  );
}

void main() {
  group('ReportGenerator', () {
    test('空列表返回空字符串', () {
      expect(ReportGenerator.generate([]), isEmpty);
    });

    test('包含 4 节标题', () {
      final entries = [
        _entry(type: HistoryEntryType.calculation, expression: '2+3', result: '5'),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains(r'\section{实验目的}'));
      expect(report, contains(r'\section{数据处理过程}'));
      expect(report, contains(r'\section{结果与误差分析}'));
      expect(report, contains(r'\section{结论}'));
    });

    test('数据处理过程按时间顺序列出', () {
      final entries = [
        _entry(
          type: HistoryEntryType.calculation,
          expression: '2+3',
          result: '5',
          timestamp: DateTime(2026, 7, 6, 10, 1, 0),
        ),
        _entry(
          type: HistoryEntryType.statistics,
          expression: 'mean([1,2,3])',
          result: '2.0',
          timestamp: DateTime(2026, 7, 6, 10, 0, 0),
        ),
      ];
      final report = ReportGenerator.generate(entries);
      // 统计记录应排在前面（时间更早）
      final statIdx = report.indexOf('mean');
      final calcIdx = report.indexOf('2+3');
      expect(statIdx, lessThan(calcIdx));
    });

    test('统计记录触发 A 类不确定度说明', () {
      final entries = [
        _entry(type: HistoryEntryType.statistics, expression: 'std', result: '0.5'),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains('统计处理共 1 次'));
      expect(report, contains('A 类不确定度'));
    });

    test('清洗记录触发 3σ 说明', () {
      final entries = [
        _entry(type: HistoryEntryType.cleaning, expression: '3σ', result: '剔除1个'),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains('数据清洗共 1 次'));
      expect(report, contains('3'));
      expect(report, contains('sigma'));
    });

    test('回归记录触发 R² 说明', () {
      final entries = [
        _entry(type: HistoryEntryType.regression, expression: 'fit', result: 'R²=0.95'),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains('线性回归共 1 次'));
      expect(report, contains('R^2'));
    });

    test('LaTeX 特殊字符转义', () {
      final entries = [
        _entry(
          type: HistoryEntryType.calculation,
          expression: '50%_test#a&b',
          result: '\$x{1}',
        ),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains(r'\%'));
      expect(report, contains(r'\_'));
      expect(report, contains(r'\#'));
      expect(report, contains(r'\&'));
      expect(report, contains(r'\$'));
      expect(report, contains(r'\{'));
      expect(report, contains(r'\}'));
    });

    test('注释字段被包含', () {
      final entries = [
        _entry(
          type: HistoryEntryType.calculation,
          expression: '2+3',
          result: '5',
          note: '实验3-数据处理',
        ),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains('实验3-数据处理'));
    });

    test('混合类型记录', () {
      final entries = [
        _entry(type: HistoryEntryType.calculation, expression: 'sin(30)', result: '0.5'),
        _entry(type: HistoryEntryType.statistics, expression: 'mean', result: '2.5'),
        _entry(type: HistoryEntryType.cleaning, expression: 'grubbs', result: '剔除1'),
        _entry(type: HistoryEntryType.regression, expression: 'fit', result: 'y=2x'),
      ];
      final report = ReportGenerator.generate(entries);
      expect(report, contains('基础计算'));
      expect(report, contains('统计处理'));
      expect(report, contains('数据清洗'));
      expect(report, contains('线性回归'));
    });
  });
}
