import 'package:flutter/widgets.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// 表达式 → LaTeX 转换器，用于自然书写显示。
///
/// 将计算器表达式字符串转换为 flutter_math_fork 可渲染的 LaTeX 字符串。
/// 支持的运算符与函数：
/// - 加减乘除：`+ - * /`
/// - 幂运算：`^`
/// - 函数：`sqrt(x)` → `\sqrt{x}`
/// - 常数：`π` / `pi` → `\pi`，`e` 保留
/// - 括号、数字、变量
///
/// 不支持的 token（如 `!` 阶乘）抛 [FormatException]，由 UI 回退纯 Text。
class MathRenderer {
  MathRenderer._();

  /// 将表达式转换为 LaTeX 字符串。
  ///
  /// 失败时抛 [FormatException]。
  static String toLatex(String expr) {
    if (expr.isEmpty) {
      throw const FormatException('表达式为空');
    }
    final parser = _LatexParser(expr);
    return parser.parseAll();
  }

  /// 构建数学公式 Widget。
  ///
  /// 解析失败时回退为纯 [Text]。
  static Widget buildWidget(String expr, {TextStyle? textStyle}) {
    try {
      final latex = toLatex(expr);
      return Math.tex(
        latex,
        mathStyle: MathStyle.display,
        textStyle: textStyle,
      );
    } on FormatException {
      return Text(
        expr.isEmpty ? '0' : expr,
        style: textStyle,
      );
    }
  }
}

/// 简单的递归下降 LaTeX 转换器。
///
/// 文法（简化）：
/// ```
/// expr   := term (('+' | '-') term)*
/// term   := factor (('*' | '/') factor)*
/// factor := base ('^' base)?
/// base   := number | ident | 'sqrt' '(' expr ')' | '(' expr ')' | 'π' | 'pi' | 'e'
/// ```
class _LatexParser {
  _LatexParser(String input) : _src = input, _pos = 0;

  final String _src;
  int _pos;

  String parseAll() {
    final result = parseExpr();
    // 末尾必须消费完所有 token，否则视为未支持
    _skipSpaces();
    if (_pos < _src.length) {
      throw FormatException('未支持的字符 "${_src[_pos]}" 于位置 $_pos');
    }
    return result;
  }

  /// expr := term (('+' | '-') term)*
  String parseExpr() {
    var left = parseTerm();
    _skipSpaces();
    while (_pos < _src.length && (_src[_pos] == '+' || _src[_pos] == '-')) {
      final op = _src[_pos];
      _pos++;
      final right = parseTerm();
      left = '$left $op $right';
      _skipSpaces();
    }
    return left;
  }

  /// term := factor (('*' | '/') factor)*
  ///
  /// `/` 转换为 `\frac{}{}`
  String parseTerm() {
    var left = parseFactor();
    _skipSpaces();
    while (_pos < _src.length && (_src[_pos] == '*' || _src[_pos] == '/')) {
      final op = _src[_pos];
      _pos++;
      final right = parseFactor();
      if (op == '*') {
        left = '$left \\times $right';
      } else {
        left = '\\frac{$left}{$right}';
      }
      _skipSpaces();
    }
    return left;
  }

  /// factor := base ('^' base)?
  ///
  /// `^` 转换为 `^{...}`
  String parseFactor() {
    final base = parseBase();
    _skipSpaces();
    if (_pos < _src.length && _src[_pos] == '^') {
      _pos++;
      final exponent = parseBase();
      return '$base^{$exponent}';
    }
    return base;
  }

  /// base := number | ident | 'sqrt' '(' expr ')' | '(' expr ')' | 'π' | 'pi' | 'e'
  String parseBase() {
    _skipSpaces();
    if (_pos >= _src.length) {
      throw const FormatException('表达式意外结束');
    }

    final c = _src[_pos];

    // 数字（含小数点）
    if (_isDigit(c) || c == '.') {
      return _parseNumber();
    }

    // 括号
    if (c == '(') {
      _pos++; // 消费 '('
      final inner = parseExpr();
      _skipSpaces();
      if (_pos >= _src.length || _src[_pos] != ')') {
        throw const FormatException('缺少右括号 ")"');
      }
      _pos++; // 消费 ')'
      return '\\left($inner\\right)';
    }

    // 标识符或函数
    if (_isAlpha(c)) {
      return _parseIdentOrFunction();
    }

    // π
    if (c == 'π') {
      _pos++;
      return '\\pi';
    }

    // 一元负号
    if (c == '-') {
      _pos++;
      final operand = parseBase();
      return '-$operand';
    }

    throw FormatException('未支持的字符 "$c" 于位置 $_pos');
  }

  /// 解析数字（含小数点与科学计数法的数字部分）
  String _parseNumber() {
    final start = _pos;
    while (_pos < _src.length && (_isDigit(_src[_pos]) || _src[_pos] == '.')) {
      _pos++;
    }
    return _src.substring(start, _pos);
  }

  /// 解析标识符或函数调用。
  ///
  /// - `sqrt(...)` → `\sqrt{...}`
  /// - `pi` → `\pi`
  /// - `e` → `e`
  /// - 其他标识符（sin/cos/log 等）保留原样
  String _parseIdentOrFunction() {
    final start = _pos;
    while (_pos < _src.length && _isAlpha(_src[_pos])) {
      _pos++;
    }
    final name = _src.substring(start, _pos);

    // 检查是否为函数调用（紧跟 '('）
    _skipSpaces();
    if (_pos < _src.length && _src[_pos] == '(') {
      if (name == 'sqrt') {
        _pos++; // 消费 '('
        final arg = parseExpr();
        _skipSpaces();
        if (_pos >= _src.length || _src[_pos] != ')') {
          throw const FormatException('sqrt 缺少右括号');
        }
        _pos++; // 消费 ')'
        return '\\sqrt{$arg}';
      }
      // 其他函数：保留名称 + 参数
      _pos++; // 消费 '('
      final arg = parseExpr();
      _skipSpaces();
      if (_pos >= _src.length || _src[_pos] != ')') {
        throw FormatException('$name 缺少右括号');
      }
      _pos++;
      return '\\$name\\left($arg\\right)';
    }

    // 常量
    if (name == 'pi') return '\\pi';
    if (name == 'e') return 'e';
    // 其他标识符保留
    return name;
  }

  void _skipSpaces() {
    while (_pos < _src.length &&
        (_src[_pos] == ' ' || _src[_pos] == '\t')) {
      _pos++;
    }
  }

  bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
  bool _isAlpha(String c) {
    final code = c.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }
}
