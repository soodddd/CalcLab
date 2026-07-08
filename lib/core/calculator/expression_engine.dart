import 'dart:math' as math;

/// 表达式求值异常。
class ExpressionException implements Exception {
  final String message;
  ExpressionException(this.message);

  @override
  String toString() => 'ExpressionException: $message';
}

/// 表达式求值引擎。
///
/// 支持四则运算（`+ - * /`）、幂运算（`^`，右结合）、括号、常数 `π`/`pi`/`e`、
/// 函数 `sin cos tan asin acos atan log ln sqrt exp abs fact`、后缀阶乘 `!`，
/// 以及隐式乘法（如 `2π`、`3(4+5)`、`2sin(30)`）。
class ExpressionEngine {
  const ExpressionEngine();

  /// 解析并计算 [expression]。
  ///
  /// [angleMode] 为 `true` 时三角函数输入按角度、反三角函数输出按角度；
  /// 否则一律按弧度（默认）。
  double evaluate(String expression, {bool angleMode = false}) {
    final tokens = _tokenize(expression);
    if (tokens.isEmpty) {
      throw ExpressionException('表达式为空');
    }
    return _Parser(tokens, angleMode: angleMode).parse();
  }
}

// ─── 内部实现 ───────────────────────────────────────────────────────────

const _functions = <String>{
  'sin', 'cos', 'tan', 'asin', 'acos', 'atan',
  'log', 'ln', 'sqrt', 'exp', 'abs', 'fact',
};

bool _isFunction(String s) => _functions.contains(s);

enum _TokenType { number, ident, op, lparen, rparen, comma }

class _Token {
  final _TokenType type;
  final String value;
  const _Token(this.type, this.value);
}

/// 将输入字符串转换为 token 列表，处理符号替换（`π`→`pi`、`×`→`*`、`÷`→`/`、
/// `−` U+2212→`-`）与隐式乘法插入。
List<_Token> _tokenize(String input) {
  final s = input
      .replaceAll('π', 'pi')
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-'); // U+2212 MINUS SIGN → ASCII '-'

  final tokens = <_Token>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == ' ' || c == '\t' || c == '\n' || c == '\r') {
      i++;
      continue;
    }
    if (_isDigit(c) || c == '.') {
      var j = i;
      while (j < s.length && (_isDigit(s[j]) || s[j] == '.')) {
        j++;
      }
      // 支持科学计数法：[eE][+-]?digits
      if (j < s.length && (s[j] == 'e' || s[j] == 'E')) {
        final savedJ = j;
        j++;
        if (j < s.length && (s[j] == '+' || s[j] == '-')) j++;
        // 仅当下一段是数字时才视为科学计数法；否则可能是 sin(e) 之类的隐式乘法
        if (j < s.length && _isDigit(s[j])) {
          while (j < s.length && _isDigit(s[j])) {
            j++;
          }
        } else {
          j = savedJ;
        }
      }
      final numStr = s.substring(i, j);
      if (double.tryParse(numStr) == null) {
        throw ExpressionException('无效数字: "$numStr"');
      }
      tokens.add(_Token(_TokenType.number, numStr));
      i = j;
    } else if (_isAlpha(c)) {
      var j = i;
      while (j < s.length && _isAlphaNum(s[j])) {
        j++;
      }
      tokens.add(_Token(_TokenType.ident, s.substring(i, j)));
      i = j;
    } else {
      switch (c) {
        case '+':
        case '-':
        case '*':
        case '/':
        case '^':
        case '!':
          tokens.add(_Token(_TokenType.op, c));
        case '(':
          tokens.add(_Token(_TokenType.lparen, c));
        case ')':
          tokens.add(_Token(_TokenType.rparen, c));
        case ',':
          tokens.add(_Token(_TokenType.comma, c));
        default:
          throw ExpressionException('非法字符: "$c"');
      }
      i++;
    }
  }
  return _insertImplicitMult(tokens);
}

/// 在需要隐式乘法的位置插入 `*`。
///
/// 规则：当前 token 结束一个值（数字、右括号、`!`、常量标识符）且下一个 token
/// 开始一个值（数字、标识符、左括号）时插入 `*`。函数名后跟 `(` 视为函数调用，
/// 不插入。
List<_Token> _insertImplicitMult(List<_Token> tokens) {
  final result = <_Token>[];
  for (var i = 0; i < tokens.length; i++) {
    result.add(tokens[i]);
    if (i + 1 >= tokens.length) break;
    final cur = tokens[i];
    final next = tokens[i + 1];

    final curEndsValue = cur.type == _TokenType.number ||
        cur.type == _TokenType.rparen ||
        (cur.type == _TokenType.op && cur.value == '!') ||
        (cur.type == _TokenType.ident && !_isFunction(cur.value));
    final nextStartsValue = next.type == _TokenType.number ||
        next.type == _TokenType.ident ||
        next.type == _TokenType.lparen;

    if (curEndsValue && nextStartsValue) {
      result.add(const _Token(_TokenType.op, '*'));
    }
  }
  return result;
}

bool _isDigit(String c) {
  final code = c.codeUnitAt(0);
  return code >= 48 && code <= 57; // '0'..'9'
}

bool _isAlpha(String c) {
  final code = c.codeUnitAt(0);
  return (code >= 65 && code <= 90) || // 'A'..'Z'
      (code >= 97 && code <= 122) || // 'a'..'z'
      c == '_';
}

bool _isAlphaNum(String c) => _isAlpha(c) || _isDigit(c);

/// 递归下降解析器。
///
/// 文法（优先级从低到高，一元负号优先级低于幂运算，与教科书约定一致）：
/// ```
/// expression := term (('+' | '-') term)*
/// term       := factor (('*' | '/') factor)*
/// factor     := '-' factor | power          // 一元负号
/// power      := postfix ('^' factor)?       // 右结合
/// postfix    := primary ('!')*
/// primary    := number | const | func '(' args ')' | '(' expression ')'
/// ```
class _Parser {
  _Parser(this.tokens, {required this.angleMode});

  static const int _maxDepth = 200;

  final List<_Token> tokens;
  final bool angleMode;
  var _pos = 0;
  var _depth = 0;

  double parse() {
    final result = _parseExpression();
    if (_pos < tokens.length) {
      throw ExpressionException('多余的 token: "${tokens[_pos].value}"');
    }
    return result;
  }

  _Token? get _current => _pos < tokens.length ? tokens[_pos] : null;

  bool _is(_TokenType type, [String? value]) {
    final c = _current;
    if (c == null || c.type != type) return false;
    return value == null || c.value == value;
  }

  double _parseExpression() {
    var result = _parseTerm();
    while (_is(_TokenType.op, '+') || _is(_TokenType.op, '-')) {
      final op = _current!.value;
      _pos++;
      final right = _parseTerm();
      result = op == '+' ? result + right : result - right;
    }
    return result;
  }

  double _parseTerm() {
    var result = _parseFactor();
    while (_is(_TokenType.op, '*') || _is(_TokenType.op, '/')) {
      final op = _current!.value;
      _pos++;
      final right = _parseFactor();
      if (op == '*') {
        result = result * right;
      } else {
        if (right == 0) {
          throw ExpressionException('除以零');
        }
        result = result / right;
      }
    }
    return result;
  }

  double _parseFactor() {
    if (_is(_TokenType.op, '-')) {
      _pos++;
      return -_parseFactor();
    }
    return _parsePower();
  }

  double _parsePower() {
    final base = _parsePostfix();
    if (_is(_TokenType.op, '^')) {
      _pos++;
      final exponent = _parseFactor(); // 右结合：递归调用 factor 允许 -2^-3
      final result = math.pow(base, exponent).toDouble();
      if (result.isNaN || result.isInfinite) {
        throw ExpressionException(
            '幂运算结果无效（base=$base, exponent=$exponent）');
      }
      return result;
    }
    return base;
  }

  double _parsePostfix() {
    var result = _parsePrimary();
    while (_is(_TokenType.op, '!')) {
      _pos++;
      result = _factorial(result);
    }
    return result;
  }

  double _parsePrimary() {
    if (_depth++ > _maxDepth) {
      throw ExpressionException('表达式嵌套过深（超过 $_maxDepth 层）');
    }
    try {
      final c = _current;
      if (c == null) {
        throw ExpressionException('表达式不完整');
      }

      if (c.type == _TokenType.number) {
        _pos++;
        return double.parse(c.value);
      }

      if (c.type == _TokenType.lparen) {
        _pos++;
        final result = _parseExpression();
        if (!_is(_TokenType.rparen)) {
          throw ExpressionException('缺少右括号');
        }
        _pos++;
        return result;
      }

      if (c.type == _TokenType.ident) {
        _pos++;
        final name = c.value;

        // 常数
        if (name == 'pi') return math.pi;
        if (name == 'e') return math.e;

        // 函数
        if (_isFunction(name)) {
          if (!_is(_TokenType.lparen)) {
            throw ExpressionException('函数 "$name" 后缺少 "("');
          }
          _pos++;
          final args = <double>[];
          if (!_is(_TokenType.rparen)) {
            args.add(_parseExpression());
            while (_is(_TokenType.comma)) {
              _pos++;
              args.add(_parseExpression());
            }
          }
          if (!_is(_TokenType.rparen)) {
            throw ExpressionException('函数 "$name" 缺少右括号');
          }
          _pos++;
          return _callFunction(name, args);
        }

        throw ExpressionException('未知标识符: "$name"');
      }

      throw ExpressionException('意外的 token: "${c.value}"');
    } finally {
      _depth--;
    }
  }

  double _callFunction(String name, List<double> args) {
    switch (name) {
      case 'sin':
        _checkArgs(name, args, 1);
        return math.sin(_toRadians(args[0]));
      case 'cos':
        _checkArgs(name, args, 1);
        return math.cos(_toRadians(args[0]));
      case 'tan':
        _checkArgs(name, args, 1);
        return math.tan(_toRadians(args[0]));
      case 'asin':
        _checkArgs(name, args, 1);
        if (args[0] < -1 || args[0] > 1) {
          throw ExpressionException('asin 要求参数在 [-1, 1] 范围内');
        }
        return _fromRadians(math.asin(args[0]));
      case 'acos':
        _checkArgs(name, args, 1);
        if (args[0] < -1 || args[0] > 1) {
          throw ExpressionException('acos 要求参数在 [-1, 1] 范围内');
        }
        return _fromRadians(math.acos(args[0]));
      case 'atan':
        _checkArgs(name, args, 1);
        return _fromRadians(math.atan(args[0]));
      case 'log': // log10
        _checkArgs(name, args, 1);
        if (args[0] <= 0) {
          throw ExpressionException('log 要求正数参数');
        }
        return math.log(args[0]) / math.ln10;
      case 'ln': // 自然对数
        _checkArgs(name, args, 1);
        if (args[0] <= 0) {
          throw ExpressionException('ln 要求正数参数');
        }
        return math.log(args[0]);
      case 'sqrt':
        _checkArgs(name, args, 1);
        if (args[0] < 0) {
          throw ExpressionException('sqrt 要求非负参数');
        }
        return math.sqrt(args[0]);
      case 'exp':
        _checkArgs(name, args, 1);
        final r = math.exp(args[0]);
        if (r.isInfinite) {
          throw ExpressionException('exp 结果溢出');
        }
        return r;
      case 'abs':
        _checkArgs(name, args, 1);
        return args[0].abs();
      case 'fact':
        _checkArgs(name, args, 1);
        return _factorial(args[0]);
      default:
        throw ExpressionException('未知函数: "$name"');
    }
  }

  /// 角度模式下把输入角度转弧度；弧度模式下原样返回。
  double _toRadians(double x) => angleMode ? x * math.pi / 180.0 : x;

  /// 角度模式下把弧度结果转角度；弧度模式下原样返回。
  double _fromRadians(double x) => angleMode ? x * 180.0 / math.pi : x;

  void _checkArgs(String name, List<double> args, int expected) {
    if (args.length != expected) {
      throw ExpressionException(
          '"$name" 需要 $expected 个参数，实际 ${args.length} 个');
    }
  }

  /// 阶乘：仅支持非负整数，且 n ≤ 170（170! 接近 double 上限）。
  double _factorial(double n) {
    if (n < 0 || n != n.truncateToDouble()) {
      throw ExpressionException('阶乘要求非负整数，得到 $n');
    }
    final k = n.toInt();
    if (k > 170) {
      throw ExpressionException('阶乘溢出（最大支持 170，得到 $k）');
    }
    var result = 1.0;
    for (var i = 2; i <= k; i++) {
      result *= i;
    }
    return result;
  }
}
