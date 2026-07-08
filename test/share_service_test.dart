import 'dart:convert';

import 'package:calclab/core/share/share_service.dart';
import 'package:calclab/core/storage/history_model.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _entry({
  required String expression,
  required String result,
  HistoryEntryType type = HistoryEntryType.calculation,
  DateTime? timestamp,
  String? note,
  String id = 'test-id',
}) {
  return HistoryEntry(
    id: id,
    type: type,
    expression: expression,
    result: result,
    timestamp: timestamp ?? DateTime(2026, 7, 6, 10, 0, 0),
    note: note,
  );
}

/// 构造一个非 JSON 数组的分享码（编码一个 JSON 字符串），用于测试非法格式。
String _encodeNonArrayShareCode() {
  final json = jsonEncode('hello'); // 一个 JSON 字符串，非数组
  final base64Str = base64.encode(utf8.encode(json));
  return '${ShareService.codePrefix}$base64Str';
}

void main() {
  group('ShareService', () {
    group('encodeShareCode / decodeShareCode', () {
      test('编码与解码往返（3 条记录）', () {
        final entries = [
          _entry(
            id: 'id1',
            expression: '1+2',
            result: '3',
            type: HistoryEntryType.calculation,
            timestamp: DateTime(2026, 7, 6, 10, 0, 0),
          ),
          _entry(
            id: 'id2',
            expression: '1 2 3 4 5',
            result: 'mean=3.0',
            type: HistoryEntryType.statistics,
            timestamp: DateTime(2026, 7, 6, 11, 0, 0),
            note: 'test note',
          ),
          _entry(
            id: 'id3',
            expression: 'sin(30)',
            result: '0.5',
            type: HistoryEntryType.calculation,
            timestamp: DateTime(2026, 7, 6, 12, 30, 45),
          ),
        ];
        final code = ShareService.encodeShareCode(entries);
        expect(code, startsWith(ShareService.codePrefix));

        final decoded = ShareService.decodeShareCode(code);
        expect(decoded.length, 3);
        expect(decoded[0].id, 'id1');
        expect(decoded[0].expression, '1+2');
        expect(decoded[0].result, '3');
        expect(decoded[0].type, HistoryEntryType.calculation);
        expect(decoded[1].type, HistoryEntryType.statistics);
        expect(decoded[1].note, 'test note');
        expect(decoded[2].timestamp, DateTime(2026, 7, 6, 12, 30, 45));
      });

      test('空列表编码解码往返', () {
        final code = ShareService.encodeShareCode([]);
        expect(code, isNotEmpty);
        final decoded = ShareService.decodeShareCode(code);
        expect(decoded, isEmpty);
      });

      test('单条记录编码解码往返', () {
        final entries = [
          _entry(expression: '2+3', result: '5'),
        ];
        final code = ShareService.encodeShareCode(entries);
        final decoded = ShareService.decodeShareCode(code);
        expect(decoded.length, 1);
        expect(decoded[0].expression, '2+3');
      });

      test('解码不带前缀的分享码', () {
        final entries = [_entry(expression: '1', result: '1')];
        final code = ShareService.encodeShareCode(entries);
        final rawCode = code.substring(ShareService.codePrefix.length);
        final decoded = ShareService.decodeShareCode(rawCode);
        expect(decoded.length, 1);
      });

      test('非法分享码抛 FormatException', () {
        expect(
          () => ShareService.decodeShareCode('not-a-valid-code'),
          throwsA(isA<FormatException>()),
        );
      });

      test('空字符串抛 FormatException', () {
        expect(
          () => ShareService.decodeShareCode(''),
          throwsA(isA<FormatException>()),
        );
      });

      test('仅空格抛 FormatException', () {
        expect(
          () => ShareService.decodeShareCode('   '),
          throwsA(isA<FormatException>()),
        );
      });

      test('解码非 JSON 数组抛 FormatException', () {
        final nonArrayCode = _encodeNonArrayShareCode();
        expect(
          () => ShareService.decodeShareCode(nonArrayCode),
          throwsA(isA<FormatException>()),
        );
      });
    });

    group('formatEntryAsText', () {
      test('包含时间戳、类型、表达式、结果', () {
        final entry = _entry(
          expression: '2+3',
          result: '5',
          type: HistoryEntryType.calculation,
          timestamp: DateTime(2026, 7, 6, 10, 0, 0),
        );
        final text = ShareService.formatEntryAsText(entry);
        expect(text, contains('2026-07-06'));
        expect(text, contains('计算'));
        expect(text, contains('2+3'));
        expect(text, contains('5'));
      });

      test('包含注释', () {
        final entry = _entry(
          expression: '1',
          result: '1',
          note: '测试注释',
        );
        final text = ShareService.formatEntryAsText(entry);
        expect(text, contains('注释：测试注释'));
      });

      test('无注释时不输出注释行', () {
        final entry = _entry(expression: '1', result: '1', note: null);
        final text = ShareService.formatEntryAsText(entry);
        expect(text.contains('注释'), isFalse);
      });

      test('统计类型名正确', () {
        final entry = _entry(
          expression: '1 2 3',
          result: 'mean=2',
          type: HistoryEntryType.statistics,
        );
        final text = ShareService.formatEntryAsText(entry);
        expect(text, contains('统计'));
      });

      test('清洗类型名正确', () {
        final entry = _entry(
          expression: '1 2 3',
          result: 'removed 1',
          type: HistoryEntryType.cleaning,
        );
        final text = ShareService.formatEntryAsText(entry);
        expect(text, contains('清洗'));
      });

      test('回归类型名正确', () {
        final entry = _entry(
          expression: 'regression',
          result: 'y=2x+1',
          type: HistoryEntryType.regression,
        );
        final text = ShareService.formatEntryAsText(entry);
        expect(text, contains('回归'));
      });
    });

    group('formatEntriesAsText', () {
      test('空列表返回提示文本', () {
        final text = ShareService.formatEntriesAsText([]);
        expect(text, contains('无历史记录'));
      });

      test('多条记录含表头与序号', () {
        final entries = [
          _entry(expression: '1', result: '1'),
          _entry(expression: '2', result: '2'),
          _entry(expression: '3', result: '3'),
        ];
        final text = ShareService.formatEntriesAsText(entries);
        expect(text, contains('共 3 条'));
        expect(text, contains('【记录 1】'));
        expect(text, contains('【记录 2】'));
        expect(text, contains('【记录 3】'));
      });

      test('单条记录', () {
        final entries = [_entry(expression: '1+1', result: '2')];
        final text = ShareService.formatEntriesAsText(entries);
        expect(text, contains('共 1 条'));
        expect(text, contains('1+1'));
      });
    });
  });
}
