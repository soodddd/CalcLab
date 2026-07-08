import 'package:flutter/material.dart';

import '../../core/calculator/expression_engine.dart';
import '../../core/statistics/descriptive.dart';
import '../../core/statistics/significant_figures.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';
import '../advanced/advanced_page.dart';
import '../ai/nl_query_page.dart';
import '../formula/formula_recognition_page.dart';
import '../share/share_dialog.dart';
import '../units/units_page.dart';
import 'display.dart';
import 'keypad.dart';

/// 计算器页面
///
/// 支持基础计算模式与统计模式两种切换。基础模式提供卡西欧风格的按键
/// 面板，统计模式可对一组数据进行描述性统计并保存到历史记录。
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

/// 计算器模式
enum _CalcMode { basic, statistics }

class _CalculatorPageState extends State<CalculatorPage> {
  final ExpressionEngine _engine = const ExpressionEngine();
  final HistoryStore _store = HistoryStore();

  _CalcMode _mode = _CalcMode.basic;

  /// 是否按角度模式计算三角函数（true=DEG，false=RAD，默认 RAD）
  bool _angleMode = false;

  // ── 基础模式状态 ──────────────────────────────────────────
  /// 表达式最大长度，避免超长输入拖慢解析与渲染。
  static const int _maxExpressionLength = 200;

  String _expression = '';
  String _result = '';
  bool _isError = false;

  // ── 统计模式状态 ──────────────────────────────────────────
  final TextEditingController _statsController = TextEditingController();
  DescriptiveStats? _stats;
  String _statsError = '';

  @override
  void dispose() {
    _statsController.dispose();
    super.dispose();
  }

  // ── 基础模式：按键处理 ────────────────────────────────────

  void _onKey(String key) {
    setState(() {
      switch (key) {
        case 'AC':
          _expression = '';
          _result = '';
          _isError = false;
        case 'DEL':
          if (_isError) {
            // Clear error state on DEL so user can start fresh.
            _expression = '';
            _result = '';
            _isError = false;
          } else if (_expression.isNotEmpty) {
            _expression = _expression.substring(0, _expression.length - 1);
          }
        case '=':
          _onEquals();
        default:
          // On any digit/operator key after an error, reset state so the new
          // input does not append to the failed expression.
          if (_isError) {
            _expression = '';
            _result = '';
            _isError = false;
          }
          if (_expression.length >= _maxExpressionLength) {
            _result = '已达表达式长度上限（$_maxExpressionLength 字符）';
            _isError = true;
            return;
          }
          _expression += key;
      }
    });
  }

  /// 计算当前表达式并保存到历史
  Future<void> _onEquals() async {
    if (_expression.isEmpty) return;
    try {
      final v = _engine.evaluate(_expression, angleMode: _angleMode);
      final formatted = SignificantFigures.format(v, 6);
      setState(() {
        _result = '= $formatted';
        _isError = false;
      });
      try {
        await _store.add(HistoryEntry.create(
          type: HistoryEntryType.calculation,
          expression: _expression,
          result: formatted,
        ));
      } catch (e) {
        // Persistence failure should not block the UI; surface a SnackBar.
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存历史失败: $e')),
        );
      }
    } catch (e) {
      // Strip any "SomeException: " or "SomeError: " prefix for clean display.
      final msg = e.toString().replaceFirst(RegExp(r'^[A-Za-z]+(?:Exception|Error):\s*'), '');
      setState(() {
        _result = '错误: $msg';
        _isError = true;
      });
    }
  }

  // ── 统计模式 ──────────────────────────────────────────────

  /// 解析多行输入并计算描述性统计
  void _computeStats() {
    final text = _statsController.text;
    final tokens = text.split(RegExp(r'[\s,;]+'))
      ..removeWhere((s) => s.isEmpty);
    final data = <double>[];
    for (final tok in tokens) {
      final v = double.tryParse(tok);
      if (v == null) {
        setState(() {
          _statsError = '无法解析: "$tok"';
          _stats = null;
        });
        return;
      }
      data.add(v);
    }
    if (data.isEmpty) {
      setState(() {
        _statsError = '请输入至少一个数据';
        _stats = null;
      });
      return;
    }
    try {
      final stats = DescriptiveStats.compute(data);
      setState(() {
        _stats = stats;
        _statsError = '';
      });
    } catch (e) {
      setState(() {
        _statsError = '错误: $e';
        _stats = null;
      });
    }
  }

  /// 把统计结果保存到历史记录
  Future<void> _saveStats() async {
    final stats = _stats;
    if (stats == null) return;
    final expr =
        _statsController.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final result = 'n=${stats.n}, mean=${_fmt(stats.mean)}, '
        'sampleStd=${_fmt(stats.sampleStd)}, '
        'typeA=${_fmt(stats.typeAUncertainty)}';
    await _store.add(HistoryEntry.create(
      type: HistoryEntryType.statistics,
      expression: expr,
      result: result,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已保存到历史记录')),
    );
  }

  String _fmt(double v) => SignificantFigures.format(v, 6);

  // ── UI 构建 ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CalcLab'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: '更多功能',
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'units',
                child: Row(
                  children: [
                    Icon(Icons.straighten),
                    SizedBox(width: 12),
                    Text('单位换算'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'advanced',
                child: Row(
                  children: [
                    Icon(Icons.functions),
                    SizedBox(width: 12),
                    Text('高级计算'),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'formula',
                child: Row(
                  children: [
                    Icon(Icons.camera_alt),
                    SizedBox(width: 12),
                    Text('公式识别'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'nl',
                child: Row(
                  children: [
                    Icon(Icons.record_voice_over),
                    SizedBox(width: 12),
                    Text('自然语言'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.share),
                    SizedBox(width: 12),
                    Text('协作分享'),
                  ],
                ),
              ),
            ],
            onSelected: _onMenuSelected,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _mode == _CalcMode.basic
                  ? _buildBasicBody()
                  : _buildStatsBody(),
            ),
          ],
        ),
      ),
    );
  }

  /// 处理 AppBar 菜单跳转
  Future<void> _onMenuSelected(String value) async {
    switch (value) {
      case 'units':
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const UnitsPage()));
      case 'advanced':
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AdvancedPage()));
      case 'formula':
        final expression = await Navigator.of(context).push<String>(
          MaterialPageRoute(builder: (_) => const FormulaRecognitionPage()),
        );
        if (expression != null && expression.isNotEmpty && mounted) {
          setState(() {
            _expression = expression;
            _result = '';
            _isError = false;
          });
        }
      case 'nl':
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const NlQueryPage()));
      case 'share':
        final entries = await _store.getAll();
        if (!mounted) return;
        await ShareDialog.show(context, entries);
    }
  }

  /// 顶部模式切换 + 角度/弧度切换
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<_CalcMode>(
              segments: const [
                ButtonSegment(
                  value: _CalcMode.basic,
                  label: Text('基础'),
                  icon: Icon(Icons.calculate),
                ),
                ButtonSegment(
                  value: _CalcMode.statistics,
                  label: Text('统计'),
                  icon: Icon(Icons.analytics),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() {
                _mode = s.first;
                // 切换模式时清理统计模式残留状态，避免错误信息或陈旧结果
                // 在基础模式界面被误展示。
                _statsError = '';
                _stats = null;
              }),
            ),
          ),
          const SizedBox(width: 8),
          // 角度/弧度切换仅对基础模式中的三角函数有意义，统计模式下隐藏。
          if (_mode == _CalcMode.basic) _buildAngleToggle(),
        ],
      ),
    );
  }

  /// 右上角角度/弧度切换
  Widget _buildAngleToggle() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _angleMode ? 'DEG' : 'RAD',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        Switch(
          value: _angleMode,
          onChanged: (v) => setState(() => _angleMode = v),
        ),
      ],
    );
  }

  /// 基础模式主体
  Widget _buildBasicBody() {
    return Column(
      children: [
        CalculatorDisplay(
          expression: _expression,
          result: _result,
          isError: _isError,
        ),
        const Divider(height: 1),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: CalculatorKeypad(onKey: _onKey),
          ),
        ),
      ],
    );
  }

  /// 统计模式主体
  Widget _buildStatsBody() {
    final stats = _stats;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '描述性统计',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('每行一个数字（也可用空格、逗号或分号分隔）:'),
        const SizedBox(height: 8),
        TextField(
          controller: _statsController,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '例如:\n1.1\n1.2\n1.3\n1.4',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.icon(
              onPressed: _computeStats,
              icon: const Icon(Icons.functions),
              label: const Text('解析并计算'),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: stats == null ? null : _saveStats,
              icon: const Icon(Icons.save),
              label: const Text('保存到历史'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_statsError.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(_statsError),
          )
        else if (stats != null)
          ..._buildStatsResult(stats),
      ],
    );
  }

  /// 统计结果展示卡片
  List<Widget> _buildStatsResult(DescriptiveStats stats) {
    final rows = <(String, String)>[
      ('n (数据量)', '${stats.n}'),
      ('sum (求和)', _fmt(stats.sum)),
      ('mean (平均值)', _fmt(stats.mean)),
      ('median (中位数)', _fmt(stats.median)),
      ('variance (样本方差)', _fmt(stats.variance)),
      ('sampleStd (样本标准差)', _fmt(stats.sampleStd)),
      ('populationStd (总体标准差)', _fmt(stats.populationStd)),
      ('typeA (A 类不确定度)', _fmt(stats.typeAUncertainty)),
      ('min', _fmt(stats.min)),
      ('max', _fmt(stats.max)),
    ];
    return [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: rows
              .map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(r.$1),
                      Text(
                        r.$2,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    ];
  }
}
