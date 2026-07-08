import 'dart:convert';

import '../storage/history_model.dart';

/// 协作分享服务（本地实现）。
///
/// 提供历史记录的编码/解码与文本格式化能力，支持"链接或图片形式分享"。
///
/// 设计取舍：不引入 `share_plus` 等新依赖，通过 Clipboard（剪贴板）+
/// 分享码（base64 JSON）+ ImageExporter（已有图片导出）实现协作共享。
///
/// 分享码格式：UTF-8 JSON → base64 编码字符串。
class ShareService {
  ShareService._();

  /// 分享码前缀，用于在剪贴板/文本中识别 CalcLab 分享码。
  static const String codePrefix = 'CALCLAB:';

  /// 将历史记录列表编码为分享码（base64 JSON 字符串）。
  ///
  /// 空列表返回带前缀的空数组编码。
  static String encodeShareCode(List<HistoryEntry> entries) {
    final json = jsonEncode(entries.map((e) => e.toJson()).toList());
    final bytes = utf8.encode(json);
    final base64Str = base64.encode(bytes);
    return '$codePrefix$base64Str';
  }

  /// 将分享码解码为历史记录列表。
  ///
  /// [code] 可包含或不包含 [codePrefix] 前缀。
  /// 非法码抛 [FormatException]。
  static List<HistoryEntry> decodeShareCode(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('分享码为空');
    }
    // 移除前缀（若存在）
    final raw = trimmed.startsWith(codePrefix)
        ? trimmed.substring(codePrefix.length)
        : trimmed;

    // base64 解码
    List<int> bytes;
    try {
      bytes = base64.decode(raw);
    } catch (e) {
      throw FormatException('分享码 base64 解码失败：$e');
    }

    // UTF-8 → JSON
    String jsonStr;
    try {
      jsonStr = utf8.decode(bytes);
    } catch (e) {
      throw FormatException('分享码 UTF-8 解码失败：$e');
    }

    // JSON 解析
    dynamic decoded;
    try {
      decoded = jsonDecode(jsonStr);
    } catch (e) {
      throw FormatException('分享码 JSON 解析失败：$e');
    }

    if (decoded is! List) {
      throw FormatException('分享码格式错误：期望 JSON 数组');
    }

    final result = <HistoryEntry>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('分享码格式错误：数组元素非 JSON 对象');
      }
      try {
        result.add(HistoryEntry.fromJson(item));
      } catch (e) {
        throw FormatException('分享码记录解析失败：$e');
      }
    }
    return result;
  }

  /// 将单条历史记录格式化为可读中文文本。
  static String formatEntryAsText(HistoryEntry entry) {
    final buf = StringBuffer();
    buf.writeln('时间：${entry.timestamp.toIso8601String()}');
    buf.writeln('类型：${_typeName(entry.type)}');
    buf.writeln('表达式：${entry.expression}');
    buf.writeln('结果：${entry.result}');
    if (entry.note != null && entry.note!.isNotEmpty) {
      buf.writeln('注释：${entry.note}');
    }
    return buf.toString().trimRight();
  }

  /// 将多条历史记录格式化为可读文本（含表头与序号）。
  static String formatEntriesAsText(List<HistoryEntry> entries) {
    if (entries.isEmpty) {
      return '（无历史记录）';
    }
    final buf = StringBuffer();
    buf.writeln('CalcLab 历史记录（共 ${entries.length} 条）');
    buf.writeln('生成时间：${DateTime.now().toIso8601String()}');
    buf.writeln('──────────────────────────────');
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      buf.writeln('【记录 ${i + 1}】');
      buf.writeln(formatEntryAsText(entry));
      buf.writeln('──────────────────────────────');
    }
    return buf.toString().trimRight();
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
}
