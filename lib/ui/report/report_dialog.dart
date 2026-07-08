import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/report/report_generator.dart';
import '../../core/storage/history_model.dart';

/// AI 实验报告草稿对话框。
///
/// 基于 [HistoryEntry] 列表调用 [ReportGenerator.generate] 生成本地 LaTeX
/// 草稿，并以等宽字体可滚动展示。用户可一键复制 LaTeX 到剪贴板。
class ReportDialog extends StatelessWidget {
  const ReportDialog({super.key, required this.entries});

  /// 用于生成报告的历史记录列表。
  final List<HistoryEntry> entries;

  /// 弹出报告对话框。
  static Future<void> show(BuildContext context, List<HistoryEntry> entries) {
    return showDialog<void>(
      context: context,
      builder: (_) => ReportDialog(entries: entries),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasEntries = entries.isNotEmpty;
    final latex = hasEntries ? ReportGenerator.generate(entries) : '';
    final maxHeight = MediaQuery.of(context).size.height * 0.6;

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题
            Text(
              'AI 实验报告草稿',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            // 内容区
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: hasEntries
                    ? SingleChildScrollView(
                        child: SelectableText(
                          latex,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontFamilyFallback: ['Courier'],
                            fontSize: 12,
                          ),
                        ),
                      )
                    : const SingleChildScrollView(
                        child: Text('暂无历史记录，无法生成报告'),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            // 底部按钮
            OverflowBar(
              alignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: hasEntries
                      ? () => _copyAndClose(context, latex)
                      : null,
                  child: const Text('复制全部'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('关闭'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 复制 LaTeX 到剪贴板，提示后关闭对话框。
  Future<void> _copyAndClose(BuildContext context, String latex) async {
    await Clipboard.setData(ClipboardData(text: latex));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制 LaTeX 到剪贴板')),
    );
    Navigator.of(context).pop();
  }
}
