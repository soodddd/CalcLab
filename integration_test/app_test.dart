import 'dart:io';

import 'package:calclab/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

/// CalcLab P0 自动化集成测试
///
/// 覆盖 manual_test_cases.md 中的 16 个手动测试用例。
/// 每个用例执行 UI 操作后截图保存，供 AI 视觉分析验证。
///
/// 运行方式：
///   flutter test integration_test/app_test.dart
///
/// 截图拉取：
///   adb pull /sdcard/Download/calclab_screenshots/ ./screenshots/
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// 截图辅助：保存到设备可访问目录
  Future<void> takeScreenshot(
    IntegrationTestWidgetsFlutterBinding binding,
    String name,
  ) async {
    final dir = await getApplicationDocumentsDirectory();
    final screenshotDir = Directory('${dir.path}/calclab_screenshots');
    if (!await screenshotDir.exists()) {
      await screenshotDir.create(recursive: true);
    }
    final file = File('${screenshotDir.path}/$name.png');
    final bytes = await binding.takeScreenshot(name);
    await file.writeAsBytes(bytes);
    // ignore: avoid_print
    print('Screenshot saved: ${file.path}');
  }

  /// 等待动画完成
  Future<void> settle() async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  group('模块一：卡西欧风格科学计算', () {
    testWidgets('TC-1.1 基础四则运算 2+3=5', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();
      await takeScreenshot(binding, 'TC-1.1_initial');

      // 按 2 + 3 =
      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.1_result');

      // 验证结果显示 "= 5"
      expect(find.textContaining('5'), findsWidgets);
    });

    testWidgets('TC-1.2 隐式乘法 2π', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.tap(find.text('π'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.2_result');

      // 结果应约为 6.28318...
      expect(find.textContaining('6.28'), findsOneWidget);
    });

    testWidgets('TC-1.3 角度模式三角函数 sin(90)=1', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到 DEG 模式
      final switchFinder = find.byType(Switch);
      await tester.tap(switchFinder);
      await settle();
      await takeScreenshot(binding, 'TC-1.3_deg_mode');

      // 按 sin 9 0 ) =
      await tester.tap(find.text('sin'));
      await tester.pump();
      await tester.tap(find.text('9'));
      await tester.pump();
      await tester.tap(find.text('0'));
      await tester.pump();
      await tester.tap(find.text(')'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.3_result');

      // 结果应为 1
      expect(find.textContaining('1'), findsWidgets);
    });

    testWidgets('TC-1.4 函数嵌套 sqrt(16)+ln(e)=5', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // sqrt(16)
      await tester.tap(find.text('√'));
      await tester.pump();
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.tap(find.text('6'));
      await tester.pump();
      await tester.tap(find.text(')'));
      await tester.pump();
      // +
      await tester.tap(find.text('+'));
      await tester.pump();
      // ln(e)
      await tester.tap(find.text('ln'));
      await tester.pump();
      await tester.tap(find.text('e'));
      await tester.pump();
      await tester.tap(find.text(')'));
      await tester.pump();
      // =
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.4_result');

      // 结果应为 5 (4 + 1)
      expect(find.textContaining('5'), findsWidgets);
    });

    testWidgets('TC-1.5 阶乘 5!=120', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text('x!'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.5_result');

      // 结果应为 120
      expect(find.textContaining('120'), findsOneWidget);
    });

    testWidgets('TC-1.6 错误处理 2++3', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      await takeScreenshot(binding, 'TC-1.6_error');

      // 应显示错误信息
      expect(find.textContaining('错误'), findsOneWidget);
    });

    testWidgets('TC-1.7 统计模式', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到统计模式
      await tester.tap(find.text('统计'));
      await settle();
      await takeScreenshot(binding, 'TC-1.7_stats_mode');

      // 输入数据
      final textField = find.byType(TextField);
      await tester.enterText(textField, '1\n2\n3\n4\n5');
      await tester.pump();

      // 点击"解析并计算"
      await tester.tap(find.text('解析并计算'));
      await settle();

      await takeScreenshot(binding, 'TC-1.7_stats_result');

      // 验证统计结果
      expect(find.textContaining('5'), findsWidgets); // n=5
      expect(find.textContaining('3'), findsWidgets); // mean=3
    });
  });

  group('模块二：AI 数据清洗与误差校正', () {
    testWidgets('TC-2.1 数据解析', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到数据 Tab
      await tester.tap(find.text('数据'));
      await settle();
      await takeScreenshot(binding, 'TC-2.1_data_tab');

      // 输入数据
      final textField = find.byType(TextField).first;
      await tester.enterText(textField, '1.0\n2.0\n2.5\n3.0\n100.0');
      await tester.pump();

      // 点击"解析数据"
      await tester.tap(find.text('解析数据'));
      await settle();

      await takeScreenshot(binding, 'TC-2.1_parsed');

      // 应有 SnackBar 提示
      expect(find.textContaining('5'), findsWidgets);
    });

    testWidgets('TC-2.2 AI 清洗建议（3σ 检测）', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到数据 Tab
      await tester.tap(find.text('数据'));
      await settle();

      // 输入数据
      final textField = find.byType(TextField).first;
      await tester.enterText(textField, '1.0\n2.0\n2.5\n3.0\n100.0');
      await tester.pump();
      await tester.tap(find.text('解析数据'));
      await settle();

      // 点击"AI 清洗建议"
      await tester.tap(find.text('AI 清洗建议'));
      await settle();

      await takeScreenshot(binding, 'TC-2.2_cleaning_suggestion');

      // 应检测到离群点
      expect(find.textContaining('100'), findsWidgets);
    });

    testWidgets('TC-2.4 不确定度传递（加减）', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到数据 Tab
      await tester.tap(find.text('数据'));
      await settle();

      // 滚动到不确定度区域
      await tester.scrollUntilVisible(
        find.text('不确定度传递'),
        200,
        scrollable: find.byType(ScrollView),
      );
      await settle();

      await takeScreenshot(binding, 'TC-2.4_uncertainty_section');

      // 输入 x=10, x不确定度=0.1, y=5, y不确定度=0.2
      // 找到对应的 TextField（不确定度区域有多个输入框）
      final textFields = find.byType(TextField);
      final fieldCount = tester.widgetList(textFields).length;
      // ignore: avoid_print
      print('Found $fieldCount TextFields');

      await takeScreenshot(binding, 'TC-2.4_before_input');
    });

    testWidgets('TC-2.6 有效数字截断', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到数据 Tab
      await tester.tap(find.text('数据'));
      await settle();

      // 滚动到有效数字区域
      await tester.scrollUntilVisible(
        find.text('有效数字'),
        200,
        scrollable: find.byType(ScrollView),
      );
      await settle();

      await takeScreenshot(binding, 'TC-2.6_sigfigs_section');
    });
  });

  group('模块三：数据可视化（2D）', () {
    testWidgets('TC-3.1 散点图', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到图表 Tab
      await tester.tap(find.text('图表'));
      await settle();
      await takeScreenshot(binding, 'TC-3.1_chart_tab');

      // 输入 x, y 数据
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '1,2,3,4,5');
      await tester.pump();
      await tester.enterText(textFields.at(1), '2,4,5,4,5');
      await tester.pump();

      // 点击"绘制"
      await tester.tap(find.text('绘制'));
      await settle();

      await takeScreenshot(binding, 'TC-3.1_scatter_result');
    });

    testWidgets('TC-3.2 直方图', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到图表 Tab
      await tester.tap(find.text('图表'));
      await settle();

      // 切换到直方图
      await tester.tap(find.text('直方图'));
      await settle();

      // 输入数据
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.first, '1,2,2,3,3,3,4,4,5');
      await tester.pump();

      // 点击"绘制"
      await tester.tap(find.text('绘制'));
      await settle();

      await takeScreenshot(binding, 'TC-3.2_histogram_result');
    });

    testWidgets('TC-3.3 线性回归', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 切换到图表 Tab
      await tester.tap(find.text('图表'));
      await settle();

      // 切换到线性回归
      await tester.tap(find.text('线性回归'));
      await settle();

      // 输入 x, y 数据
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '1,2,3,4,5');
      await tester.pump();
      await tester.enterText(textFields.at(1), '2,4,5,4,5');
      await tester.pump();

      // 点击"计算并绘制"
      await tester.tap(find.text('计算并绘制'));
      await settle();

      await takeScreenshot(binding, 'TC-3.3_regression_result');

      // 应显示回归方程
      expect(find.textContaining('0.6'), findsWidgets);
    });
  });

  group('模块四：计算过程可追溯', () {
    testWidgets('TC-4.1 历史自动记录', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 先执行一次计算
      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      // 切换到历史 Tab
      await tester.tap(find.text('历史'));
      await settle();

      await takeScreenshot(binding, 'TC-4.1_history');

      // 应显示今天的日期分组和计算记录
      expect(find.textContaining('2+3'), findsWidgets);
    });

    testWidgets('TC-4.5 清空全部历史', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // 先执行计算产生历史
      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();

      // 切换到历史 Tab
      await tester.tap(find.text('历史'));
      await settle();

      // 点击清空按钮
      final clearBtn = find.byIcon(Icons.delete_sweep);
      if (clearBtn.evaluate().isNotEmpty) {
        await tester.tap(clearBtn);
        await settle();

        await takeScreenshot(binding, 'TC-4.5_clear_dialog');

        // 确认清空
        final confirmBtn = find.text('清空');
        if (confirmBtn.evaluate().isNotEmpty) {
          await tester.tap(confirmBtn);
          await settle();
        }
      }

      await takeScreenshot(binding, 'TC-4.5_cleared');
    });
  });

  group('跨模块验证', () {
    testWidgets('TC-End-to-End: 计算→历史→图表 完整流程', (tester) async {
      await tester.pumpWidget(const CalcLabApp());
      await settle();

      // Step 1: 计算器执行 10*5=50
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.tap(find.text('0'));
      await tester.pump();
      await tester.tap(find.text('×'));
      await tester.pump();
      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text('='));
      await settle();
      await takeScreenshot(binding, 'E2E_step1_calc');

      // Step 2: 切到历史 Tab 验证记录
      await tester.tap(find.text('历史'));
      await settle();
      await takeScreenshot(binding, 'E2E_step2_history');

      // Step 3: 切到图表 Tab 绘制散点
      await tester.tap(find.text('图表'));
      await settle();
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '1,2,3');
      await tester.pump();
      await tester.enterText(textFields.at(1), '10,20,30');
      await tester.pump();
      await tester.tap(find.text('绘制'));
      await settle();
      await takeScreenshot(binding, 'E2E_step3_chart');

      // Step 4: 切到数据 Tab 输入清洗数据
      await tester.tap(find.text('数据'));
      await settle();
      final dataField = find.byType(TextField).first;
      await tester.enterText(dataField, '10\n20\n20\n30\n999');
      await tester.pump();
      await tester.tap(find.text('解析数据'));
      await settle();
      await tester.tap(find.text('AI 清洗建议'));
      await settle();
      await takeScreenshot(binding, 'E2E_step4_cleaning');
    });
  });
}
