import 'package:calclab/core/export/csv_exporter.dart';
import 'package:calclab/core/storage/history_model.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry({
  required String expression,
  required String result,
  HistoryEntryType type = HistoryEntryType.calculation,
  DateTime? timestamp,
  String? note,
}) {
  return HistoryEntry(
    id: 'test-id',
    type: type,
    expression: expression,
    result: result,
    timestamp: timestamp ?? DateTime(2026, 7, 6, 10, 0, 0),
    note: note,
  );
}

void main() {
  group('CsvExporter', () {
    test('空列表仅返回表头', () {
      final csv = CsvExporter.export([]);
      expect(csv.trim(), CsvExporter.header);
    });

    test('表头正确', () {
      final csv = CsvExporter.export([]);
      expect(csv, contains('timestamp,type,expression,result,note'));
    });

    test('普通记录', () {
      final entries = [
        _entry(
          expression: '2+3',
          result: '5',
          timestamp: DateTime(2026, 7, 6, 10, 0, 0),
        ),
      ];
      final csv = CsvExporter.export(entries);
      final lines = csv.trim().split('\n');
      expect(lines.length, 2);
      expect(lines[0], 'timestamp,type,expression,result,note');
      expect(lines[1], contains('2026-07-06'));
      expect(lines[1], contains('calculation'));
      expect(lines[1], contains('2+3'));
      expect(lines[1], contains('5'));
    });

    test('多条记录', () {
      final entries = [
        _entry(expression: '1', result: '1'),
        _entry(expression: '2', result: '2'),
        _entry(expression: '3', result: '3'),
      ];
      final csv = CsvExporter.export(entries);
      final lines = csv.trim().split('\n');
      expect(lines.length, 4);
    });

    test('含逗号的字段用双引号包裹', () {
      final entries = [
        _entry(expression: 'a,b', result: '1'),
      ];
      final csv = CsvExporter.export(entries);
      expect(csv, contains('"a,b"'));
    });

    test('含双引号的字段转义为双写', () {
      final entries = [
        _entry(expression: 'say "hi"', result: '1'),
      ];
      final csv = CsvExporter.export(entries);
      expect(csv, contains('"say ""hi"""'));
    });

    test('含换行符的字段用双引号包裹', () {
      final entries = [
        _entry(expression: 'line1\nline2', result: '1'),
      ];
      final csv = CsvExporter.export(entries);
      // 由于字段含换行符，CSV 会用双引号包裹整个字段
      expect(csv, contains('"line1'));
      expect(csv, contains('line2"'));
    });

    test('note 字段为空时输出空字符串', () {
      final entries = [
        _entry(expression: '1', result: '1', note: null),
      ];
      final csv = CsvExporter.export(entries);
      final line = csv.trim().split('\n')[1];
      // 末尾应为 ",," 或 ",,"
      expect(line.endsWith(','), isTrue);
    });

    test('note 字段非空时被输出', () {
      final entries = [
        _entry(expression: '1', result: '1', note: 'test note'),
      ];
      final csv = CsvExporter.export(entries);
      expect(csv, contains('test note'));
    });

    test('类型字段使用 name', () {
      final entries = [
        _entry(
          expression: 'mean',
          result: '2.5',
          type: HistoryEntryType.statistics,
        ),
      ];
      final csv = CsvExporter.export(entries);
      expect(csv, contains(',statistics,'));
    });

    test('timestamp 使用 ISO8601', () {
      final entries = [
        _entry(
          expression: '1',
          result: '1',
          timestamp: DateTime(2026, 7, 6, 10, 30, 45),
        ),
      ];
      final csv = CsvExporter.export(entries);
      expect(csv, contains('2026-07-06T10:30:45'));
    });
  });
}
