/// LaTeX → 计算器表达式反向转换器。
///
/// 将常见的 LaTeX 数学表达式转换为 `ExpressionEngine` 可执行的表达式字符串。
/// 这是"AI 公式识别 → 计算闭环"中的关键一环：识别/粘贴的 LaTeX 经此转换后
/// 可直接送入计算器求值，从而形成闭环。
///
/// 支持的 LaTeX 命令：
/// - `\frac{a}{b}` → `a/b`
/// - `\sqrt{x}` → `sqrt(x)`
/// - `\pi` → `pi`
/// - `^{n}` 或 `^x` → `^n` / `^x`
/// - `\times` → `*`，`\cdot` → `*`，`\div` → `/`
/// - `\left(` → `(`，`\right)` → `)`（同理 `\left[` `\right]`）
/// - 普通字符（数字、字母、`+ - * / ^ ( ) .` 等）原样保留
///
/// 不支持的命令（如 `\begin{matrix}`、`\sum`、`\int` 等）抛 [FormatException]。
class LatexToExpression {
  LatexToExpression._();

  /// 将 [latex] 字符串转换为计算器可执行的表达式。
  ///
  /// 输入为空或仅空白时抛 [ArgumentError]。
  /// 含未支持的 LaTeX 命令时抛 [FormatException]。
  static String convert(String latex) {
    final trimmed = latex.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('latex must not be empty');
    }
    final parser = _LatexParser(trimmed);
    return parser.parseAll();
  }
}

/// 内部递归下降解析器，逐字符消费 LaTeX。
class _LatexParser {
  _LatexParser(this._src) : _pos = 0;

  final String _src;
  int _pos;

  String parseAll() {
    final result = parseExpr();
    _skipSpaces();
    if (_pos < _src.length) {
      throw FormatException(
          '未支持的 LaTeX 命令或字符于位置 $_pos: "${_src.substring(_pos)}"');
    }
    return result;
  }

  /// 解析表达式：term (('+' | '-') term)*
  String parseExpr() {
    var left = parseTerm();
    while (true) {
      _skipSpaces();
      if (_match('+')) {
        final right = parseTerm();
        left = '$left+$right';
      } else if (_match('-')) {
        final right = parseTerm();
        left = '$left-$right';
      } else {
        break;
      }
    }
    return left;
  }

  /// 解析项：factor (('*' | '/') factor)*
  /// 注意：LaTeX 中的 \times、\cdot、\div 也在此处理。
  /// 支持 LaTeX 中常见的隐式乘法（如 `2\pi`、`2x`、`2(3+4)`）。
  String parseTerm() {
    var left = parseFactor();
    while (true) {
      _skipSpaces();
      if (_match('*')) {
        final right = parseFactor();
        left = '$left*$right';
      } else if (_match('/')) {
        final right = parseFactor();
        left = '$left/$right';
      } else if (_matchCommand('times') || _matchCommand('cdot')) {
        final right = parseFactor();
        left = '$left*$right';
      } else if (_matchCommand('div')) {
        final right = parseFactor();
        left = '$left/$right';
      } else if (_startsImplicitMult()) {
        // 隐式乘法：当前 token 是数字/字母/命令/左括号/花括号
        // 例如 2\pi → 2*pi，2x → 2*x，2(3) → 2*(3)
        // 但要排除一元负号开头的因子（让上层 parseExpr 处理）。
        final right = parseFactor();
        left = '$left*$right';
      } else {
        break;
      }
    }
    return left;
  }

  /// 判断当前位置是否开始一个隐式乘法的右因子。
  bool _startsImplicitMult() {
    if (_pos >= _src.length) return false;
    final c = _src[_pos];
    // 数字开头：隐式乘法（如 2\pi 后跟 3）
    // 字母开头：隐式乘法（如 2x）
    // 左括号或左花括号：隐式乘法（如 2(3+4)）
    // 一元负号 '-' 不在此处理（交由 parseExpr 处理加减）
    if (_isDigit(c) || _isAlpha(c) || c == '(' || c == '{') {
      return true;
    }
    // 命令开头（\）：隐式乘法（如 2\pi），
    // 但要排除 \right（与 \left 配对的右括号命令），它不是隐式乘法的开始。
    if (c == r'\') {
      // 检查是否是 \right 命令
      final savedPos = _pos;
      _pos++; // 消费 '\'
      final start = _pos;
      while (_pos < _src.length && _isAlpha(_src[_pos])) {
        _pos++;
      }
      final name = _src.substring(start, _pos);
      _pos = savedPos; // 回滚
      return name != 'right';
    }
    return false;
  }

  /// 解析因子：base ('^' base)?
  /// `^` 后若是 `{...}`，去掉花括号；若是单字符/命令，原样附加。
  String parseFactor() {
    final base = parseBase();
    _skipSpaces();
    if (_match('^')) {
      final exponent = parseExponent();
      return '$base^$exponent';
    }
    return base;
  }

  /// 解析指数：{expr} → expr；单字符/数字/命令 → 原样
  String parseExponent() {
    _skipSpaces();
    if (_peek() == '{') {
      _pos++; // 消费 '{'
      final inner = parseExpr();
      _skipSpaces();
      if (_peek() != '}') {
        throw const FormatException('指数缺少右花括号 "}"');
      }
      _pos++; // 消费 '}'
      return inner;
    }
    // 单字符指数（数字、字母）或命令（如 \pi）
    return parseBase();
  }

  /// 解析基础元素：数字、标识符、括号、命令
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

    // 花括号：{expr} → expr（去花括号，常见于 \frac{a}{b} 的子表达式已在外层处理）
    if (c == '{') {
      _pos++;
      final inner = parseExpr();
      _skipSpaces();
      if (_pos >= _src.length || _src[_pos] != '}') {
        throw const FormatException('缺少右花括号 "}"');
      }
      _pos++;
      return inner;
    }

    // 圆括号：(expr)
    if (c == '(') {
      _pos++;
      final inner = parseExpr();
      _skipSpaces();
      if (_pos >= _src.length || _src[_pos] != ')') {
        throw const FormatException('缺少右括号 ")"');
      }
      _pos++;
      return '($inner)';
    }

    // LaTeX 命令：以 '\' 开头
    if (c == r'\') {
      return _parseCommand();
    }

    // 字母（变量名，如 x、e）
    if (_isAlpha(c)) {
      var j = _pos;
      while (j < _src.length && _isAlpha(_src[j])) {
        j++;
      }
      final name = _src.substring(_pos, j);
      _pos = j;
      return name;
    }

    // 一元负号
    if (c == '-') {
      _pos++;
      final operand = parseBase();
      return '-$operand';
    }

    throw FormatException('未支持的字符 "$c" 于位置 $_pos');
  }

  /// 解析数字（含小数点与科学计数法的数字部分）。
  String _parseNumber() {
    final start = _pos;
    while (_pos < _src.length &&
        (_isDigit(_src[_pos]) || _src[_pos] == '.')) {
      _pos++;
    }
    return _src.substring(start, _pos);
  }

  /// 解析 LaTeX 命令：`\xxx` 或 `\xxx{args}`。
  String _parseCommand() {
    // 消费 '\'
    _pos++;
    if (_pos >= _src.length) {
      throw const FormatException('单独的反斜杠 "\\"');
    }

    // 命令名：字母序列（LaTeX 命令只由字母组成；\\、\,、\; 等是单字符命令）
    final start = _pos;
    while (_pos < _src.length && _isAlpha(_src[_pos])) {
      _pos++;
    }
    final name = _pos > start ? _src.substring(start, _pos) : '';

    if (name.isEmpty) {
      // 单字符命令（如 \\, \,）；本项目不支持，转义失败
      final ch = _src[_pos];
      throw FormatException('未支持的 LaTeX 命令 "\\$ch"');
    }

    switch (name) {
      case 'pi':
        return 'pi';
      case 'frac':
        // \frac{a}{b} → a/b
        final num = _parseBracedArg();
        final den = _parseBracedArg();
        return '$num/$den';
      case 'sqrt':
        // \sqrt{x} → sqrt(x)
        final arg = _parseBracedArg();
        return 'sqrt($arg)';
      case 'left':
        // \left( 或 \left[
        _skipSpaces();
        if (_pos >= _src.length) {
          throw const FormatException(r'\left 后缺少括号');
        }
        final ch = _src[_pos];
        _pos++;
        if (ch == '(') {
          final inner = parseExpr();
          _skipSpaces();
          // 期望 \right)
          if (!_matchCommand('right')) {
            throw const FormatException(r'\left( 缺少 \right)');
          }
          _skipSpaces();
          if (_pos >= _src.length || _src[_pos] != ')') {
            throw const FormatException(r'\left( 缺少右括号 ")"');
          }
          _pos++;
          return '($inner)';
        } else if (ch == '[') {
          final inner = parseExpr();
          _skipSpaces();
          if (!_matchCommand('right')) {
            throw const FormatException(r'\left[ 缺少 \right]');
          }
          _skipSpaces();
          if (_pos >= _src.length || _src[_pos] != ']') {
            throw const FormatException(r'\left[ 缺少右中括号 "]"');
          }
          _pos++;
          return '($inner)'; // 计算器表达式统一用 ()
        } else {
          throw FormatException(r'不支持的 \left 配对字符: "$ch"');
        }
      case 'right':
        throw const FormatException(r'孤立的 \right 命令');
      case 'cdot':
      case 'times':
        // 这两个命令应在 parseTerm 中处理；若走到这里说明位置不对
        throw FormatException('命令 "\\$name" 出现在非法位置');
      case 'div':
        throw const FormatException(r'命令 "\div" 出现在非法位置');
      case 'text':
      case 'mathrm':
      case 'mathit':
      case 'mathbf':
        // \text{...} 等文本命令：取花括号内原样内容
        final arg = _parseBracedArg();
        return arg;
      default:
        throw FormatException('未支持的 LaTeX 命令 "\\$name"');
    }
  }

  /// 解析 `{expr}` 形式的参数，返回内部表达式（已去花括号）。
  String _parseBracedArg() {
    _skipSpaces();
    if (_pos >= _src.length || _src[_pos] != '{') {
      throw const FormatException('命令参数缺少左花括号 "{"');
    }
    _pos++; // 消费 '{'
    final inner = parseExpr();
    _skipSpaces();
    if (_pos >= _src.length || _src[_pos] != '}') {
      throw const FormatException('命令参数缺少右花括号 "}"');
    }
    _pos++; // 消费 '}'
    return inner;
  }

  // ── 辅助方法 ──────────────────────────────────────────

  void _skipSpaces() {
    while (_pos < _src.length &&
        (_src[_pos] == ' ' ||
            _src[_pos] == '\t' ||
            _src[_pos] == '\n' ||
            _src[_pos] == '\r')) {
      _pos++;
    }
  }

  String? _peek() => _pos < _src.length ? _src[_pos] : null;

  bool _match(String ch) {
    if (_pos < _src.length && _src[_pos] == ch) {
      _pos++;
      return true;
    }
    return false;
  }

  /// 尝试匹配 `\name` 命令；成功则消费并返回 true。
  bool _matchCommand(String name) {
    if (_pos >= _src.length || _src[_pos] != r'\') return false;
    final savedPos = _pos;
    _pos++; // 消费 '\'
    final start = _pos;
    while (_pos < _src.length && _isAlpha(_src[_pos])) {
      _pos++;
    }
    final actual = _src.substring(start, _pos);
    if (actual == name) {
      return true;
    }
    // 回滚
    _pos = savedPos;
    return false;
  }

  bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

  bool _isAlpha(String c) {
    final code = c.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }
}
