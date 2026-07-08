# CalcLab P1 增强功能开发 Spec

## Why
P0 核心闭环已完成（148 测试通过、APK 编译成功）。依据 [CalcLab-创意方案.md](file:///c:/Calclab/CalcLab-创意方案.md) 第 5 节"功能优先级总览"，P1 阶段需要交付 4 个增强模块：单位换算与物理常数库、扩展科学计算（复数/矩阵/方程/分布）、AI 实验报告草稿、数据导出（CSV/图片）。同时补齐 P0 spec 中标注为"P1 优化项"的自然书写显示（flutter_math_fork 渲染）与历史记录导出图片功能。本 spec 保证不破坏 P0 已实现功能，所有新增模块均需通过单元测试与 `flutter analyze`、`flutter build apk --debug` 验收。

## What Changes
- **P0 优化项补齐**
  - 计算器显示区使用 `flutter_math_fork` 渲染分数、根号、幂、π 等（替换纯 `Text`）
  - 历史页面启用"导出图片"按钮（当前 `onPressed: null`）
- **新增模块一：扩展科学计算**（独立子页面入口）
  - 复数运算：加减乘除、模、辐角、共轭、指数（欧拉公式）
  - 矩阵运算：加减乘、转置、行列式（2×2/3×3）、求逆（2×2）
  - 方程求解：一元二次（含判别式与复根）、二元一次方程组
  - 分布函数：标准正态分布 PDF/CDF、t 分布临界值表（α=0.05/0.025/0.01）
- **新增模块二：单位换算与物理常数库**（独立子页面入口）
  - 单位换算：长度、质量、温度（含摄氏/华氏/开尔文）、压力、能量、时间
  - 物理常数库：光速 c、普朗克常数 h、约化普朗克常数 ℏ、引力常数 G、电子质量 mₑ、阿伏伽德罗常数 Nₐ 等
- **新增模块三：AI 实验报告草稿**
  - 基于历史记录（计算/统计/清洗/回归）生成本地 LaTeX 报告段落
  - 模板包含：实验目的、数据处理过程、结果与误差分析、结论
  - 输出可复制 LaTeX 文本（不依赖云端 API）
- **新增模块四：数据导出**
  - CSV 导出：历史记录全量导出为 CSV（timestamp, type, expression, result, note）
  - 图片导出：使用 `RepaintBoundary` 截取历史列表渲染为 PNG，通过 `Printing` 共享
- **导航集成**
  - 保留底部 4 个 Tab 不变
  - 计算器页面 AppBar 添加"更多"菜单（PopupMenu），跳转到 P1 子页面：
    - 单位换算
    - 高级计算（复数/矩阵/方程/分布，内部 Tab 切换）
  - 历史页面 AppBar 启用图片导出按钮、新增 CSV 导出按钮、新增 AI 报告按钮
- **测试覆盖**
  - 新增 9 个测试文件，覆盖复数、矩阵、方程求解、分布、单位换算、物理常数、报告生成、CSV 导出、自然书写渲染
  - 不破坏现有 148 个测试

## Impact
- Affected specs:
  - [implement-p0-core/spec.md](file:///c:/Calclab/.trae/specs/implement-p0-core/spec.md)：P0 spec 标注的"P1 优化项"（自然书写、导出图片）由本 spec 补齐
- Affected code:
  - **修改** `lib/ui/calculator/display.dart`：集成 `flutter_math_fork` 渲染
  - **修改** `lib/ui/calculator/calculator_page.dart`：AppBar 增加"更多"菜单
  - **修改** `lib/ui/history/history_page.dart`：启用图片导出、新增 CSV 导出与 AI 报告按钮
  - **新增** `lib/core/calculator/complex.dart`：复数类与运算
  - **新增** `lib/core/calculator/matrix.dart`：矩阵类与运算
  - **新增** `lib/core/calculator/equation_solver.dart`：方程求解
  - **新增** `lib/core/statistics/distributions.dart`：正态分布与 t 分布
  - **新增** `lib/core/units/unit_converter.dart`：单位换算
  - **新增** `lib/core/units/physical_constants.dart`：物理常数库
  - **新增** `lib/core/report/report_generator.dart`：AI 报告生成
  - **新增** `lib/core/export/csv_exporter.dart`：CSV 导出
  - **新增** `lib/core/export/image_exporter.dart`：图片导出
  - **新增** `lib/core/calculator/math_renderer.dart`：表达式 → flutter_math_fork AST
  - **新增** `lib/ui/units/units_page.dart`：单位换算页面
  - **新增** `lib/ui/advanced/advanced_page.dart`：高级计算页面（内部 Tab：复数/矩阵/方程/分布）
  - **新增** `lib/ui/report/report_dialog.dart`：AI 报告展示对话框
  - **新增** 9 个测试文件于 `test/` 目录

## Scope Notes
- 目标平台：Android（与 P0 一致）
- AI 报告采用本地模板 + 规则引擎，不引入云端 API 依赖
- 自然书写渲染支持常见运算符（+、-、*、/、^、sqrt、π、分数），不要求覆盖所有表达式
- 矩阵求逆仅实现 2×2，更高阶用行列式非零检查并提示"暂不支持"
- 方程求解仅实现一元二次与二元一次方程组，不实现三次方程与非线性方程组
- t 分布临界值使用内置查表 + 线性插值（与 P0 outliers.dart 风格一致）
- 不破坏 P0 已实现功能，所有现有测试必须保持通过
- 遵循 flutter_lints，零 warning
- 最终交付：`flutter analyze` 0 issues、`flutter test` 全部通过、`flutter build apk --debug` 成功

## ADDED Requirements

### Requirement: 自然书写显示
计算器显示区 SHALL 使用 `flutter_math_fork` 将表达式渲染为数学公式，至少支持分数（a/b → 竖排分数）、根号（sqrt(x) → √x）、幂运算（x^y → xʸ）、常数 π。

#### Scenario: 分数渲染
- **WHEN** 用户输入 `1/2`
- **THEN** 表达式区显示竖排分数（1 在上，2 在下），结果区显示 `0.5`

#### Scenario: 根号渲染
- **WHEN** 用户输入 `sqrt(2)`
- **THEN** 表达式区显示 `√2`，结果区显示 `1.414`

#### Scenario: 回退兼容
- **WHEN** 表达式包含未支持的运算符（如阶乘 `!`）
- **THEN** 回退为纯 `Text` 显示，不抛异常

### Requirement: 复数运算
系统 SHALL 提供 `Complex` 类，支持复数的加减乘除、模、辐角、共轭、指数（欧拉公式 e^(iθ)）。

#### Scenario: 复数乘法
- **WHEN** 计算 `(1+2i) * (3-4i)`
- **THEN** 结果为 `11+2i`

#### Scenario: 复数模与辐角
- **WHEN** 复数为 `3+4i`
- **THEN** 模为 `5`，辐角约为 `0.9273` 弧度

### Requirement: 矩阵运算
系统 SHALL 提供 `Matrix` 类，支持加减乘、转置、2×2/3×3 行列式、2×2 求逆。

#### Scenario: 矩阵乘法
- **WHEN** 计算 `[[1,2],[3,4]] * [[5,6],[7,8]]`
- **THEN** 结果为 `[[19,22],[43,50]]`

#### Scenario: 行列式
- **WHEN** 计算 `[[1,2],[3,4]]` 的行列式
- **THEN** 结果为 `-2`

#### Scenario: 奇异矩阵求逆
- **WHEN** 对 `[[1,2],[2,4]]` 求逆
- **THEN** 抛出异常"矩阵不可逆（行列式为零）"

### Requirement: 方程求解
系统 SHALL 支持一元二次方程（含判别式与复根）与二元一次方程组求解。

#### Scenario: 一元二次实根
- **WHEN** 求解 `x² - 5x + 6 = 0`
- **THEN** 输出 `x1=3, x2=2`

#### Scenario: 一元二次复根
- **WHEN** 求解 `x² + 1 = 0`
- **THEN** 输出 `x1=i, x2=-i`

#### Scenario: 二元一次方程组
- **WHEN** 求解 `2x + 3y = 8; x - y = 1`
- **THEN** 输出 `x=2.2, y=1.2`

### Requirement: 分布函数
系统 SHALL 提供标准正态分布 PDF/CDF 与 t 分布临界值查询（α=0.05/0.025/0.01）。

#### Scenario: 正态分布 CDF
- **WHEN** 计算 `Φ(1.96)`
- **THEN** 结果约为 `0.975`

#### Scenario: t 分布临界值
- **WHEN** 查询 `df=10, α=0.025`（双侧）
- **THEN** 临界值约为 `2.228`

### Requirement: 单位换算
系统 SHALL 提供长度、质量、温度、压力、能量、时间六大类的单位换算。

#### Scenario: 长度换算
- **WHEN** 输入 `1 m` 转换为 `cm`
- **THEN** 结果为 `100`

#### Scenario: 温度换算
- **WHEN** 输入 `100 °C` 转换为 `°F`
- **THEN** 结果为 `212`

### Requirement: 物理常数库
系统 SHALL 内置常用物理常数（光速 c、普朗克常数 h、约化普朗克常数 ℏ、引力常数 G、电子质量 mₑ、阿伏伽德罗常数 Nₐ、玻尔兹曼常数 k_B、基本电荷 e），支持查询与复制。

#### Scenario: 查询光速
- **WHEN** 用户查询"光速"
- **THEN** 显示 `c = 299792458 m/s`

### Requirement: AI 实验报告草稿
系统 SHALL 基于历史记录生成本地 LaTeX 报告段落，包含实验目的、数据处理过程、结果与误差分析、结论四节，用户可复制到 Word/LaTeX 编辑器。

#### Scenario: 生成报告
- **WHEN** 历史记录中有 5 条计算/统计/清洗记录，用户点击"生成报告"
- **THEN** 输出 LaTeX 文本，包含 `\section{实验目的}`、`\section{数据处理过程}`、`\section{结果与误差分析}`、`\section{结论}` 四节，引用历史记录中的表达式与结果

#### Scenario: 空历史
- **WHEN** 历史记录为空时点击"生成报告"
- **THEN** 提示"暂无历史记录可生成报告"

### Requirement: CSV 导出
历史页面 SHALL 支持将全部历史记录导出为 CSV 文件，字段为 `timestamp,type,expression,result,note`。

#### Scenario: 导出 CSV
- **WHEN** 用户点击"导出 CSV"
- **THEN** 生成 CSV 文件，首行为表头，后续每行一条记录，字段以逗号分隔，含特殊字符的字段以双引号转义

### Requirement: 图片导出
历史页面 SHALL 支持将当前历史列表渲染为 PNG 图片并分享。

#### Scenario: 导出图片
- **WHEN** 用户点击"导出图片"
- **THEN** 截取当前历史列表为 PNG，通过系统分享面板输出

#### Scenario: 空历史
- **WHEN** 历史记录为空时点击"导出图片"
- **THEN** 提示"暂无历史记录可导出"

## MODIFIED Requirements

### Requirement: 计算器页面导航
计算器页面 AppBar SHALL 新增"更多"菜单，提供"单位换算"与"高级计算"两个入口，点击跳转到对应子页面。

#### Scenario: 跳转单位换算
- **WHEN** 用户点击 AppBar 菜单中的"单位换算"
- **THEN** 跳转到单位换算页面

#### Scenario: 跳转高级计算
- **WHEN** 用户点击 AppBar 菜单中的"高级计算"
- **THEN** 跳转到高级计算页面，默认显示"复数"Tab

### Requirement: 历史页面操作
历史页面 AppBar SHALL 启用图片导出按钮，并新增 CSV 导出按钮与 AI 报告生成按钮。

#### Scenario: 工具栏完整
- **WHEN** 进入历史页面
- **THEN** AppBar 显示 5 个按钮：导出 PDF、导出图片、导出 CSV、生成报告、清空
