import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/share/share_service.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';

/// 协作分享对话框。
///
/// 提供三种分享/导入方式：
/// 1. 文本分享：将历史记录格式化为可读文本并复制到剪贴板。
/// 2. 分享码：将历史记录编码为 base64 分享码并复制到剪贴板。
/// 3. 解码导入：粘贴他人分享码，预览后导入到本地历史。
class ShareDialog extends StatefulWidget {
  const ShareDialog({super.key, required this.entries});

  /// 待分享的历史记录列表。
  final List<HistoryEntry> entries;

  /// 弹出分享对话框。
  static Future<void> show(BuildContext context, List<HistoryEntry> entries) {
    return showDialog<void>(
      context: context,
      builder: (_) => ShareDialog(entries: entries),
    );
  }

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> {
  final TextEditingController _codeController = TextEditingController();
  final HistoryStore _store = HistoryStore();

  /// 解码后的历史记录列表。
  List<HistoryEntry> _decodedEntries = const [];

  /// 解码是否成功。
  bool _decodeSuccess = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    return Dialog(
      child: SizedBox(
        width: size.width * 0.9,
        height: size.height * 0.7,
        child: DefaultTabController(
          length: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 顶部标题行
                Row(
                  children: [
                    Expanded(
                      child: Text('协作分享', style: theme.textTheme.titleLarge),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                // Tab 栏
                const TabBar(
                  tabs: [
                    Tab(text: '文本'),
                    Tab(text: '分享码'),
                    Tab(text: '解码'),
                  ],
                ),
                const SizedBox(height: 12),
                // Tab 内容
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildTextTab(),
                      _buildCodeTab(),
                      _buildDecodeTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Tab 1：文本分享 ──────────────────────────────────────────────
  Widget _buildTextTab() {
    final hasEntries = widget.entries.isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: hasEntries
              ? SingleChildScrollView(
                  child: SelectableText(
                    ShareService.formatEntriesAsText(widget.entries),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                )
              : const Center(child: Text('暂无历史记录可分享')),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: hasEntries ? () => _copyText(context) : null,
          icon: const Icon(Icons.copy),
          label: const Text('复制全部'),
        ),
      ],
    );
  }

  // ── Tab 2：分享码 ────────────────────────────────────────────────
  Widget _buildCodeTab() {
    final hasEntries = widget.entries.isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: hasEntries
              ? SingleChildScrollView(
                  child: SelectableText(
                    ShareService.encodeShareCode(widget.entries),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                )
              : const Center(child: Text('暂无历史记录可分享')),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: hasEntries ? () => _copyCode(context) : null,
          icon: const Icon(Icons.copy),
          label: const Text('复制分享码'),
        ),
      ],
    );
  }

  // ── Tab 3：解码导入 ──────────────────────────────────────────────
  Widget _buildDecodeTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _codeController,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: '粘贴他人分享码，以 CALCLAB: 开头',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () => _decodePreview(context),
          child: const Text('解码预览'),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _decodeSuccess
              ? ListView.builder(
                  itemCount: _decodedEntries.length,
                  itemBuilder: (context, index) {
                    final entry = _decodedEntries[index];
                    return ListTile(
                      title: Text(entry.expression),
                      subtitle: Text(entry.result),
                    );
                  },
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: (_decodeSuccess && _decodedEntries.isNotEmpty)
              ? () => _import(context)
              : null,
          icon: const Icon(Icons.download),
          label: const Text('导入到我的历史'),
        ),
      ],
    );
  }

  // ── 操作方法 ─────────────────────────────────────────────────────

  /// 复制格式化文本到剪贴板。
  Future<void> _copyText(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(text: ShareService.formatEntriesAsText(widget.entries)),
    );
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('已复制到剪贴板')),
    );
  }

  /// 复制分享码到剪贴板。
  Future<void> _copyCode(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(text: ShareService.encodeShareCode(widget.entries)),
    );
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('分享码已复制')),
    );
  }

  /// 解码分享码并更新预览状态。
  void _decodePreview(BuildContext context) {
    try {
      final decoded = ShareService.decodeShareCode(_codeController.text);
      setState(() {
        _decodedEntries = decoded;
        _decodeSuccess = true;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('解码失败：$e')),
      );
    }
  }

  /// 将解码后的记录导入本地历史。
  Future<void> _import(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var count = 0;
    for (final entry in _decodedEntries) {
      // 为每条记录重新生成 id，保留原 type/expression/result。
      final newEntry = HistoryEntry.create(
        type: entry.type,
        expression: entry.expression,
        result: entry.result,
      );
      await _store.add(newEntry);
      count++;
    }
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text('已导入 $count 条记录')));
    navigator.pop();
  }
}
