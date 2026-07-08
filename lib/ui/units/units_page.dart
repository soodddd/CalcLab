import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/units/unit_converter.dart';
import '../../core/units/physical_constants.dart';

/// 单位换算页面：支持 6 类物理单位的相互换算，并提供常用物理常数库。
class UnitsPage extends StatefulWidget {
  const UnitsPage({super.key});

  @override
  State<UnitsPage> createState() => _UnitsPageState();
}

class _UnitsPageState extends State<UnitsPage> {
  UnitCategory _category = UnitCategory.length;
  late String _fromUnit;
  late String _toUnit;
  final _inputController = TextEditingController();

  // 换算结果状态
  double? _inputValue; // 已解析的输入值
  double? _forwardResult; // 正向：from → to
  double? _reverseResult; // 反向：to → from（辅助参考）
  String? _inputError; // 输入错误提示；null 表示无错误

  @override
  void initState() {
    super.initState();
    final units = UnitConverter.listUnits(_category);
    _fromUnit = units.first;
    _toUnit = units.length > 1 ? units[1] : units.first;
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  /// 类别中文名。
  String _categoryName(UnitCategory c) => switch (c) {
        UnitCategory.length => '长度',
        UnitCategory.mass => '质量',
        UnitCategory.temperature => '温度',
        UnitCategory.pressure => '压力',
        UnitCategory.energy => '能量',
        UnitCategory.time => '时间',
      };

  /// 去掉小数与指数表示中的尾随零。
  String _trimZeros(String s) {
    final eMatch = RegExp(r'[eE]').firstMatch(s);
    if (eMatch != null) {
      final eIndex = eMatch.start;
      var mantissa = s.substring(0, eIndex);
      final exp = s.substring(eIndex);
      if (mantissa.contains('.')) {
        mantissa = mantissa.replaceAll(RegExp(r'0+$'), '');
        if (mantissa.endsWith('.')) {
          mantissa = mantissa.substring(0, mantissa.length - 1);
        }
      }
      return '$mantissa$exp';
    }
    if (s.contains('.')) {
      var trimmed = s.replaceAll(RegExp(r'0+$'), '');
      if (trimmed.endsWith('.')) {
        trimmed = trimmed.substring(0, trimmed.length - 1);
      }
      return trimmed;
    }
    return s;
  }

  /// 换算结果显示：极小/极大值用科学计数法，其余用精度表示，统一去掉尾随零。
  String _formatNumber(double value) {
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
    final abs = value.abs();
    if (abs == 0) return '0';
    if (abs < 1e-4 || abs >= 1e6) {
      return _trimZeros(value.toStringAsExponential(6));
    }
    return _trimZeros(value.toStringAsPrecision(10));
  }

  /// 物理常数显示用的科学计数法。
  String _scientific(double value) {
    if (value == 0) return '0';
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
    return _trimZeros(value.toStringAsExponential(6));
  }

  /// 数值转可复制的字符串（整数值去掉小数点）。
  String _valueToString(double v) {
    if (v == v.truncateToDouble() && !v.isInfinite && v.abs() < 1e15) {
      return v.toInt().toString();
    }
    return v.toString();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ));
  }

  /// 依据当前输入与单位重新计算正向、反向换算结果。
  void _recompute() {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _inputValue = null;
        _forwardResult = null;
        _reverseResult = null;
        _inputError = null;
      });
      return;
    }
    final value = double.tryParse(text);
    if (value == null || value.isNaN || value.isInfinite) {
      setState(() {
        _inputValue = null;
        _forwardResult = null;
        _reverseResult = null;
        _inputError = '请输入有效的数字';
      });
      return;
    }
    try {
      final forward =
          UnitConverter.convert(value, _fromUnit, _toUnit, _category);
      final reverse =
          UnitConverter.convert(value, _toUnit, _fromUnit, _category);
      setState(() {
        _inputValue = value;
        _forwardResult = forward;
        _reverseResult = reverse;
        _inputError = null;
      });
    } on ArgumentError catch (e) {
      setState(() {
        _inputValue = null;
        _forwardResult = null;
        _reverseResult = null;
        _inputError = null;
      });
      _showSnackBar('换算失败：$e', isError: true);
    }
  }

  void _onCategoryChanged(UnitCategory cat) {
    final units = UnitConverter.listUnits(cat);
    setState(() {
      _category = cat;
      _fromUnit = units.first;
      _toUnit = units.length > 1 ? units[1] : units.first;
    });
    _recompute();
  }

  void _swapUnits() {
    setState(() {
      final tmp = _fromUnit;
      _fromUnit = _toUnit;
      _toUnit = tmp;
    });
    _recompute();
  }

  Future<void> _copyConstant(PhysicalConstant c) async {
    final valueStr = _valueToString(c.value);
    await Clipboard.setData(ClipboardData(text: valueStr));
    _showSnackBar('已复制 ${c.symbol}=$valueStr');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('单位换算')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildConverterCard(),
            const SizedBox(height: 24),
            _buildConstantsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildConverterCard() {
    final units = UnitConverter.listUnits(_category);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('换算类别', style: tt.titleMedium),
            const SizedBox(height: 8),
            DropdownButton<UnitCategory>(
              value: _category,
              isExpanded: true,
              items: UnitCategory.values
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(_categoryName(c)),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) _onCategoryChanged(v);
              },
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('从', style: tt.labelMedium),
                      DropdownButton<String>(
                        value: _fromUnit,
                        isExpanded: true,
                        items: units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _fromUnit = v);
                            _recompute();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: IconButton(
                    icon: const Icon(Icons.swap_horiz),
                    tooltip: '交换单位',
                    onPressed: _swapUnits,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('到', style: tt.labelMedium),
                      DropdownButton<String>(
                        value: _toUnit,
                        isExpanded: true,
                        items: units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _toUnit = v);
                            _recompute();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _inputController,
              decoration: const InputDecoration(
                labelText: '输入数值',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.input),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              onChanged: (_) => _recompute(),
            ),
            const SizedBox(height: 12),
            _buildResults(cs, tt),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(ColorScheme cs, TextTheme tt) {
    if (_inputError != null) {
      return Text(
        _inputError!,
        style: TextStyle(color: cs.error),
      );
    }
    if (_inputValue == null || _forwardResult == null) {
      return Text(
        '请输入数值以查看换算结果',
        style: tt.bodyMedium,
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('正向换算', style: tt.labelMedium),
          const SizedBox(height: 4),
          Text(
            '${_formatNumber(_inputValue!)} $_fromUnit = '
            '${_formatNumber(_forwardResult!)} $_toUnit',
            style: tt.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text('反向参考（同值按 to → from 换算）', style: tt.labelMedium),
          const SizedBox(height: 4),
          Text(
            '${_formatNumber(_inputValue!)} $_toUnit = '
            '${_formatNumber(_reverseResult!)} $_fromUnit',
            style: tt.titleMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConstantsSection() {
    final cs = Theme.of(context).colorScheme;
    final constants = PhysicalConstants.all();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('物理常数库', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: constants.length,
          itemBuilder: (context, index) {
            final c = constants[index];
            return Card(
              child: ListTile(
                leading: Text(
                  c.symbol,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: cs.primary,
                  ),
                ),
                title: Text(c.name),
                subtitle: Text('${_scientific(c.value)} ${c.unit}'),
                onTap: () => _copyConstant(c),
              ),
            );
          },
        ),
      ],
    );
  }
}
