# 更新日志

> CalcLab 项目的所有重要变更均记录在此文件。
> 格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
> 版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

---

## [Unreleased]

### 计划中
- Web 平台支持
- 桌面平台支持（Windows / macOS / Linux）
- 暗色主题
- 多语言支持（i18n）
- 远程 AI 接入（GPT、Claude）
- 数据云同步

---

## [1.0.0] - 2026-07-08

首个正式版本发布。完整交付 P0 / P1 / P2 全部功能并通过三路验收。

### ✨ P0 — 核心计算

#### 新增
- **卡西欧风格自然书写计算器**：模拟 fx-991CN X 键盘布局
- **MathO / LineO 双模式**：数学符号显示 ↔ 线性文本
- **表达式求值引擎**：基于 `math_expressions` 包
- **支持运算**：四则、函数（sin/cos/tan/asin/acos/atan）、对数（ln/log）、根号、阶乘、组合、π/e 常量
- **积分/求和**：定积分（数值）、Σ、Π
- **SQLite 历史存储**：自动持久化、命名分组、文字注释
- **基础统计模式**：单变量均值、方差、标准差、双变量线性回归
- **2D 图表**：函数图、散点图（基于 fl_chart）

#### UI
- 底部 4 Tab 导航：计算器 / 数据 / 图表 / 历史
- Material 3 主题（种子色 `#2E5CB8`）

### 🔬 P1 — 科研增强

#### 计算引擎
- **复数运算**：加、减、乘、除、模、辐角、共轭、实/虚部、复数域三角函数
- **矩阵运算**：加、减、乘、转置、求逆、行列式、迹
- **方程求解器**：一元（一次/二次/三次）+ 多元线性方程组
- **LaTeX 渲染**：使用 `flutter_math_fork` 渲染数学公式为 Widget

#### 统计模块
- **描述性统计**：均值、中位数、众数、几何平均、调和平均、方差、标准差、偏度、峰度
- **概率分布**：
  - 连续：正态、t、χ²、F、指数、均匀
  - 离散：二项、泊松
  - 函数：PDF、CDF、分位数、采样
- **异常值检测**：3σ 准则、Grubbs 检验、IQR 方法
- **回归分析**：线性（一元/多元）、多项式、指数
- **直方图**：自适应 bin 数量（Sturges、Freedman-Diaconis、Scott）
- **数据清洗**：缺失值填补（均值/中位数/插值）、平滑（移动平均、Savitzky-Golay）、去噪（中值/高斯）
- **显著数字**：自动按有效数字规则截断
- **不确定度传递**：A 类 / B 类合成、灵敏系数法

#### 单位与常数
- **单位换算**：20+ 物理量，200+ 单位
- **物理常数库**：30+ 常用物理常量（c、h、k、NA、R、e、me、mp、G、g、F 等）

#### 导出
- **PDF 报告**：含计算步骤、LaTeX 渲染、图表截图
- **PNG 导出**：Widget 截图
- **CSV 导出**：结构化数据
- **Markdown 导出**：文本报告

#### UI
- **单位换算页**（`units_page.dart`）
- **高级功能页**（`advanced_page.dart`）：复数/矩阵/方程集成入口
- **报告导出弹窗**（`report_dialog.dart`）

### 🤖 P2 — AI 加分

#### AI 公式识别
- **抽象接口**：`FormulaRecognizer`，支持接入远程服务
- **本地实现**：`LocalFormulaRecognizer` 兜底
- **LaTeX → 表达式反向解析器**：
  - 支持命令：`\frac`、`\sqrt`、`\pi`、`^{}`、`\times`、`\cdot`、`\left(\right)`、`\sum`、`\int`
  - 支持隐式乘法（自动处理 `2x` → `2*x`）
  - 支持 `\right` 等修饰符
- **UI 页面**：`formula_recognition_page.dart`，支持拍照 + 粘贴 LaTeX
- **结果展示**：显示识别 LaTeX、转换表达式、置信度、说明

#### 自然语言查询
- **意图识别引擎**（`nl_query_engine.dart`）：
  - 三层识别：阶乘 → 统计 → 表达式
  - 关键词 + 正则匹配
- **支持查询**：
  - 阶乘：「5!」「5 的阶乘」「计算 5 的阶乘」
  - 统计：「求 1,2,3,4,5 的均值」「[1,2,3] 的标准差」
  - 表达式：「2+3*4」「sin(pi/2)」
- **UI 页面**：`nl_query_page.dart`

#### 协作分享
- **分享码编码**（`share_service.dart`）：
  - UTF-8 JSON → base64
  - 加 `CALCLAB:` 前缀便于识别
- **分享码解码**：自动剥离前缀、解析 JSON
- **支持格式**：
  - 单条历史分享
  - 整组历史分享
  - 二维码 + 文本双形式
- **UI 弹窗**：`share_dialog.dart`

### 🧪 测试

- **单元测试**：19 个测试文件，**382 个测试用例全部通过**
  - `expression_engine_test.dart`（17）
  - `complex_test.dart`、`matrix_test.dart`、`equation_solver_test.dart`
  - `statistics_test.dart`、`distributions_test.dart`、`regression_test.dart`
  - `unit_converter_test.dart`、`physical_constants_test.dart`
  - `csv_exporter_test.dart`、`report_generator_test.dart`、`math_renderer_test.dart`
  - `latex_to_expression_test.dart`（24）
  - `formula_recognizer_test.dart`（12）
  - `nl_query_engine_test.dart`（23）
  - `share_service_test.dart`（17）
  - `history_store_test.dart`、`local_rule_engine_test.dart`
  - `edge_cases_test.dart`、`widget_test.dart`

### ✅ 验证（三路验收一次通过）

| 验证项 | 结果 | 耗时 |
| --- | --- | --- |
| `flutter analyze` | 0 issues | 17.2s |
| `flutter test` | 382 passed | - |
| `flutter build apk --debug` | Built `app-debug.apk` (174MB) | 14.5s |

### 📦 交付清单

- **核心代码**：21 个新文件（lib/core/）
- **UI 页面**：11 个新文件（lib/ui/）
- **修改文件**：4 个（main.dart、display.dart、calculator_page.dart、history_page.dart）
- **测试文件**：19 个新文件（test/）
- **规范文档**：4 个（.trae/specs/implement-p0-core、p1、p2、setup-flutter-dev-env）
- **APK 产物**：`build/app/outputs/flutter-apk/app-debug.apk` (174 MB)

### 🛠️ 技术栈

- Flutter 3.x · Dart 3.x
- `math_expressions`（表达式求值）
- `flutter_math_fork`（LaTeX 渲染）
- `fl_chart`（2D 图表）
- `pdf` + `printing`（PDF 生成与分享）
- `image`（图片处理）
- `path_provider`、`shared_preferences`（持久化）

---

## [0.1.0] - 2026-07-07

### 初始脚手架
- Flutter 项目初始化
- Android 平台配置
- 基础目录结构
- 一个 commit：`chore: init flutter dev env and scaffold`

---

## 版本说明

- **主版本号**：不兼容的 API 变更
- **次版本号**：向下兼容的功能新增
- **修订号**：向下兼容的 bug 修复

---

## 链接

- [GitHub 仓库](https://github.com/soodddd/CalcLab)
- [问题反馈](https://github.com/soodddd/CalcLab/issues)
- [创意方案](CalcLab-创意方案.md)
- [用户手册](docs/USER_GUIDE.md)
- [开发文档](docs/DEVELOPER_GUIDE.md)
- [安装指南](docs/INSTALLATION.md)
