import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/export/csv_exporter.dart';
import '../../core/export/image_exporter.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';
import '../report/report_dialog.dart';
import '../share/share_dialog.dart';

/// 历史记录页面
///
/// 按日期分组展示历史记录，支持编辑注释、删除单条、清空全部以及导出 PDF。
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final HistoryStore _store = HistoryStore();
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey _boundaryKey = GlobalKey();

  /// 按日期分组的展平缓存，仅在 _refresh 时重建。
  /// 避免 build 方法每次重绘时都遍历整个分组。
  List<_FlatEntry> _flatCache = const <_FlatEntry>[];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final grouped = await _store.getGroupedByDate();
    // 在 setState 之外构建 flat 缓存，build 方法只读取缓存。
    final flat = <_FlatEntry>[];
    grouped.forEach((date, entries) {
      flat.add(_FlatEntry.header(date));
      for (final e in entries) {
        flat.add(_FlatEntry.item(e));
      }
    });
    setState(() {
      _flatCache = flat;
    });
  }

  /// 清空全部历史记录（带确认对话框）。
  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空历史记录'),
        content: const Text('确定要清空全部历史记录吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _store.clear();
      await _refresh();
    }
  }

  /// 导出全部历史记录为 PDF。
  Future<void> _exportPdf() async {
    List<HistoryEntry> entries;
    try {
      entries = await _store.getAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('读取历史失败：$e')),
      );
      return;
    }
    if (entries.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂无历史记录可导出')),
      );
      return;
    }

    try {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (ctx) => [
            pw.Header(level: 0, text: 'CalcLab 历史记录'),
            ...entries.map(
              (e) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${e.timestamp} | ${e.type.name}',
                    style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                  pw.Text(
                    e.expression,
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text('结果: ${e.result}'),
                  if (e.note != null && e.note!.isNotEmpty)
                    pw.Text(
                      '注释: ${e.note}',
                      style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
                    ),
                  pw.SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(onLayout: (format) => doc.save());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出 PDF 失败：$e')),
      );
    }
  }

  /// 导出当前列表为图片（通过 RepaintBoundary 截图后以 PDF 共享）。
  Future<void> _exportImage() async {
    if (_flatCache.where((e) => !e.isHeader).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂无历史记录可导出')),
      );
      return;
    }
    await ImageExporter.shareWidget(context, _boundaryKey);
  }

  /// 导出全部历史记录为 CSV 文件，保存到临时目录并提示路径。
  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    List<HistoryEntry> entries;
    try {
      entries = await _store.getAll();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('读取历史失败：$e')),
      );
      return;
    }
    if (entries.isEmpty) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('暂无历史记录可导出')),
      );
      return;
    }
    try {
      final csv = CsvExporter.export(entries);
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/calclab_history_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsString(csv);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('CSV 已保存到：${file.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('导出 CSV 失败：$e')),
      );
    }
  }

  /// 基于 全部历史记录 生成 AI 实验报告草稿对话框。
  Future<void> _generateReport() async {
    List<HistoryEntry> entries;
    try {
      entries = await _store.getAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('读取历史失败：$e')),
      );
      return;
    }
    if (entries.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂无历史记录可导出')),
      );
      return;
    }
    if (!mounted) return;
    await ReportDialog.show(context, entries);
  }

  /// 分享全部历史记录（弹出 ShareDialog）。
  Future<void> _shareAll() async {
    List<HistoryEntry> entries;
    try {
      entries = await _store.getAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('读取历史失败：$e')),
      );
      return;
    }
    if (entries.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂无历史记录可分享')),
      );
      return;
    }
    if (!mounted) return;
    await ShareDialog.show(context, entries);
  }

  /// 显示记录详情对话框，支持编辑注释与删除。
  Future<void> _showDetailDialog(HistoryEntry entry) async {
    _noteController.text = entry.note ?? '';
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('记录详情'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('表达式: ${entry.expression}'),
            Text('结果: ${entry.result}'),
            TextField(
              decoration: const InputDecoration(labelText: '注释'),
              controller: _noteController,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => navigator.pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              // await 持久化完成后再关闭对话框与刷新，避免 UI 竞态。
              try {
                await _store.update(
                    entry.copyWith(note: _noteController.text));
                navigator.pop();
                await _refresh();
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('保存失败：$e')),
                );
              }
            },
            child: const Text('保存'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _store.delete(entry.id);
                navigator.pop();
                await _refresh();
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('删除失败：$e')),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  /// 删除单条记录（带确认）。返回是否确认删除。
  /// 注意：被 Dismissible.confirmDismiss 调用时，删除操作在此方法内完成；
  /// 因此 Dismissible 不会再次执行删除，避免重复删除风险。
  Future<bool> _confirmDelete(HistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除记录'),
        content: const Text('确定要删除该条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await _store.delete(entry.id);
        await _refresh();
      } catch (e) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败：$e')),
        );
        return false;
      }
      return true;
    }
    return false;
  }

  /// 根据记录类型返回对应图标。
  IconData _iconForType(HistoryEntryType type) {
    switch (type) {
      case HistoryEntryType.calculation:
        return Icons.calculate;
      case HistoryEntryType.statistics:
        return Icons.analytics;
      case HistoryEntryType.cleaning:
        return Icons.cleaning_services;
      case HistoryEntryType.regression:
        return Icons.trending_up;
    }
  }

  /// 将时间戳格式化为 `HH:mm:ss`。
  String _formatTime(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  @override
  Widget build(BuildContext context) {
    // 使用 _refresh 中预先构建的 flat 缓存，避免每次重绘都遍历分组。
    final flat = _flatCache;

    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: '导出 PDF',
            onPressed: _exportPdf,
          ),
          IconButton(
            icon: const Icon(Icons.image),
            tooltip: '导出图片',
            onPressed: _exportImage,
          ),
          IconButton(
            icon: const Icon(Icons.table_view),
            tooltip: '导出 CSV',
            onPressed: _exportCsv,
          ),
          IconButton(
            icon: const Icon(Icons.description),
            tooltip: '生成报告',
            onPressed: _generateReport,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: '分享',
            onPressed: _shareAll,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: '清空',
            onPressed: _confirmClearAll,
          ),
        ],
      ),
      body: RepaintBoundary(
        key: _boundaryKey,
        child: flat.isEmpty
            ? const Center(child: Text('暂无历史记录'))
            : ListView.builder(
                itemCount: flat.length,
                itemBuilder: (context, index) {
                  final entry = flat[index];
                  if (entry.isHeader) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Text(
                        entry.date!,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    );
                  }
                  final item = entry.item!;
                  return Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    confirmDismiss: (_) async {
                      final ok = await _confirmDelete(item);
                      return ok;
                    },
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Icon(_iconForType(item.type)),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatTime(item.timestamp),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.expression,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text('结果: ${item.result}'),
                            if (item.note != null && item.note!.isNotEmpty)
                              Text(
                                item.note!,
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[600],
                                ),
                              ),
                          ],
                        ),
                        onTap: () => _showDetailDialog(item),
                        onLongPress: () => _confirmDelete(item),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// 用于将分组数据展平为单列表项的辅助类。
class _FlatEntry {
  final String? date;
  final HistoryEntry? item;

  const _FlatEntry._({this.date, this.item});

  factory _FlatEntry.header(String date) => _FlatEntry._(date: date);
  factory _FlatEntry.item(HistoryEntry item) => _FlatEntry._(item: item);

  bool get isHeader => date != null;
}
