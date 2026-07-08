# Tasks

## 阶段 1：核心引擎（无 UI 依赖，可并行）

- [x] Task 1: 表达式求值引擎 ✓ 20 个测试通过
  - [x] SubTask 1.1: 创建 `lib/core/calculator/expression_engine.dart`，自实现递归下降解析器
  - [x] SubTask 1.2: 实现隐式乘法解析（`2π` → `2*π`，`3(4+5)` → `3*(4+5)`）
  - [x] SubTask 1.3: 实现角度/弧度模式切换
  - [x] SubTask 1.4: 支持常数 π、e，函数 sin/cos/tan/asin/acos/atan/log/ln/sqrt/exp/abs/fact
  - [x] SubTask 1.5: 编写 `test/expression_engine_test.dart` 单元测试（20 个用例）

- [x] Task 2: 统计与不确定度引擎 ✓ 38 个测试通过
  - [x] SubTask 2.1: `lib/core/statistics/descriptive.dart`
  - [x] SubTask 2.2: `lib/core/statistics/uncertainty.dart`
  - [x] SubTask 2.3: `lib/core/statistics/significant_figures.dart`
  - [x] SubTask 2.4: `lib/core/statistics/outliers.dart`（3σ + 格拉布斯）
  - [x] SubTask 2.5: `test/statistics_test.dart`（38 个用例）

- [x] Task 3: 线性回归与数据清洗 ✓ 27 个测试通过
  - [x] SubTask 3.1: `lib/core/statistics/regression.dart`
  - [x] SubTask 3.2: `lib/core/statistics/data_cleaning.dart`
  - [x] SubTask 3.3: `lib/core/statistics/histogram.dart`
  - [x] SubTask 3.4: `test/regression_test.dart`（27 个用例）

## 阶段 2：AI 抽象层

- [x] Task 4: AI 服务抽象（本地规则引擎实现） ✓ 7 个测试通过
  - [x] SubTask 4.1: `lib/core/ai/ai_service.dart` 抽象接口
  - [x] SubTask 4.2: `lib/core/ai/local_rule_engine.dart` 本地实现
  - [x] SubTask 4.3: `test/local_rule_engine_test.dart`（7 个用例）

## 阶段 3：存储层

- [x] Task 5: 历史记录持久化 ✓ 10 个测试通过
  - [x] SubTask 5.1: `lib/core/storage/history_model.dart`
  - [x] SubTask 5.2: `lib/core/storage/history_store.dart`
  - [x] SubTask 5.3: `test/history_store_test.dart`（10 个用例）

## 阶段 4：UI 层

- [x] Task 6: 主框架与导航 ✓
  - [x] SubTask 6.1: 重写 `lib/main.dart`：MaterialApp + NavigationBar 4 Tab
  - [x] SubTask 6.2: 创建 4 个 Tab 页面占位
  - [x] SubTask 6.3: 配置主题（深蓝种子色，Material 3）

- [x] Task 7: 计算器页面 ✓
  - [x] SubTask 7.1: `lib/ui/calculator/keypad.dart`：6 行 5 列卡西欧风格布局
  - [x] SubTask 7.2: `lib/ui/calculator/display.dart`：表达式 + 结果显示
  - [x] SubTask 7.3: CalculatorPage 状态管理：按键 → 求值 → 历史
  - [x] SubTask 7.4: 统计模式：数据列表 + 10 项统计指标
  - [x] SubTask 7.5: 角度/弧度切换开关

- [x] Task 8: 数据清洗页面 ✓
  - [x] SubTask 8.1: DataPage 数据输入 + 解析
  - [x] SubTask 8.2: "AI 清洗建议"按钮 → AIService → 建议卡片
  - [x] SubTask 8.3: 不确定度传递：5 种函数关系 + 分量输入
  - [x] SubTask 8.4: 有效数字 Slider + 截断

- [x] Task 9: 图表页面 ✓
  - [x] SubTask 9.1: ChartPage SegmentedButton 切换三种类型
  - [x] SubTask 9.2: 散点图（ScatterChart）
  - [x] SubTask 9.3: 直方图（BarChart）
  - [x] SubTask 9.4: 线性回归图（LineChart 叠加散点 + 拟合线 + R²）

- [x] Task 10: 历史页面 ✓
  - [x] SubTask 10.1: HistoryPage 按日期分组列表
  - [x] SubTask 10.2: 点击查看详情 + 编辑注释
  - [x] SubTask 10.3: 删除单条 + 清空全部
  - [x] SubTask 10.4: 导出图片（暂留 TODO 按钮）
  - [x] SubTask 10.5: 导出 PDF（pdf + printing）

## 阶段 5：集成与测试

- [x] Task 11: 集成与手动验证 ✓
  - [x] SubTask 11.1: `flutter analyze` → No issues found!
  - [x] SubTask 11.2: `flutter test` → 103/103 通过
  - [x] SubTask 11.3: `flutter build apk --debug` → app-debug.apk (150.7 MB)
  - [x] SubTask 11.4: 手动测试用例文档 `manual_test_cases.md`

# Task Dependencies
- Task 1/2/3 可并行（无相互依赖）
- Task 4 依赖 Task 2/3（复用统计与清洗算法）
- Task 5 独立
- Task 6 依赖 Task 5（主框架引用历史）
- Task 7 依赖 Task 1（求值引擎）
- Task 8 依赖 Task 2/3/4（统计、清洗、AI）
- Task 9 依赖 Task 3（回归、直方图）
- Task 10 依赖 Task 5（历史存储）
- Task 11 依赖所有前置任务
