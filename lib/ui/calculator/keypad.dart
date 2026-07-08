import 'package:flutter/material.dart';

/// 按键类型，决定按键的颜色与字号
enum KeyKind {
  digit,
  operator,
  function,
  constant,
  paren,
  clear,
  delete,
  equals,
}

/// 单个按键定义
class CalcKey {
  const CalcKey({
    required this.label,
    required this.value,
    required this.kind,
  });

  /// 按键上显示的文本
  final String label;

  /// 按键按下后追加到表达式的字符串（功能键 AC/DEL/= 除外）
  final String value;

  /// 按键类型
  final KeyKind kind;
}

/// 计算器按键面板
///
/// 6 行 5 列简化布局，参考卡西欧 fx-991CN X。每次按键通过 [onKey] 回调
/// 通知父组件；对于 AC/DEL/= 三个功能键，回调参数即 'AC' / 'DEL' / '='。
class CalculatorKeypad extends StatelessWidget {
  const CalculatorKeypad({
    super.key,
    required this.onKey,
  });

  /// 按键回调，参数是按键插入到表达式的字符串值（或 'AC'/'DEL'/'=' 功能指令）
  final ValueChanged<String> onKey;

  // 简化布局 6 行 5 列
  static const _layout = <List<CalcKey>>[
    [
      CalcKey(label: 'sin', value: 'sin(', kind: KeyKind.function),
      CalcKey(label: 'cos', value: 'cos(', kind: KeyKind.function),
      CalcKey(label: 'tan', value: 'tan(', kind: KeyKind.function),
      CalcKey(label: 'π', value: 'π', kind: KeyKind.constant),
      CalcKey(label: 'e', value: 'e', kind: KeyKind.constant),
    ],
    [
      CalcKey(label: 'log', value: 'log(', kind: KeyKind.function),
      CalcKey(label: 'ln', value: 'ln(', kind: KeyKind.function),
      CalcKey(label: '√', value: 'sqrt(', kind: KeyKind.function),
      CalcKey(label: 'xʸ', value: '^', kind: KeyKind.operator),
      CalcKey(label: 'x!', value: '!', kind: KeyKind.operator),
    ],
    [
      CalcKey(label: '(', value: '(', kind: KeyKind.paren),
      CalcKey(label: ')', value: ')', kind: KeyKind.paren),
      CalcKey(label: 'AC', value: 'AC', kind: KeyKind.clear),
      CalcKey(label: 'DEL', value: 'DEL', kind: KeyKind.delete),
      CalcKey(label: '=', value: '=', kind: KeyKind.equals),
    ],
    [
      CalcKey(label: '7', value: '7', kind: KeyKind.digit),
      CalcKey(label: '8', value: '8', kind: KeyKind.digit),
      CalcKey(label: '9', value: '9', kind: KeyKind.digit),
      CalcKey(label: '+', value: '+', kind: KeyKind.operator),
      CalcKey(label: '−', value: '-', kind: KeyKind.operator),
    ],
    [
      CalcKey(label: '4', value: '4', kind: KeyKind.digit),
      CalcKey(label: '5', value: '5', kind: KeyKind.digit),
      CalcKey(label: '6', value: '6', kind: KeyKind.digit),
      CalcKey(label: '×', value: '×', kind: KeyKind.operator),
      CalcKey(label: '÷', value: '÷', kind: KeyKind.operator),
    ],
    [
      CalcKey(label: '1', value: '1', kind: KeyKind.digit),
      CalcKey(label: '2', value: '2', kind: KeyKind.digit),
      CalcKey(label: '3', value: '3', kind: KeyKind.digit),
      CalcKey(label: '0', value: '0', kind: KeyKind.digit),
      CalcKey(label: '.', value: '.', kind: KeyKind.digit),
    ],
  ];

  void _handle(CalcKey k) => onKey(k.value);

  Color _bg(KeyKind kind, ColorScheme cs) {
    switch (kind) {
      case KeyKind.digit:
        return cs.surfaceContainerHighest;
      case KeyKind.operator:
      case KeyKind.paren:
        return cs.primaryContainer;
      case KeyKind.function:
      case KeyKind.constant:
        return cs.secondaryContainer;
      case KeyKind.clear:
        return cs.errorContainer;
      case KeyKind.delete:
        return cs.tertiaryContainer;
      case KeyKind.equals:
        return cs.primary;
    }
  }

  Color _fg(KeyKind kind, ColorScheme cs) {
    return kind == KeyKind.equals ? cs.onPrimary : cs.onSurface;
  }

  double _fontSize(KeyKind kind) {
    switch (kind) {
      case KeyKind.digit:
        return 22;
      case KeyKind.operator:
      case KeyKind.equals:
        return 24;
      default:
        return 16;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: _layout.map((row) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: row.map((k) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _KeyButton(
                      label: k.label,
                      bgColor: _bg(k.kind, theme.colorScheme),
                      fgColor: _fg(k.kind, theme.colorScheme),
                      fontSize: _fontSize(k.kind),
                      onTap: () => _handle(k),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.fontSize,
    required this.onTap,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: fgColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
