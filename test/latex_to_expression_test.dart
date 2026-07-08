import 'package:calclab/core/calculator/latex_to_expression.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LatexToExpression', () {
    test('空输入抛 ArgumentError', () {
      expect(() => LatexToExpression.convert(''), throwsArgumentError);
      expect(() => LatexToExpression.convert('   '), throwsArgumentError);
    });

    test('分数转换 \\frac{1}{2}', () {
      expect(LatexToExpression.convert(r'\frac{1}{2}'), '1/2');
    });

    test('根号转换 \\sqrt{2}', () {
      expect(LatexToExpression.convert(r'\sqrt{2}'), 'sqrt(2)');
    });

    test('幂运算转换 x^{2}', () {
      expect(LatexToExpression.convert(r'x^{2}'), 'x^2');
    });

    test('常数与运算符转换 \\pi \\times 2', () {
      expect(LatexToExpression.convert(r'\pi \times 2'), 'pi*2');
    });

    test('括号转换 \\left(1+2\\right)', () {
      expect(LatexToExpression.convert(r'\left(1+2\right)'), '(1+2)');
    });

    test('除法命令 \\div', () {
      expect(LatexToExpression.convert(r'6 \div 2'), '6/2');
    });

    test('点乘命令 \\cdot', () {
      expect(LatexToExpression.convert(r'2 \cdot 3'), '2*3');
    });

    test('隐式乘法 2\\pi', () {
      expect(LatexToExpression.convert(r'2\pi'), '2*pi');
    });

    test('隐式乘法 2x', () {
      expect(LatexToExpression.convert(r'2x'), '2*x');
    });

    test('隐式乘法 2(3+4)', () {
      expect(LatexToExpression.convert(r'2(3+4)'), '2*(3+4)');
    });

    test('复杂表达式 \\frac{\\sqrt{2}}{2}', () {
      expect(LatexToExpression.convert(r'\frac{\sqrt{2}}{2}'), 'sqrt(2)/2');
    });

    test('混合表达式 \\frac{1}{2} + \\frac{1}{3}', () {
      expect(LatexToExpression.convert(r'\frac{1}{2} + \frac{1}{3}'),
          '1/2+1/3');
    });

    test('纯数字透传', () {
      expect(LatexToExpression.convert('42'), '42');
    });

    test('简单加法 1+2', () {
      expect(LatexToExpression.convert('1+2'), '1+2');
    });

    test('幂运算单字符指数 x^2', () {
      expect(LatexToExpression.convert('x^2'), 'x^2');
    });

    test('文本命令 \\text{abc}', () {
      expect(LatexToExpression.convert(r'\text{abc}'), 'abc');
    });

    test('不支持命令 \\begin{matrix} 抛 FormatException', () {
      expect(
        () => LatexToExpression.convert(
            r'\begin{matrix}1&2\\3&4\end{matrix}'),
        throwsA(isA<FormatException>()),
      );
    });

    test('不支持命令 \\sum 抛 FormatException', () {
      expect(
        () => LatexToExpression.convert(r'\sum_{i=1}^{n} i'),
        throwsA(isA<FormatException>()),
      );
    });

    test('不支持命令 \\int 抛 FormatException', () {
      expect(
        () => LatexToExpression.convert(r'\int_{0}^{1} x dx'),
        throwsA(isA<FormatException>()),
      );
    });

    test('花括号分组 {1+2}', () {
      expect(LatexToExpression.convert('{1+2}'), '1+2');
    });

    test('嵌套分数 \\frac{\\frac{1}{2}}{3}', () {
      expect(LatexToExpression.convert(r'\frac{\frac{1}{2}}{3}'), '1/2/3');
    });

    test('一元负号 -5', () {
      expect(LatexToExpression.convert('-5'), '-5');
    });

    test('减法 5-3', () {
      expect(LatexToExpression.convert('5-3'), '5-3');
    });
  });
}
