import 'package:flutter/material.dart';

import '../../core/ai/nl_query_engine.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';
import '../../core/statistics/significant_figures.dart';

/// 自然语言查询页面
///
/// 支持用户以自然语言输入统计查询或数学表达式，自动解析并展示结果，
/// 可将结果保存到历史记录。
class NlQueryPage extends StatefulWidget {
  const NlQueryPage({super.key});

  @override
  State<NlQueryPage> createState() => _NlQueryPageState();
}

class _NlQueryPageState extends State<NlQueryPage> {
  final TextEditingController _inputController = TextEditingController();
  final HistoryStore _store = HistoryStore();
  NlQueryResult? _result;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  /// 操作类型的中文标签
  String _operationLabel(NlQueryOperation op) => switch (op) {
        NlQueryOperation.stats => '统计计算',
        NlQueryOperation.calculate => '表达式计算',
        NlQueryOperation.unknown => '无法识别',
      };

  /// 执行查询
  void _execute() {
    final query = _inputController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请输入查询')));
      return;
    }
    setState(() {
      _result = NlQueryEngine.parse(query);
    });
  }

  /// 填充示例查询并自动执行
  void _fillAndExecute(String query) {
    _inputController.text = query;
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    _execute();
  }

  /// 是否可以保存到历史
  bool _canSave() {
    final result = _result;
    return result != null && result.isSuccess && result.result != null;
  }

  /// 根据 NlQueryResult 构建待保存的 HistoryEntry
  HistoryEntry? _buildHistoryEntry(NlQueryResult result) {
    switch (result.operation) {
      case NlQueryOperation.stats:
        final dataStr =
            '[${result.data.map((v) => SignificantFigures.format(v, 6)).join(', ')}]';
        final resultMap = result.result as Map<String, double>;
        final resultStr = resultMap.entries
            .map((e) => '${e.key}: ${SignificantFigures.format(e.value, 6)}')
            .join(', ');
        return HistoryEntry.create(
          type: HistoryEntryType.statistics,
          expression: dataStr,
          result: resultStr,
        );
      case NlQueryOperation.calculate:
        return HistoryEntry.create(
          type: HistoryEntryType.calculation,
          expression: result.expression,
          result: SignificantFigures.format(result.result as double, 6),
        );
      case NlQueryOperation.unknown:
        return null;
    }
  }

  /// 保存到历史记录
  Future<void> _saveToHistory() async {
    final result = _result;
    if (result == null || !result.isSuccess || result.result == null) {
      return;
    }
    final entry = _buildHistoryEntry(result);
    if (entry == null) return;
    // 在 await 前捕获 messenger，避免 await 后 context 失效
    final messenger = ScaffoldMessenger.of(context);
    await _store.add(entry);
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('已保存到历史记录')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('自然语言查询')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _inputController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: '输入查询，如：1 2 3 4 5 的平均值',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: const Text('标准差与不确定度'),
                onPressed: () =>
                    _fillAndExecute('1.2 1.3 1.4 1.5 的标准差与 A 类不确定度'),
              ),
              ActionChip(
                label: const Text('平均值'),
                onPressed: () => _fillAndExecute('1 2 3 4 5 的平均值'),
              ),
              ActionChip(
                label: const Text('sin(30)+cos(60)'),
                onPressed: () => _fillAndExecute('sin(30)+cos(60)'),
              ),
              ActionChip(
                label: const Text('5的阶乘'),
                onPressed: () => _fillAndExecute('5的阶乘'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _execute,
            icon: const Icon(Icons.play_arrow),
            label: const Text('执行'),
          ),
          const SizedBox(height: 16),
          _buildParsedCard(),
          const SizedBox(height: 16),
          _buildResultCard(),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: _canSave() ? _saveToHistory : null,
            icon: const Icon(Icons.save),
            label: const Text('保存到历史'),
          ),
        ],
      ),
    );
  }

  /// 解析结果卡片
  Widget _buildParsedCard() {
    final result = _result;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '解析结果',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (result == null)
              const Text('尚未执行查询')
            else ...[
              Text('操作类型：${_operationLabel(result.operation)}'),
              if (result.operation == NlQueryOperation.stats)
                Text(
                  '数据：[${result.data.map((v) => SignificantFigures.format(v, 6)).join(', ')}]',
                )
              else if (result.operation == NlQueryOperation.calculate)
                Text('表达式：${result.expression}'),
              const SizedBox(height: 8),
              Text(result.explanation),
            ],
          ],
        ),
      ),
    );
  }

  /// 执行结果卡片
  Widget _buildResultCard() {
    final result = _result;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '执行结果',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._buildResultChildren(result),
          ],
        ),
      ),
    );
  }

  /// 执行结果卡片的子内容
  List<Widget> _buildResultChildren(NlQueryResult? result) {
    if (result == null || result.result == null) {
      return const <Widget>[Text('暂无执行结果')];
    }
    switch (result.operation) {
      case NlQueryOperation.stats:
        final map = result.result as Map<String, double>;
        return <Widget>[
          for (final e in map.entries)
            Text('${e.key}: ${SignificantFigures.format(e.value, 6)}'),
        ];
      case NlQueryOperation.calculate:
        return <Widget>[
          Text(SignificantFigures.format(result.result as double, 6)),
        ];
      case NlQueryOperation.unknown:
        return const <Widget>[Text('暂无执行结果')];
    }
  }
}
