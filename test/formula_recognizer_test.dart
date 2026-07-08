import 'package:calclab/core/ai/formula_recognizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalFormulaRecognizer', () {
    final recognizer = const LocalFormulaRecognizer();

    test('识别成功 \\frac{1}{2}', () async {
      final result = await recognizer.recognize(r'\frac{1}{2}');
      expect(result.isSuccess, isTrue);
      expect(result.expression, '1/2');
      expect(result.confidence, 1.0);
      expect(result.latex, r'\frac{1}{2}');
      expect(result.explanation, isNotEmpty);
    });

    test('识别成功 \\sqrt{2}', () async {
      final result = await recognizer.recognize(r'\sqrt{2}');
      expect(result.isSuccess, isTrue);
      expect(result.expression, 'sqrt(2)');
    });

    test('识别成功 \\pi', () async {
      final result = await recognizer.recognize(r'\pi');
      expect(result.isSuccess, isTrue);
      expect(result.expression, 'pi');
    });

    test('识别成功 2^{10}', () async {
      final result = await recognizer.recognize(r'2^{10}');
      expect(result.isSuccess, isTrue);
      expect(result.expression, '2^10');
    });

    test('识别成功 \\frac{\\sqrt{2}}{2}', () async {
      final result = await recognizer.recognize(r'\frac{\sqrt{2}}{2}');
      expect(result.isSuccess, isTrue);
      expect(result.expression, 'sqrt(2)/2');
    });

    test('空输入抛 ArgumentError', () async {
      expect(() => recognizer.recognize(''), throwsArgumentError);
      expect(() => recognizer.recognize('   '), throwsArgumentError);
    });

    test('不支持的 LaTeX 返回 confidence=0', () async {
      final result =
          await recognizer.recognize(r'\begin{matrix}1&2\\3&4\end{matrix}');
      expect(result.isSuccess, isFalse);
      expect(result.confidence, 0.0);
      expect(result.expression, isEmpty);
      expect(result.explanation, contains('LaTeX 解析失败'));
    });

    test('不支持命令 \\sum 返回 confidence=0', () async {
      final result = await recognizer.recognize(r'\sum_{i=1}^{n} i');
      expect(result.isSuccess, isFalse);
      expect(result.confidence, 0.0);
    });

    test('createDefaultRecognizer 返回 LocalFormulaRecognizer', () {
      final r = createDefaultRecognizer();
      expect(r, isA<LocalFormulaRecognizer>());
    });

    test('sampleFormulas 至少 5 条', () {
      expect(LocalFormulaRecognizer.sampleFormulas.length,
          greaterThanOrEqualTo(5));
    });

    test('sampleFormulas 中每条都能识别成功', () async {
      for (final formula in LocalFormulaRecognizer.sampleFormulas) {
        final result = await recognizer.recognize(formula);
        expect(result.isSuccess, isTrue,
            reason: '示例公式 "$formula" 识别失败：${result.explanation}');
      }
    });

    test('recognize 是异步方法（返回 Future）', () {
      final future = recognizer.recognize(r'\pi');
      expect(future, isA<Future<FormulaRecognitionResult>>());
    });
  });
}
