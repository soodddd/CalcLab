# P0 开发验收清单

## 核心引擎
- [x] `lib/core/calculator/expression_engine.dart` 存在，支持四则、函数、常数、隐式乘法、角度/弧度
- [x] `lib/core/statistics/descriptive.dart` 实现 n/mean/variance/sampleStd/populationStd/A 类不确定度
- [x] `lib/core/statistics/uncertainty.dart` 实现 A 类 + B 类 + 合成 + 传递公式
- [x] `lib/core/statistics/significant_figures.dart` 按规则截断有效数字
- [x] `lib/core/statistics/outliers.dart` 实现 3σ + 格拉布斯准则
- [x] `lib/core/statistics/regression.dart` 实现最小二乘线性回归（斜率/截距/R²/残差）
- [x] `lib/core/statistics/data_cleaning.dart` 实现 3σ 剔除 + 格拉布斯剔除 + 移动平均
- [x] `lib/core/statistics/histogram.dart` 实现分箱

## AI 抽象层
- [x] `lib/core/ai/ai_service.dart` 定义抽象接口
- [x] `lib/core/ai/local_rule_engine.dart` 本地规则引擎实现
- [x] 清洗建议输出包含原理说明文本

## 存储层
- [x] `lib/core/storage/history_model.dart` 定义 HistoryEntry
- [x] `lib/core/storage/history_store.dart` 基于 shared_preferences 的 CRUD
- [x] App 重启后历史记录保留（单元测试覆盖）

## UI 层
- [x] `lib/main.dart` 底部导航 4 Tab（NavigationBar）
- [x] 计算器 Tab：卡西欧风格按键 + 自然书写显示 + 求值 + 统计模式
- [x] 数据 Tab：数据输入 + AI 清洗建议 + 不确定度传递 + 有效数字设置
- [x] 图表 Tab：散点图 + 直方图 + 线性回归图
- [x] 历史 Tab：分组列表 + 注释 + 删除 + 导出 PDF

## 单元测试
- [x] `test/expression_engine_test.dart` 20 个用例
- [x] `test/statistics_test.dart` 38 个用例
- [x] `test/regression_test.dart` 27 个用例
- [x] `test/local_rule_engine_test.dart` 7 个用例
- [x] `test/history_store_test.dart` 10 个用例
- [x] `test/widget_test.dart` 1 个冒烟测试

## 最终验证
- [x] `flutter analyze` 无 error/warning
- [x] `flutter test` 103/103 通过
- [x] `flutter build apk --debug` 成功生成 APK（150.7 MB）
- [x] 4 大模块核心场景手动测试用例文档 `manual_test_cases.md`
