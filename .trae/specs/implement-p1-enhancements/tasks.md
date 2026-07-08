# Tasks

## 阶段一：核心算法层（无 UI 依赖，可并行开发）

- [x] Task 1: 实现复数类 `Complex`
  - [x] SubTask 1.1: 创建 `lib/core/calculator/complex.dart`，定义 `Complex` 类（real, imaginary 字段）
  - [x] SubTask 1.2: 实现运算符重载 `+ - * /`、`==`、`hashCode`
  - [x] SubTask 1.3: 实现方法 `modulus()`、`argument()`、`conjugate()`、`exp()`（欧拉公式）
  - [x] SubTask 1.4: 实现 `toString()`（格式 `a+bi`，处理虚部为 0/1/-1/负数的情况）
  - [x] SubTask 1.5: 实现 `parse(String)` 静态方法（支持 `3+4i`、`i`、`-i`、`2`、`5i`）
  - [x] SubTask 1.6: 编写 `test/complex_test.dart`，覆盖加减乘除、模、辐角、共轭、欧拉公式、解析、toString

- [x] Task 2: 实现矩阵类 `Matrix`
  - [x] SubTask 2.1: 创建 `lib/core/calculator/matrix.dart`，定义 `Matrix` 类（二维 List<double>）
  - [x] SubTask 2.2: 实现工厂构造 `Matrix.fromRows(List<List<double>>)` 与维度校验
  - [x] SubTask 2.3: 实现运算符 `+ - *`、`==`、维度不匹配抛 `ArgumentError`
  - [x] SubTask 2.4: 实现 `transpose()`、`determinant()`（支持 1×1/2×2/3×3，其他阶抛异常）
  - [x] SubTask 2.5: 实现 `inverse()`（仅 2×2，行列式为零抛异常；其他阶抛"暂不支持"）
  - [x] SubTask 2.6: 实现 `toString()`（格式 `[[1,2],[3,4]]`）
  - [x] SubTask 2.7: 编写 `test/matrix_test.dart`，覆盖加减乘、转置、行列式、求逆、奇异矩阵、维度错误

- [x] Task 3: 实现方程求解 `EquationSolver`
  - [x] SubTask 3.1: 创建 `lib/core/calculator/equation_solver.dart`
  - [x] SubTask 3.2: 实现 `solveQuadratic(double a, double b, double c)` 返回 `QuadraticResult`（含判别式与两根，根可为实数或 `Complex`）
  - [x] SubTask 3.3: 实现 `solveLinear2(double a1, b1, c1, a2, b2, c2)` 返回 `(x, y)`，行列式为零抛异常
  - [x] SubTask 3.4: 编写 `test/equation_solver_test.dart`，覆盖实根、复根、判别式为零、二元一次、无解情形

- [x] Task 4: 实现分布函数 `Distributions`
  - [x] SubTask 4.1: 创建 `lib/core/statistics/distributions.dart`
  - [x] SubTask 4.2: 实现 `normalPdf(double z)` 标准正态 PDF
  - [x] SubTask 4.3: 实现 `normalCdf(double z)` 标准正态 CDF（使用 erf 近似）
  - [x] SubTask 4.4: 实现 `tCriticalValue(int df, double alpha)` 内置查表 + 线性插值（α=0.05/0.025/0.01，df=1..30 + ∞）
  - [x] SubTask 4.5: 编写 `test/distributions_test.dart`，覆盖 PDF、CDF（1.96≈0.975）、t 临界值（df=10,α=0.025≈2.228）

- [x] Task 5: 实现单位换算 `UnitConverter`
  - [x] SubTask 5.1: 创建 `lib/core/units/unit_converter.dart`
  - [x] SubTask 5.2: 定义枚举 `UnitCategory { length, mass, temperature, pressure, energy, time }`
  - [x] SubTask 5.3: 为每个类别定义单位字典与到基准单位的换算因子
  - [x] SubTask 5.4: 实现 `convert(double value, String fromUnit, String toUnit, UnitCategory category)`，温度特殊处理（非线性换算）
  - [x] SubTask 5.5: 实现 `listUnits(UnitCategory category)` 返回该类别所有单位符号
  - [x] SubTask 5.6: 编写 `test/unit_converter_test.dart`，覆盖长度、质量、温度（°C→°F→K）、压力、能量、时间

- [x] Task 6: 实现物理常数库 `PhysicalConstants`
  - [x] SubTask 6.1: 创建 `lib/core/units/physical_constants.dart`
  - [x] SubTask 6.2: 定义 `PhysicalConstant` 类（symbol, name, value, unit, description）
  - [x] SubTask 6.3: 内置 8 个常数：c, h, ℏ, G, mₑ, Nₐ, k_B, e（CODATA 2018 值）
  - [x] SubTask 6.4: 实现 `all()` 与 `findBySymbol(String)`、`findByName(String, 部分匹配)`
  - [x] SubTask 6.5: 编写 `test/physical_constants_test.dart`，验证 8 个常数值与单位

- [x] Task 7: 实现 AI 报告生成 `ReportGenerator`
  - [x] SubTask 7.1: 创建 `lib/core/report/report_generator.dart`
  - [x] SubTask 7.2: 实现 `generate(List<HistoryEntry> entries)` 返回 LaTeX 字符串
  - [x] SubTask 7.3: 模板包含 4 节：实验目的、数据处理过程（按时间列出表达式与结果）、结果与误差分析（识别统计/清洗/回归记录并归纳）、结论
  - [x] SubTask 7.4: LaTeX 转义特殊字符（%, &, _, #, $）
  - [x] SubTask 7.5: 编写 `test/report_generator_test.dart`，覆盖空列表、纯计算、混合类型、特殊字符转义

- [x] Task 8: 实现 CSV 导出 `CsvExporter`
  - [x] SubTask 8.1: 创建 `lib/core/export/csv_exporter.dart`
  - [x] SubTask 8.2: 实现 `export(List<HistoryEntry> entries)` 返回 CSV 字符串
  - [x] SubTask 8.3: 表头：`timestamp,type,expression,result,note`；timestamp 使用 ISO8601
  - [x] SubTask 8.4: 字段含逗号、双引号、换行符时用双引号包裹并转义内部双引号
  - [x] SubTask 8.5: 编写 `test/csv_exporter_test.dart`，覆盖空列表、普通记录、含特殊字符记录

## 阶段二：UI 集成层（依赖阶段一）

- [x] Task 9: 实现自然书写渲染 `MathRenderer` 与显示区改造
  - [x] SubTask 9.1: 创建 `lib/core/calculator/math_renderer.dart`，实现 `buildExpression(String expr) -> flutter_math_fork AST`
  - [x] SubTask 9.2: 支持运算符：`+ - * / ^`，函数 `sqrt`，常数 `π pi e`
  - [x] SubTask 9.3: 不支持的 token（如 `!`）抛 `FormatException`，由 UI 回退纯 Text
  - [x] SubTask 9.4: 修改 `lib/ui/calculator/display.dart`，先尝试 `MathRenderer.buildExpression`，失败回退纯 Text
  - [x] SubTask 9.5: 编写 `test/math_renderer_test.dart`，覆盖分数、根号、幂、π、回退

- [x] Task 10: 实现单位换算页面 `UnitsPage`
  - [x] SubTask 10.1: 创建 `lib/ui/units/units_page.dart`
  - [x] SubTask 10.2: 顶部 DropdownButton 选择类别（长度/质量/温度/压力/能量/时间）
  - [x] SubTask 10.3: 两个 DropdownButton 选 from/to 单位，TextField 输入数值，实时显示结果
  - [x] SubTask 10.4: 底部 ListView 展示物理常数库（symbol、value、unit），点击可复制到剪贴板
  - [x] SubTask 10.5: AppBar 显示"单位换算"标题

- [x] Task 11: 实现高级计算页面 `AdvancedPage`
  - [x] SubTask 11.1: 创建 `lib/ui/advanced/advanced_page.dart`，使用 `DefaultTabController` + `TabBar`（4 个 Tab：复数/矩阵/方程/分布）
  - [x] SubTask 11.2: 复数 Tab：两个 TextField 输入复数（格式 `a+bi`），按钮选择运算（+ - * / 模 辐角 共轭 指数），显示结果
  - [x] SubTask 11.3: 矩阵 Tab：输入 2 个矩阵（行数/列数可调，最多 3×3），按钮选择运算（+ - * 转置 行列式 求逆），显示结果
  - [x] SubTask 11.4: 方程 Tab：一元二次（3 个系数输入）+ 二元一次（6 个系数输入），显示解
  - [x] SubTask 11.5: 分布 Tab：选择分布类型（正态/t），输入参数，显示 PDF/CDF 或临界值
  - [x] SubTask 11.6: 错误输入用 SnackBar 提示，不崩溃

- [x] Task 12: 实现 AI 报告对话框 `ReportDialog`
  - [x] SubTask 12.1: 创建 `lib/ui/report/report_dialog.dart`
  - [x] SubTask 12.2: 接收 `List<HistoryEntry>`，调用 `ReportGenerator.generate` 生成 LaTeX
  - [x] SubTask 12.3: 用 `SelectableText` 展示 LaTeX 文本（等宽字体，可滚动）
  - [x] SubTask 12.4: 提供"复制全部"按钮（写入剪贴板）与"关闭"按钮

- [x] Task 13: 实现图片导出 `ImageExporter`
  - [x] SubTask 13.1: 创建 `lib/core/export/image_exporter.dart`
  - [x] SubTask 13.2: 提供 `static Future<void> shareWidget(BuildContext context, GlobalKey boundaryKey)` 方法
  - [x] SubTask 13.3: 通过 `boundaryKey.currentContext!.findRenderObject()` 获取 `RenderRepaintBoundary`
  - [x] SubTask 13.4: 调用 `toImage(pixelRatio: 3.0)` 得到 `ui.Image`，再 `toByteData(format: png)` 得到字节
  - [x] SubTask 13.5: 通过 `Printing.sharePdf` 类似的 API 共享（或写入临时文件后用 `share` 包；本项目用 `Printing.layoutPdf` 包装 PNG 为 PDF 共享以避免新增依赖）
  - [x] SubTask 13.6: 处理空 boundaryKey、空数据的边界情况

- [x] Task 14: 修改计算器页面集成 P1 入口
  - [x] SubTask 14.1: 修改 `lib/ui/calculator/calculator_page.dart`，AppBar 添加 `PopupMenuButton`，菜单项：单位换算、高级计算
  - [x] SubTask 14.2: 点击"单位换算"通过 `Navigator.push` 跳转到 `UnitsPage`
  - [x] SubTask 14.3: 点击"高级计算"跳转到 `AdvancedPage`
  - [x] SubTask 14.4: 保留现有计算器功能不变（基础/统计模式、按键面板、显示区）

- [x] Task 15: 修改历史页面集成 P1 导出功能
  - [x] SubTask 15.1: 修改 `lib/ui/history/history_page.dart`
  - [x] SubTask 15.2: 用 `GlobalKey _boundaryKey` 包裹 `ListView`，外层 `RepaintBoundary`
  - [x] SubTask 15.3: 启用"导出图片"按钮（`onPressed: _exportImage`），实现 `_exportImage` 调用 `ImageExporter.shareWidget`
  - [x] SubTask 15.4: 新增"导出 CSV"按钮（`Icons.table_view`），实现 `_exportCsv` 调用 `CsvExporter.export` 后通过 `Printing` 或文件系统输出
  - [x] SubTask 15.5: 新增"生成报告"按钮（`Icons.description`），实现 `_generateReport` 读取历史后弹出 `ReportDialog`
  - [x] SubTask 15.6: AppBar 按钮顺序：PDF、图片、CSV、报告、清空
  - [x] SubTask 15.7: 空历史时各导出按钮提示 SnackBar，不崩溃

## 阶段三：验收与编译

- [x] Task 16: 静态分析验收
  - [x] SubTask 16.1: 执行 `flutter analyze`，确保 0 issues
  - [x] SubTask 16.2: 修复所有 warning 与 error

- [x] Task 17: 单元测试验收
  - [x] SubTask 17.1: 执行 `flutter test`，确保所有测试通过
  - [x] SubTask 17.2: 验证原有 148 个测试未受影响
  - [x] SubTask 17.3: 验证新增 9 个测试文件全部通过

- [x] Task 18: 编译验收
  - [x] SubTask 18.1: 执行 `flutter build apk --debug`，确保编译成功
  - [x] SubTask 18.2: 验证 APK 文件生成无错误

# Task Dependencies

- 阶段一（Task 1-8）相互独立，可并行开发
- 阶段二（Task 9-15）依赖阶段一对应模块：
  - Task 9（自然书写）依赖 Task 1（Complex，间接，因表达式引擎不涉及）—— 实际独立
  - Task 10（UnitsPage）依赖 Task 5（UnitConverter）与 Task 6（PhysicalConstants）
  - Task 11（AdvancedPage）依赖 Task 1（Complex）、Task 2（Matrix）、Task 3（EquationSolver）、Task 4（Distributions）
  - Task 12（ReportDialog）依赖 Task 7（ReportGenerator）
  - Task 13（ImageExporter）独立
  - Task 14（计算器集成）依赖 Task 10、Task 11
  - Task 15（历史集成）依赖 Task 8（CsvExporter）、Task 12（ReportDialog）、Task 13（ImageExporter）
- 阶段三（Task 16-18）依赖阶段一与阶段二全部完成
