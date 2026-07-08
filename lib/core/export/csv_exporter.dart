import '../storage/history_model.dart';

/// CSV 导出器。
///
/// 将 [HistoryEntry] 列表导出为 CSV 字符串。
/// 字段顺序：`timestamp,type,expression,result,note`。
/// timestamp 使用 ISO8601。含逗号、双引号、换行符的字段用双引号包裹并转义内部双引号。
class CsvExporter {
  CsvExporter._();

  /// CSV 表头
  static const header = 'timestamp,type,expression,result,note';

  /// 导出历史记录为 CSV 字符串。
  ///
  /// 空列表仅返回表头行。
  static String export(List<HistoryEntry> entries) {
    final buf = StringBuffer();
    buf.writeln(header);
    for (final e in entries) {
      final fields = [
        e.timestamp.toIso8601String(),
        e.type.name,
        e.expression,
        e.result,
        e.note ?? '',
      ];
      buf.writeln(fields.map(_escapeField).join(','));
    }
    return buf.toString();
  }

  /// 字段转义：若包含逗号、双引号、换行符，则用双引号包裹，内部双引号双写。
  static String _escapeField(String field) {
    if (field.contains(',') ||
        field.contains('"') ||
        field.contains('\n') ||
        field.contains('\r')) {
      final escaped = field.replaceAll('"', '""');
      return '"$escaped"';
    }
    return field;
  }
}
