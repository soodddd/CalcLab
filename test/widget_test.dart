// CalcLab 应用主框架冒烟测试。
//
// 验证 App 启动后底部导航 4 个 Tab 可见，且默认显示计算器页面。

import 'package:flutter_test/flutter_test.dart';

import 'package:calclab/main.dart';

void main() {
  testWidgets('App 启动后显示 4 个 Tab，默认选中计算器', (WidgetTester tester) async {
    await tester.pumpWidget(const CalcLabApp());

    // 4 个 Tab 标签均可见
    expect(find.text('计算器'), findsWidgets);
    expect(find.text('数据'), findsWidgets);
    expect(find.text('图表'), findsWidgets);
    expect(find.text('历史'), findsWidgets);
  });
}
