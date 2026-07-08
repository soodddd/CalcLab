import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/statistics/histogram.dart';
import '../../core/statistics/regression.dart';
import '../../core/storage/history_model.dart';
import '../../core/storage/history_store.dart';

/// 图表类型
enum ChartType { scatter, histogram, regression }

/// 图表页面：散点图 / 直方图 / 线性回归
class ChartPage extends StatefulWidget {
  const ChartPage({super.key});

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  ChartType _type = ChartType.scatter;
  final _store = HistoryStore();

  // 散点 / 回归输入
  final _xInputController = TextEditingController();
  final _yInputController = TextEditingController();

  // 直方图输入
  final _dataInputController = TextEditingController();
  final _binCountController = TextEditingController(text: '10');
  bool _autoBin = false;

  // 当前图表数据
  List<FlSpot> _scatterSpots = const [];
  List<HistogramBin> _bins = const [];
  RegressionResult? _regressionResult;
  List<FlSpot> _regressionScatter = const [];

  bool _saving = false;

  @override
  void dispose() {
    _xInputController.dispose();
    _yInputController.dispose();
    _dataInputController.dispose();
    _binCountController.dispose();
    super.dispose();
  }

  /// 解析数字列表，按换行/逗号/分号/空白分隔，忽略空 token 与无法解析的项。
  /// 同时过滤 NaN/Infinity，避免它们污染图表坐标范围。
  List<double> _parseNumbers(String text) {
    final tokens = text.split(RegExp(r'[\s,;]+'));
    final result = <double>[];
    for (final t in tokens) {
      if (t.isEmpty) continue;
      final v = double.tryParse(t);
      if (v == null) continue;
      if (v.isNaN || v.isInfinite) continue;
      result.add(v);
    }
    return result;
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _plotScatter() {
    final x = _parseNumbers(_xInputController.text);
    final y = _parseNumbers(_yInputController.text);
    if (x.length < 2 || y.length < 2) {
      _showMessage('请输入至少 2 个 x 和 y 值');
      return;
    }
    if (x.length != y.length) {
      _showMessage('x 和 y 的数量不一致（${x.length} vs ${y.length}）');
      return;
    }
    setState(() {
      _scatterSpots =
          List<FlSpot>.generate(x.length, (i) => FlSpot(x[i], y[i]));
    });
  }

  void _plotHistogram() {
    final data = _parseNumbers(_dataInputController.text);
    if (data.isEmpty) {
      _showMessage('请输入至少 1 个数据点');
      return;
    }
    List<HistogramBin> bins;
    if (_autoBin) {
      bins = Histogram.computeAuto(data);
    } else {
      final n = int.tryParse(_binCountController.text.trim());
      if (n == null || n <= 0) {
        _showMessage('分箱数必须是正整数');
        return;
      }
      bins = Histogram.compute(data, n);
    }
    setState(() => _bins = bins);
  }

  void _computeRegression() {
    final x = _parseNumbers(_xInputController.text);
    final y = _parseNumbers(_yInputController.text);
    if (x.length < 2 || y.length < 2) {
      _showMessage('请输入至少 2 个 x 和 y 值');
      return;
    }
    if (x.length != y.length) {
      _showMessage('x 和 y 的数量不一致（${x.length} vs ${y.length}）');
      return;
    }
    try {
      final result = LinearRegression.compute(x, y);
      setState(() {
        _regressionResult = result;
        _regressionScatter =
            List<FlSpot>.generate(x.length, (i) => FlSpot(x[i], y[i]));
      });
    } catch (e) {
      _showMessage('回归计算失败：$e');
    }
  }

  Future<void> _saveToHistory() async {
    final r = _regressionResult;
    if (r == null) {
      _showMessage('请先计算回归结果');
      return;
    }
    setState(() => _saving = true);
    try {
      final entry = HistoryEntry.create(
        type: HistoryEntryType.regression,
        expression: '线性回归 n=${_regressionScatter.length}',
        result: '${r.equation}; R²=${r.rSquared.toStringAsFixed(6)}; '
            'slope=${r.slope.toStringAsFixed(6)}; '
            'intercept=${r.intercept.toStringAsFixed(6)}',
      );
      await _store.add(entry);
      _showMessage('已保存到历史');
    } catch (e) {
      _showMessage('保存失败：$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('图表')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<ChartType>(
              segments: const [
                ButtonSegment(value: ChartType.scatter, label: Text('散点图')),
                ButtonSegment(value: ChartType.histogram, label: Text('直方图')),
                ButtonSegment(value: ChartType.regression, label: Text('线性回归')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            _buildInputSection(),
            const SizedBox(height: 16),
            _buildChartSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    switch (_type) {
      case ChartType.scatter:
        return _buildXyInputs('绘制', _plotScatter);
      case ChartType.histogram:
        return _buildHistogramInputs();
      case ChartType.regression:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildXyInputs('计算并绘制', _computeRegression),
            if (_regressionResult != null) ...[
              const SizedBox(height: 12),
              _buildRegressionCard(),
            ],
          ],
        );
    }
  }

  Widget _buildXyInputs(String buttonLabel, VoidCallback onPressed) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _xInputController,
          decoration: const InputDecoration(
            labelText: 'x 列表（每行一个数字）',
            hintText: '1\n2\n3\n4',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
          minLines: 2,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _yInputController,
          decoration: const InputDecoration(
            labelText: 'y 列表（每行一个数字）',
            hintText: '2\n4\n5\n8',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
          minLines: 2,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.show_chart),
          label: Text(buttonLabel),
        ),
      ],
    );
  }

  Widget _buildHistogramInputs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _dataInputController,
          decoration: const InputDecoration(
            labelText: '数据（每行一个数字）',
            hintText: '1.0\n2.0\n2.5\n3.1',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
          minLines: 2,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _binCountController,
                decoration: const InputDecoration(
                  labelText: '分箱数',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                enabled: !_autoBin,
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: _autoBin,
              onChanged: (v) => setState(() => _autoBin = v),
            ),
            const Text('自动'),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _plotHistogram,
          icon: const Icon(Icons.bar_chart),
          label: const Text('绘制'),
        ),
      ],
    );
  }

  Widget _buildRegressionCard() {
    final r = _regressionResult!;
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('方程：${r.equation}', style: tt.titleMedium),
            const SizedBox(height: 4),
            Text('斜率 slope = ${r.slope.toStringAsFixed(6)}'),
            Text('截距 intercept = ${r.intercept.toStringAsFixed(6)}'),
            Text('R² = ${r.rSquared.toStringAsFixed(6)}'),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: _saving ? null : _saveToHistory,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('保存到历史'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection() {
    switch (_type) {
      case ChartType.scatter:
        if (_scatterSpots.isEmpty) return _emptyHint('请输入数据并点击"绘制"');
        return _scatterChart();
      case ChartType.histogram:
        if (_bins.isEmpty) return _emptyHint('请输入数据并点击"绘制"');
        return _histogramChart();
      case ChartType.regression:
        if (_regressionResult == null || _regressionScatter.isEmpty) {
          return _emptyHint('请输入数据并点击"计算并绘制"');
        }
        return _regressionChart();
    }
  }

  Widget _emptyHint(String text) {
    return Container(
      height: 240,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  /// 隐藏顶部和右侧坐标轴标签，保留左/底。
  FlTitlesData get _cleanTitles => const FlTitlesData(
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      );

  /// 计算 [spots] 的坐标范围，加上 10% padding 避免点贴边。
  /// 若 spots 为空或全部为 NaN/Infinity，返回安全的默认范围 [-1, 1]。
  ({double minX, double maxX, double minY, double maxY})
      _axisRange(List<FlSpot> spots) {
    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    for (final s in spots) {
      if (s.x.isNaN || s.x.isInfinite) continue;
      if (s.y.isNaN || s.y.isInfinite) continue;
      if (s.x < minX) minX = s.x;
      if (s.x > maxX) maxX = s.x;
      if (s.y < minY) minY = s.y;
      if (s.y > maxY) maxY = s.y;
    }
    // 全空或全 NaN/Infinity 的情况：返回安全默认范围，避免 ±Infinity 撑爆图表。
    if (minX.isInfinite || maxX.isInfinite ||
        minY.isInfinite || maxY.isInfinite) {
      return (minX: -1.0, maxX: 1.0, minY: -1.0, maxY: 1.0);
    }
    final rangeX = (maxX - minX).abs();
    final rangeY = (maxY - minY).abs();
    final dx = rangeX == 0 ? 1.0 : rangeX * 0.1;
    final dy = rangeY == 0 ? 1.0 : rangeY * 0.1;
    return (minX: minX - dx, maxX: maxX + dx, minY: minY - dy, maxY: maxY + dy);
  }

  Widget _scatterChart() {
    final spots = _scatterSpots.map((s) => ScatterSpot(s.x, s.y)).toList();
    final r = _axisRange(_scatterSpots);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('数据点数：${_scatterSpots.length}',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 300,
          child: ScatterChart(
            ScatterChartData(
              scatterSpots: spots,
              minX: r.minX,
              maxX: r.maxX,
              minY: r.minY,
              maxY: r.maxY,
              titlesData: _cleanTitles,
            ),
          ),
        ),
      ],
    );
  }

  Widget _histogramChart() {
    final maxCount = _bins.fold<int>(0, (a, b) => math.max(a, b.count));
    final barGroups = <BarChartGroupData>[];
    for (var i = 0; i < _bins.length; i++) {
      final b = _bins[i];
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: b.count.toDouble(),
              width: 18,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(4)),
              label: BarChartRodLabel(
                show: true,
                text: b.count.toString(),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('分箱数：${_bins.length}，最大频数：$maxCount',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 320,
          child: BarChart(
            BarChartData(
              barGroups: barGroups,
              maxY: (maxCount + 1).toDouble(),
              alignment: BarChartAlignment.spaceEvenly,
              titlesData: _cleanTitles,
            ),
          ),
        ),
      ],
    );
  }

  Widget _regressionChart() {
    final r = _regressionResult!;
    final spots = _regressionScatter;

    // 拟合直线的两个端点（取 x 的最小/最大值）
    final xs = spots.map((s) => s.x).toList()..sort();
    final xMin = xs.first;
    final xMax = xs.last;
    // 当所有 x 相等时（垂直点群），xMin==xMax 会让直线退化为一个点。
    // 给一个微小的偏移，使直线仍可在图表中横向呈现。
    final xLeft = xMin == xMax ? xMin - 0.5 : xMin;
    final xRight = xMin == xMax ? xMax + 0.5 : xMax;
    final lineSpots = [
      FlSpot(xLeft, r.slope * xLeft + r.intercept),
      FlSpot(xRight, r.slope * xRight + r.intercept),
    ];
    final rng = _axisRange([...spots, ...lineSpots]);

    return SizedBox(
      height: 320,
      child: LineChart(
        LineChartData(
          minX: rng.minX,
          maxX: rng.maxX,
          minY: rng.minY,
          maxY: rng.maxY,
          titlesData: _cleanTitles,
          lineBarsData: [
            // 散点：barWidth=0 让线不可见，dotData 显示圆点
            LineChartBarData(
              spots: spots,
              color: Colors.blue,
              barWidth: 0,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                  radius: 5,
                  color: Colors.blue,
                ),
              ),
            ),
            // 拟合直线：barWidth=2，不显示点
            LineChartBarData(
              spots: lineSpots,
              color: Colors.red,
              barWidth: 2,
              dotData: const FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }
}
