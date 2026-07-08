import 'package:flutter/material.dart';

import '../../core/calculator/complex.dart';
import '../../core/calculator/equation_solver.dart';
import '../../core/calculator/matrix.dart';
import '../../core/statistics/distributions.dart';

/// 高级计算页面：复数、矩阵、方程、分布四个 Tab。
class AdvancedPage extends StatefulWidget {
  const AdvancedPage({super.key});

  @override
  State<AdvancedPage> createState() => _AdvancedPageState();
}

class _AdvancedPageState extends State<AdvancedPage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('高级计算'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '复数'),
              Tab(text: '矩阵'),
              Tab(text: '方程'),
              Tab(text: '分布'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ComplexTab(),
            _MatrixTab(),
            _EquationTab(),
            _DistributionTab(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 复数 Tab
// ---------------------------------------------------------------------------

class _ComplexTab extends StatefulWidget {
  const _ComplexTab();

  @override
  State<_ComplexTab> createState() => _ComplexTabState();
}

class _ComplexTabState extends State<_ComplexTab> {
  final _c1Controller = TextEditingController();
  final _c2Controller = TextEditingController();
  String _result = '';

  @override
  void dispose() {
    _c1Controller.dispose();
    _c2Controller.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Complex? _parse1() {
    try {
      return Complex.parse(_c1Controller.text);
    } catch (e) {
      _showMessage('第一个复数解析失败：$e');
      return null;
    }
  }

  Complex? _parse2() {
    try {
      return Complex.parse(_c2Controller.text);
    } catch (e) {
      _showMessage('第二个复数解析失败：$e');
      return null;
    }
  }

  /// 二元运算：+、-、*、/
  void _binary(Complex Function(Complex a, Complex b) op) {
    final a = _parse1();
    final b = _parse2();
    if (a == null || b == null) return;
    try {
      final r = op(a, b);
      setState(() => _result = '结果: ${r.toString()}');
    } catch (e) {
      _showMessage('运算失败：$e');
    }
  }

  /// 一元运算返回复数：共轭、指数
  void _unaryComplex(Complex Function(Complex a) op, String label) {
    final a = _parse1();
    if (a == null) return;
    try {
      final r = op(a);
      setState(() => _result = '$label: ${r.toString()}');
    } catch (e) {
      _showMessage('运算失败：$e');
    }
  }

  /// 一元运算返回数值：模、辐角
  void _unaryDouble(double Function(Complex a) op, String label, String suffix) {
    final a = _parse1();
    if (a == null) return;
    try {
      final r = op(a);
      setState(() => _result = '$label: ${_fmtNum(r)}$suffix');
    } catch (e) {
      _showMessage('运算失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _c1Controller,
            decoration: const InputDecoration(
              labelText: '复数 1',
              hintText: '3+4i',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _c2Controller,
            decoration: const InputDecoration(
              labelText: '复数 2（仅二元运算需要）',
              hintText: '3+4i',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => _binary((a, b) => a + b),
                child: const Text('+'),
              ),
              FilledButton(
                onPressed: () => _binary((a, b) => a - b),
                child: const Text('-'),
              ),
              FilledButton(
                onPressed: () => _binary((a, b) => a * b),
                child: const Text('×'),
              ),
              FilledButton(
                onPressed: () => _binary((a, b) => a / b),
                child: const Text('÷'),
              ),
              FilledButton.tonal(
                onPressed: () => _unaryDouble((a) => a.modulus(), '模', ''),
                child: const Text('模'),
              ),
              FilledButton.tonal(
                onPressed: () =>
                    _unaryDouble((a) => a.argument(), '辐角', ' rad'),
                child: const Text('辐角'),
              ),
              FilledButton.tonal(
                onPressed: () =>
                    _unaryComplex((a) => a.conjugate(), '共轭'),
                child: const Text('共轭'),
              ),
              FilledButton.tonal(
                onPressed: () => _unaryComplex((a) => a.exp(), '指数'),
                child: const Text('指数'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_result.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _result,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 矩阵 Tab
// ---------------------------------------------------------------------------

class _MatrixTab extends StatefulWidget {
  const _MatrixTab();

  @override
  State<_MatrixTab> createState() => _MatrixTabState();
}

class _MatrixTabState extends State<_MatrixTab> {
  int _aRows = 2;
  int _aCols = 2;
  int _bRows = 2;
  int _bCols = 2;

  // 预分配 3×3=9 个控制器，按 i*3+j 索引，维度变化时单元格位置稳定。
  final _aControllers =
      List<TextEditingController>.generate(9, (_) => TextEditingController());
  final _bControllers =
      List<TextEditingController>.generate(9, (_) => TextEditingController());

  String _result = '';

  @override
  void dispose() {
    for (final c in _aControllers) {
      c.dispose();
    }
    for (final c in _bControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  /// 从控制器读取数值构造矩阵，空字段当作 0。
  Matrix _buildMatrix(
      List<TextEditingController> controllers, int rows, int cols) {
    final data = <List<double>>[];
    for (var i = 0; i < rows; i++) {
      final row = <double>[];
      for (var j = 0; j < cols; j++) {
        final text = controllers[i * 3 + j].text.trim();
        row.add(double.tryParse(text) ?? 0.0);
      }
      data.add(row);
    }
    return Matrix.fromRows(data);
  }

  /// 执行返回矩阵的运算
  void _doMatrix(Matrix Function() op, String label) {
    try {
      final r = op();
      setState(() => _result = '$label:\n${_formatMatrix(r)}');
    } catch (e) {
      _showMessage('运算失败：$e');
    }
  }

  /// 执行返回数值的运算（行列式）
  void _doScalar(double Function() op, String label) {
    try {
      final r = op();
      setState(() => _result = '$label: ${_fmtNum(r)}');
    } catch (e) {
      _showMessage('运算失败：$e');
    }
  }

  String _formatMatrix(Matrix m) {
    return m.toString().replaceAll('],', '],\n');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildMatrixSection(
            '矩阵 A',
            _aControllers,
            _aRows,
            _aCols,
            (v) => setState(() => _aRows = v),
            (v) => setState(() => _aCols = v),
          ),
          const SizedBox(height: 16),
          _buildMatrixSection(
            '矩阵 B',
            _bControllers,
            _bRows,
            _bCols,
            (v) => setState(() => _bRows = v),
            (v) => setState(() => _bCols = v),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => _doMatrix(
                  () => _buildMatrix(_aControllers, _aRows, _aCols) +
                      _buildMatrix(_bControllers, _bRows, _bCols),
                  'A + B',
                ),
                child: const Text('A + B'),
              ),
              FilledButton(
                onPressed: () => _doMatrix(
                  () => _buildMatrix(_aControllers, _aRows, _aCols) -
                      _buildMatrix(_bControllers, _bRows, _bCols),
                  'A - B',
                ),
                child: const Text('A - B'),
              ),
              FilledButton(
                onPressed: () => _doMatrix(
                  () => _buildMatrix(_aControllers, _aRows, _aCols) *
                      _buildMatrix(_bControllers, _bRows, _bCols),
                  'A × B',
                ),
                child: const Text('A × B'),
              ),
              FilledButton.tonal(
                onPressed: () => _doMatrix(
                  () =>
                      _buildMatrix(_aControllers, _aRows, _aCols).transpose(),
                  'Aᵀ',
                ),
                child: const Text('Aᵀ'),
              ),
              FilledButton.tonal(
                onPressed: () => _doScalar(
                  () =>
                      _buildMatrix(_aControllers, _aRows, _aCols).determinant(),
                  'det(A)',
                ),
                child: const Text('det(A)'),
              ),
              FilledButton.tonal(
                onPressed: () => _doMatrix(
                  () => _buildMatrix(_aControllers, _aRows, _aCols).inverse(),
                  'A⁻¹',
                ),
                child: const Text('A⁻¹'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_result.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _result,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMatrixSection(
    String label,
    List<TextEditingController> controllers,
    int rows,
    int cols,
    void Function(int) onRowsChanged,
    void Function(int) onColsChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('行数: '),
            DropdownButton<int>(
              value: rows,
              items: const [
                DropdownMenuItem(value: 1, child: Text('1')),
                DropdownMenuItem(value: 2, child: Text('2')),
                DropdownMenuItem(value: 3, child: Text('3')),
              ],
              onChanged: (v) {
                if (v != null) onRowsChanged(v);
              },
            ),
            const SizedBox(width: 16),
            const Text('列数: '),
            DropdownButton<int>(
              value: cols,
              items: const [
                DropdownMenuItem(value: 1, child: Text('1')),
                DropdownMenuItem(value: 2, child: Text('2')),
                DropdownMenuItem(value: 3, child: Text('3')),
              ],
              onChanged: (v) {
                if (v != null) onColsChanged(v);
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildGrid(controllers, rows, cols),
      ],
    );
  }

  Widget _buildGrid(
      List<TextEditingController> controllers, int rows, int cols) {
    return Column(
      children: List.generate(
        rows,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: List.generate(
              cols,
              (j) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: SizedBox(
                  width: 60,
                  child: TextField(
                    controller: controllers[i * 3 + j],
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 方程 Tab
// ---------------------------------------------------------------------------

class _EquationTab extends StatefulWidget {
  const _EquationTab();

  @override
  State<_EquationTab> createState() => _EquationTabState();
}

class _EquationTabState extends State<_EquationTab> {
  // 一元二次 ax² + bx + c = 0
  final _aController = TextEditingController();
  final _bController = TextEditingController();
  final _cController = TextEditingController();
  String _quadResult = '';

  // 二元一次方程组
  final _a1Controller = TextEditingController();
  final _b1Controller = TextEditingController();
  final _c1Controller = TextEditingController();
  final _a2Controller = TextEditingController();
  final _b2Controller = TextEditingController();
  final _c2Controller = TextEditingController();
  String _linearResult = '';

  @override
  void dispose() {
    _aController.dispose();
    _bController.dispose();
    _cController.dispose();
    _a1Controller.dispose();
    _b1Controller.dispose();
    _c1Controller.dispose();
    _a2Controller.dispose();
    _b2Controller.dispose();
    _c2Controller.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  double _parseField(TextEditingController c, String name) {
    final v = double.tryParse(c.text.trim());
    if (v == null) {
      throw FormatException('$name 不是有效数字');
    }
    return v;
  }

  void _solveQuadratic() {
    try {
      final a = _parseField(_aController, 'a');
      final b = _parseField(_bController, 'b');
      final c = _parseField(_cController, 'c');
      final r = EquationSolver.solveQuadratic(a, b, c);
      final deltaStr = _fmtNum(r.discriminant);
      final rootsStr = r.isReal
          ? 'x1 = ${_fmtNum(r.root1.real)}, x2 = ${_fmtNum(r.root2.real)}'
          : 'x1 = ${r.root1.toString()}, x2 = ${r.root2.toString()}';
      setState(() => _quadResult = 'Δ = $deltaStr\n$rootsStr');
    } catch (e) {
      _showMessage('求解失败：$e');
    }
  }

  void _solveLinear() {
    try {
      final a1 = _parseField(_a1Controller, 'a1');
      final b1 = _parseField(_b1Controller, 'b1');
      final c1 = _parseField(_c1Controller, 'c1');
      final a2 = _parseField(_a2Controller, 'a2');
      final b2 = _parseField(_b2Controller, 'b2');
      final c2 = _parseField(_c2Controller, 'c2');
      final r = EquationSolver.solveLinear2(a1, b1, c1, a2, b2, c2);
      setState(() => _linearResult = 'x = ${_fmtNum(r.x)}, y = ${_fmtNum(r.y)}');
    } catch (e) {
      _showMessage('求解失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 一元二次方程
          Text(
            '一元二次方程 ax² + bx + c = 0',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _numField(_aController, 'a')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_bController, 'b')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_cController, 'c')),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _solveQuadratic,
            child: const Text('求解'),
          ),
          if (_quadResult.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _quadResult,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          // 二元一次方程组
          Text(
            '二元一次方程组',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text('a1·x + b1·y = c1'),
          const Text('a2·x + b2·y = c2'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _numField(_a1Controller, 'a1')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_b1Controller, 'b1')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_c1Controller, 'c1')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _numField(_a2Controller, 'a2')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_b2Controller, 'b2')),
              const SizedBox(width: 8),
              Expanded(child: _numField(_c2Controller, 'c2')),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _solveLinear,
            child: const Text('求解'),
          ),
          if (_linearResult.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _linearResult,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: TextInputType.number,
    );
  }
}

// ---------------------------------------------------------------------------
// 分布 Tab
// ---------------------------------------------------------------------------

/// 分布类型
enum _DistType { normal, t }

class _DistributionTab extends StatefulWidget {
  const _DistributionTab();

  @override
  State<_DistributionTab> createState() => _DistributionTabState();
}

class _DistributionTabState extends State<_DistributionTab> {
  _DistType _type = _DistType.normal;
  final _zController = TextEditingController();
  final _dfController = TextEditingController();
  double _alpha = 0.025;
  String _result = '';

  @override
  void dispose() {
    _zController.dispose();
    _dfController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _computeNormal() {
    final z = double.tryParse(_zController.text.trim());
    if (z == null) {
      _showMessage('请输入有效的 z 值');
      return;
    }
    final pdf = Distributions.normalPdf(z);
    final cdf = Distributions.normalCdf(z);
    setState(() => _result = 'PDF = ${_fmtNum(pdf)}\nCDF = ${_fmtNum(cdf)}');
  }

  void _queryT() {
    final df = int.tryParse(_dfController.text.trim());
    if (df == null || df < 1) {
      _showMessage('请输入有效的自由度 df（≥1 的整数）');
      return;
    }
    try {
      final t = Distributions.tCriticalValue(df, _alpha);
      setState(
        () => _result = 't 临界值 (df=$df, α=$_alpha) = ${_fmtNum(t)}',
      );
    } catch (e) {
      _showMessage('查询失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('分布类型: '),
              DropdownButton<_DistType>(
                value: _type,
                items: const [
                  DropdownMenuItem(
                      value: _DistType.normal, child: Text('标准正态')),
                  DropdownMenuItem(value: _DistType.t, child: Text('t 分布')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_type == _DistType.normal) ...[
            TextField(
              controller: _zController,
              decoration: const InputDecoration(
                labelText: 'z 值',
                hintText: '1.96',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _computeNormal,
              child: const Text('计算'),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dfController,
                    decoration: const InputDecoration(
                      labelText: '自由度 df',
                      hintText: '10',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                const Text('α: '),
                DropdownButton<double>(
                  value: _alpha,
                  items: const [
                    DropdownMenuItem(value: 0.05, child: Text('0.05')),
                    DropdownMenuItem(value: 0.025, child: Text('0.025')),
                    DropdownMenuItem(value: 0.01, child: Text('0.01')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _alpha = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _queryT,
              child: const Text('查询'),
            ),
          ],
          const SizedBox(height: 16),
          if (_result.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _result,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 辅助函数
// ---------------------------------------------------------------------------

/// 格式化 double：整数去小数点，否则保留 6 位并去尾零。
/// 与 core 模块中 Complex / Matrix / EquationSolver 的 _fmt 风格一致。
String _fmtNum(double v) {
  if (v.isNaN) return 'NaN';
  if (v.isInfinite) return v > 0 ? '∞' : '-∞';
  if (v == v.truncateToDouble()) {
    return v.toInt().toString();
  }
  var s = v.toStringAsFixed(6);
  s = s.replaceAll(RegExp(r'0+$'), '');
  s = s.replaceAll(RegExp(r'\.$'), '');
  return s;
}
