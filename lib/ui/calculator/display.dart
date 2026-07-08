import 'package:flutter/material.dart';

import '../../core/calculator/math_renderer.dart';

/// 计算器显示区组件
///
/// 上方显示表达式，下方显示计算结果。表达式区使用 MathRenderer 进行
/// 自然书写（LaTeX）渲染，解析失败时回退为纯 Text。
class CalculatorDisplay extends StatelessWidget {
  const CalculatorDisplay({
    super.key,
    required this.expression,
    required this.result,
    this.isError = false,
  });

  /// 当前表达式字符串
  final String expression;

  /// 当前结果字符串（可为空，表示尚未计算）
  final String result;

  /// 是否为错误结果
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dimColor = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: MathRenderer.buildWidget(
              expression,
              textStyle: TextStyle(fontSize: 24, color: dimColor),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              result,
              maxLines: 1,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: isError ? theme.colorScheme.error : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
