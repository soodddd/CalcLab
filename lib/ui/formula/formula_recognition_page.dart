import 'package:flutter/material.dart';

import '../../core/ai/formula_recognizer.dart';
import '../../core/calculator/math_renderer.dart';

/// 公式识别页面
///
/// 用户粘贴或选择示例 LaTeX，由 [LocalFormulaRecognizer] 本地解析为
/// 计算器表达式，预览渲染结果后可一键送回上层计算器。
class FormulaRecognitionPage extends StatefulWidget {
  const FormulaRecognitionPage({super.key});

  @override
  State<FormulaRecognitionPage> createState() => _FormulaRecognitionPageState();
}

class _FormulaRecognitionPageState extends State<FormulaRecognitionPage> {
  final TextEditingController _inputController = TextEditingController();
  FormulaRecognitionResult? _result;
  bool _isLoading = false;

  final FormulaRecognizer _recognizer = const LocalFormulaRecognizer();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  /// 执行识别。
  ///
  /// 输入为空时仅提示并不调用 recognize；否则异步识别并更新状态。
  Future<void> _recognize() async {
    final input = _inputController.text.trim();
    // 在 await 前捕获 messenger，避免异步间隙 context 失效
    final messenger = ScaffoldMessenger.of(context);
    if (input.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请输入 LaTeX 公式')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _recognizer.recognize(input);
      if (!mounted) return;
      setState(() => _result = result);
      if (!result.isSuccess) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.explanation)));
      }
    } on ArgumentError {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请输入 LaTeX 公式')));
    } catch (e) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('识别失败：$e')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 选择示例公式：填入输入框并立即触发识别。
  void _pickSample(String formula) {
    _inputController.text = formula;
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: formula.length),
    );
    _recognize();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final inputText = _inputController.text;

    return Scaffold(
      appBar: AppBar(title: const Text('公式识别')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 输入框
          TextField(
            controller: _inputController,
            maxLines: 3,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: r'粘贴 LaTeX 公式，如 \frac{1}{2}',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          // 示例公式区
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: LocalFormulaRecognizer.sampleFormulas
                .map(
                  (f) => ActionChip(
                    label: Text(f),
                    onPressed: () => _pickSample(f),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          // 识别按钮
          FilledButton.icon(
            onPressed: _isLoading ? null : _recognize,
            icon: const Icon(Icons.search),
            label: const Text('识别'),
          ),
          const SizedBox(height: 16),
          // 预览区
          Text('公式预览', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: inputText.isEmpty
                ? const Text('（暂无输入）')
                : MathRenderer.buildWidget(inputText),
          ),
          const SizedBox(height: 16),
          // 转换结果区
          Text('转换结果', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          if (result != null && result.isSuccess)
            SelectableText(
              result.expression,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
            )
          else if (result != null && !result.isSuccess)
            Text(
              result.explanation,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else
            const Text('点击「识别」按钮进行转换'),
          const SizedBox(height: 16),
          // 送入计算器按钮
          FilledButton.icon(
            onPressed: (result != null && result.isSuccess)
                ? () => Navigator.pop(context, result.expression)
                : null,
            icon: const Icon(Icons.send),
            label: const Text('送入计算器'),
          ),
        ],
      ),
    );
  }
}
