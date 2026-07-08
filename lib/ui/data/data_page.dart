import 'package:flutter/material.dart';

import '../../core/ai/ai_service.dart';
import '../../core/statistics/significant_figures.dart';
import '../../core/statistics/uncertainty.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';

/// 数据清洗页面：数据输入与 AI 清洗建议、不确定度传递、有效数字设置。
class DataPage extends StatefulWidget {
  const DataPage({super.key});

  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  final _aiService = createDefaultAIService();
  final _store = HistoryStore();

  // 区块 1：数据输入与 AI 清洗建议
  final _dataInputController = TextEditingController();
  List<double> _parsedData = const <double>[];
  CleaningSuggestion? _suggestion;

  /// 应用清洗前的原始数据快照，用于撤销。null 表示没有可撤销的清洗。
  List<double>? _preCleaningData;
  String? _preCleaningText;

  // 区块 2：不确定度传递
  String _uncertOperation = 'add';
  final _xValueController = TextEditingController();
  final _xUncertController = TextEditingController();
  final _yValueController = TextEditingController();
  final _yUncertController = TextEditingController();
  final _exponentController = TextEditingController();
  String _uncertResult = '';

  // 区块 3：有效数字设置
  int _sigfigs = 6;
  final _sigfigInputController = TextEditingController();
  final _sigfigController = TextEditingController(text: '6');
  String _sigfigResult = '';

  @override
  void dispose() {
    _dataInputController.dispose();
    _xValueController.dispose();
    _xUncertController.dispose();
    _yValueController.dispose();
    _yUncertController.dispose();
    _exponentController.dispose();
    _sigfigInputController.dispose();
    _sigfigController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  // 解析数据：跳过空行，非数字行累计显示警告
  void _parseData() {
    final lines = _dataInputController.text.split(RegExp(r'[\r\n]+'));
    final data = <double>[];
    final invalid = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final value = double.tryParse(trimmed);
      if (value == null) {
        invalid.add(trimmed);
      } else if (value.isNaN || value.isInfinite) {
        // 拒绝 NaN/Infinity：它们会让后续统计（均值、方差等）静默失效。
        invalid.add(trimmed);
      } else {
        data.add(value);
      }
    }
    setState(() {
      _parsedData = data;
      _suggestion = null;
      // 解析新数据时清除撤销栈
      _preCleaningData = null;
      _preCleaningText = null;
    });
    if (invalid.isNotEmpty) {
      final preview = invalid.take(5).join(', ');
      final suffix = invalid.length > 5 ? ' …' : '';
      _showSnackBar('已跳过 ${invalid.length} 行无效内容：$preview$suffix',
          isError: true);
    } else if (data.isEmpty) {
      _showSnackBar('未输入有效数据', isError: true);
    } else {
      _showSnackBar('已解析 ${data.length} 个数据点');
    }
  }

  // 调用 AI 服务给出清洗建议
  void _suggestCleaning() {
    if (_parsedData.isEmpty) {
      _showSnackBar('请先解析数据', isError: true);
      return;
    }
    try {
      final suggestion = _aiService.suggestCleaning(_parsedData);
      setState(() {
        _suggestion = suggestion;
      });
    } catch (e) {
      _showSnackBar('生成建议失败：$e', isError: true);
    }
  }

  // 应用清洗：把 cleanedData 显示到输入区与结果区
  void _applyCleaning() {
    final s = _suggestion;
    if (s == null) return;
    // 保存应用前的快照，便于撤销
    final previousText = _dataInputController.text;
    final previousData = List<double>.from(_parsedData);
    setState(() {
      _preCleaningData = previousData;
      _preCleaningText = previousText;
      _parsedData = List<double>.from(s.cleanedData);
      _dataInputController.text = s.cleanedData.join('\n');
    });
    _showSnackBar('已应用清洗，剩余 ${_parsedData.length} 个数据点');
  }

  // 撤销最近一次清洗
  void _undoCleaning() {
    final data = _preCleaningData;
    final text = _preCleaningText;
    if (data == null || text == null) {
      _showSnackBar('没有可撤销的清洗', isError: true);
      return;
    }
    setState(() {
      _parsedData = data;
      _dataInputController.text = text;
      _preCleaningData = null;
      _preCleaningText = null;
    });
    _showSnackBar('已撤销清洗，恢复 ${_parsedData.length} 个数据点');
  }

  // 保存到历史
  Future<void> _saveToHistory() async {
    final s = _suggestion;
    if (s == null) {
      _showSnackBar('没有可保存的建议', isError: true);
      return;
    }
    // 原始数据量 = 清洗后数量 + 离群点数量；这一定义不依赖 _parsedData
    // 当前是否已被 _applyCleaning 替换，因此不会出现重复计数。
    final original = s.cleanedData.length + s.outlierIndices.length;
    final expression = '数据清洗 (${s.recommendedMethod}) '
        'n=$original → ${s.cleanedData.length}';
    try {
      await _store.add(HistoryEntry.create(
        type: HistoryEntryType.cleaning,
        expression: expression,
        result: s.summary,
      ));
      _showSnackBar('已保存到历史');
    } catch (e) {
      _showSnackBar('保存失败：$e', isError: true);
    }
  }

  // 不确定度计算
  void _computeUncertainty() {
    final xVal = double.tryParse(_xValueController.text.trim());
    final xUnc = double.tryParse(_xUncertController.text.trim());
    if (xVal == null || xUnc == null) {
      _showSnackBar('请输入有效的 x 值与不确定度', isError: true);
      return;
    }
    if (xVal.isNaN || xVal.isInfinite) {
      _showSnackBar('x 值不能是 NaN 或 Infinity', isError: true);
      return;
    }
    if (xUnc < 0) {
      _showSnackBar('x 不确定度不能为负', isError: true);
      return;
    }

    try {
      late Uncertainty result;
      late String expr;
      switch (_uncertOperation) {
        case 'add':
          {
            final y = _parseY();
            if (y == null) return;
            result = UncertaintyPropagation.add([Uncertainty(xVal, xUnc), y]);
            expr = 'z = x + y';
          }
        case 'subtract':
          {
            final y = _parseY();
            if (y == null) return;
            // 减法等价于加上 -y，不确定度保持不变
            result = UncertaintyPropagation.add([
              Uncertainty(xVal, xUnc),
              Uncertainty(-y.value, y.uncertainty),
            ]);
            expr = 'z = x - y';
          }
        case 'multiply':
          {
            final y = _parseY();
            if (y == null) return;
            result = UncertaintyPropagation.multiply([
              Uncertainty(xVal, xUnc),
              y,
            ]);
            expr = 'z = x * y';
          }
        case 'divide':
          {
            final y = _parseY();
            if (y == null) return;
            if (y.value == 0) {
              _showSnackBar('y 不能为 0', isError: true);
              return;
            }
            // z = x / y = x * y^-1
            final yInv = UncertaintyPropagation.power(y, -1);
            result = UncertaintyPropagation.multiply(
                [Uncertainty(xVal, xUnc), yInv]);
            expr = 'z = x / y';
          }
        case 'power':
          {
            final n = double.tryParse(_exponentController.text.trim());
            if (n == null) {
              _showSnackBar('请输入有效的指数 n', isError: true);
              return;
            }
            if (n.isNaN || n.isInfinite) {
              _showSnackBar('指数 n 不能是 NaN 或 Infinity', isError: true);
              return;
            }
            if (xVal == 0) {
              if (n <= 0) {
                _showSnackBar('底数 x=0 时指数 n 必须为正数', isError: true);
                return;
              }
            } else if (xVal < 0 && n != n.truncateToDouble()) {
              // 负底数 + 非整数指数没有实数结果，提前给出友好提示。
              _showSnackBar('负底数与非整数指数没有实数结果', isError: true);
              return;
            }
            result = UncertaintyPropagation.power(
                Uncertainty(xVal, xUnc), n);
            expr = 'z = x^n';
          }
        default:
          _showSnackBar('未知操作', isError: true);
          return;
      }
      setState(() {
        _uncertResult = '$expr: ${result.toString()}';
      });
    } catch (e) {
      _showSnackBar('计算失败：$e', isError: true);
    }
  }

  // 解析 y 值与不确定度；失败返回 null 并显示 SnackBar
  Uncertainty? _parseY() {
    final yVal = double.tryParse(_yValueController.text.trim());
    final yUnc = double.tryParse(_yUncertController.text.trim());
    if (yVal == null || yUnc == null) {
      _showSnackBar('请输入有效的 y 值与不确定度', isError: true);
      return null;
    }
    if (yUnc < 0) {
      _showSnackBar('y 不确定度不能为负', isError: true);
      return null;
    }
    return Uncertainty(yVal, yUnc);
  }

  // 有效数字截断
  void _applySigfigs() {
    final value = double.tryParse(_sigfigInputController.text.trim());
    if (value == null) {
      _showSnackBar('请输入有效数字', isError: true);
      return;
    }
    try {
      final formatted = SignificantFigures.format(value, _sigfigs);
      setState(() {
        _sigfigResult = formatted;
      });
    } catch (e) {
      _showSnackBar('格式化失败：$e', isError: true);
    }
  }

  void _updateSigfigs(int value) {
    if (value < 1 || value > 15) {
      _showSnackBar('请输入 1-15 之间的整数', isError: true);
      _sigfigController.text = '$_sigfigs';
      return;
    }
    setState(() {
      _sigfigs = value;
      _sigfigController.text = '$value';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCleaningCard(),
            const SizedBox(height: 16),
            _buildUncertaintyCard(),
            const SizedBox(height: 16),
            _buildSigfigCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildCleaningCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('数据输入与 AI 清洗建议',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _dataInputController,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: '每行输入一个数据点',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  onPressed: _parseData,
                  child: const Text('解析数据'),
                ),
                ElevatedButton(
                  onPressed: _suggestCleaning,
                  child: const Text('AI 清洗建议'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_parsedData.isEmpty
                ? '已解析数据点：0 个'
                : '已解析数据点：${_parsedData.length} 个'
                    '（${_parsedData.take(8).join(", ")}'
                    '${_parsedData.length > 8 ? " …" : ""}）'),
            if (_suggestion != null) ...[
              const SizedBox(height: 12),
              _buildSuggestionPanel(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionPanel() {
    final s = _suggestion!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.summary,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  )),
          const SizedBox(height: 8),
          Text(s.explanation),
          if (s.outlierValues.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('离群点（${s.outlierValues.length} 个）：',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(s.outlierValues
                .asMap()
                .entries
                .map((e) =>
                    '  [索引 ${s.outlierIndices[e.key]}] = ${e.value}')
                .join('\n')),
          ],
          const SizedBox(height: 8),
          Text('清洗后剩余：${s.cleanedData.length} 个数据点'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: _applyCleaning,
                child: const Text('应用清洗'),
              ),
              ElevatedButton(
                onPressed: _preCleaningData == null ? null : _undoCleaning,
                child: const Text('撤销清洗'),
              ),
              ElevatedButton(
                onPressed: _saveToHistory,
                child: const Text('保存到历史'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUncertaintyCard() {
    final isPower = _uncertOperation == 'power';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('不确定度传递',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButton<String>(
              value: _uncertOperation,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: 'add', child: Text('z = x + y')),
                DropdownMenuItem(value: 'subtract', child: Text('z = x - y')),
                DropdownMenuItem(value: 'multiply', child: Text('z = x * y')),
                DropdownMenuItem(value: 'divide', child: Text('z = x / y')),
                DropdownMenuItem(value: 'power', child: Text('z = x^n')),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _uncertOperation = v;
                    _uncertResult = '';
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _xValueController,
                    decoration: const InputDecoration(
                      labelText: 'x 值',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _xUncertController,
                    decoration: const InputDecoration(
                      labelText: 'x 不确定度',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isPower)
              TextField(
                controller: _exponentController,
                decoration: const InputDecoration(
                  labelText: '指数 n',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _yValueController,
                      decoration: const InputDecoration(
                        labelText: 'y 值',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _yUncertController,
                      decoration: const InputDecoration(
                        labelText: 'y 不确定度',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _computeUncertainty,
              child: const Text('计算'),
            ),
            if (_uncertResult.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_uncertResult,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSigfigCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('有效数字设置',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text('位数：$_sigfigs'),
                ),
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 15,
                    divisions: 14,
                    value: _sigfigs.toDouble(),
                    label: '$_sigfigs',
                    onChanged: (v) => _updateSigfigs(v.round()),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: _sigfigController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onSubmitted: (v) =>
                        _updateSigfigs(int.tryParse(v.trim()) ?? 0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sigfigInputController,
              decoration: const InputDecoration(
                labelText: '输入数字',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _applySigfigs,
              child: const Text('截断'),
            ),
            if (_sigfigResult.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('结果：$_sigfigResult',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      )),
            ],
          ],
        ),
      ),
    );
  }
}
