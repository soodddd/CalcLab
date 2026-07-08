# CalcLab P1 增强功能验收清单

## 自然书写显示
- [x] `lib/core/calculator/math_renderer.dart` 实现 `buildExpression(String)` 返回 flutter_math_fork AST
- [x] 支持运算符 `+ - * / ^`、函数 `sqrt`、常数 `π pi e`
- [x] 不支持的 token 抛 `FormatException`，UI 回退纯 Text
- [x] `lib/ui/calculator/display.dart` 集成 MathRenderer，失败时回退纯 Text
- [x] 输入 `1/2` 显示竖排分数，结果区显示 `0.5`
- [x] 输入 `sqrt(2)` 显示 `√2`，结果区显示 `1.414`
- [x] 输入含 `!` 的表达式回退纯 Text，不抛异常
- [x] `test/math_renderer_test.dart` 覆盖分数、根号、幂、π、回退

## 复数运算
- [x] `lib/core/calculator/complex.dart` 定义 `Complex` 类（real, imaginary）
- [x] 实现运算符 `+ - * /`、`==`、`hashCode`
- [x] 实现 `modulus()`、`argument()`、`conjugate()`、`exp()`
- [x] 实现 `toString()`（处理 `a+bi`、`a`、`bi`、`a-bi`、虚部为 1/-1 的简化）
- [x] 实现 `parse(String)`（支持 `3+4i`、`i`、`-i`、`2`、`5i`）
- [x] `(1+2i) * (3-4i) == 11+2i`
- [x] `Complex(3,4).modulus() == 5`
- [x] `Complex(3,4).argument() ≈ 0.9273`
- [x] `test/complex_test.dart` 全部通过

## 矩阵运算
- [x] `lib/core/calculator/matrix.dart` 定义 `Matrix` 类
- [x] 工厂 `Matrix.fromRows(List<List<double>>)` 校验维度
- [x] 运算符 `+ - *`，维度不匹配抛 `ArgumentError`
- [x] `transpose()`、`determinant()`（1×1/2×2/3×3）、`inverse()`（仅 2×2）
- [x] 行列式为零抛异常"矩阵不可逆"
- [x] 高于 2×2 求逆抛异常"暂不支持"
- [x] `[[1,2],[3,4]] * [[5,6],[7,8]] == [[19,22],[43,50]]`
- [x] `[[1,2],[3,4]].determinant() == -2`
- [x] `test/matrix_test.dart` 全部通过

## 方程求解
- [x] `lib/core/calculator/equation_solver.dart` 实现 `solveQuadratic` 与 `solveLinear2`
- [x] `solveQuadratic(1, -5, 6)` 返回实根 `x1=3, x2=2`
- [x] `solveQuadratic(1, 0, 1)` 返回复根 `x1=i, x2=-i`
- [x] `solveLinear2(2, 3, 8, 1, -1, 1)` 返回 `x=2.2, y=1.2`
- [x] 二元一次行列式为零抛异常
- [x] `test/equation_solver_test.dart` 全部通过

## 分布函数
- [x] `lib/core/statistics/distributions.dart` 实现 `normalPdf`、`normalCdf`、`tCriticalValue`
- [x] `normalCdf(1.96) ≈ 0.975`（误差 < 0.001）
- [x] `tCriticalValue(10, 0.025) ≈ 2.228`（误差 < 0.01）
- [x] t 临界值表覆盖 df=1..30 + ∞，α=0.05/0.025/0.01
- [x] `test/distributions_test.dart` 全部通过

## 单位换算
- [x] `lib/core/units/unit_converter.dart` 定义 6 大类单位
- [x] 长度：m, cm, mm, km, inch, ft, yd, mile
- [x] 质量：kg, g, mg, t, lb, oz
- [x] 温度：°C, °F, K（非线性换算正确）
- [x] 压力：Pa, kPa, MPa, bar, atm, mmHg
- [x] 能量：J, kJ, cal, kcal, eV, kWh
- [x] 时间：s, ms, min, h, day
- [x] `convert(1, 'm', 'cm', length) == 100`
- [x] `convert(100, '°C', '°F', temperature) == 212`
- [x] `convert(0, '°C', 'K', temperature) == 273.15`
- [x] 未知单位抛 `ArgumentError`
- [x] `test/unit_converter_test.dart` 全部通过

## 物理常数库
- [x] `lib/core/units/physical_constants.dart` 内置 8 个常数（CODATA 2018）
- [x] c = 299792458 m/s
- [x] h = 6.62607015e-34 J·s
- [x] ℏ = 1.054571817e-34 J·s
- [x] G = 6.67430e-11 m³/(kg·s²)
- [x] mₑ = 9.1093837015e-31 kg
- [x] Nₐ = 6.02214076e23 /mol
- [x] k_B = 1.380649e-23 J/K
- [x] e = 1.602176634e-19 C
- [x] `all()` 返回 8 个常数
- [x] `findBySymbol('c')` 返回光速
- [x] `test/physical_constants_test.dart` 全部通过

## AI 实验报告草稿
- [x] `lib/core/report/report_generator.dart` 实现 `generate(List<HistoryEntry>)`
- [x] 输出包含 4 节：`\section{实验目的}`、`\section{数据处理过程}`、`\section{结果与误差分析}`、`\section{结论}`
- [x] 数据处理过程按时间顺序列出每条记录的 expression 与 result
- [x] LaTeX 特殊字符（%, &, _, #, $）正确转义
- [x] 空列表返回空字符串或友好提示
- [x] `test/report_generator_test.dart` 全部通过

## CSV 导出
- [x] `lib/core/export/csv_exporter.dart` 实现 `export(List<HistoryEntry>)`
- [x] 表头：`timestamp,type,expression,result,note`
- [x] timestamp 使用 ISO8601
- [x] 含逗号、双引号、换行符的字段用双引号包裹并转义内部双引号
- [x] 空列表仅返回表头行
- [x] `test/csv_exporter_test.dart` 全部通过

## 图片导出
- [x] `lib/core/export/image_exporter.dart` 提供 `shareWidget` 方法
- [x] 使用 `RepaintBoundary` + `toImage(pixelRatio: 3.0)`
- [x] PNG 字节通过 `Printing` 或文件系统输出
- [x] 空 boundaryKey 或 boundaryKey.currentContext == null 不崩溃
- [x] 历史页面 `_exportImage` 在空历史时提示 SnackBar

## 计算器页面集成
- [x] `lib/ui/calculator/calculator_page.dart` AppBar 添加 `PopupMenuButton`
- [x] 菜单项：单位换算、高级计算
- [x] 点击"单位换算"跳转到 `UnitsPage`
- [x] 点击"高级计算"跳转到 `AdvancedPage`，默认显示"复数"Tab
- [x] 保留现有计算器功能不变（基础/统计模式、按键面板、显示区、自然书写渲染）

## 单位换算页面
- [x] `lib/ui/units/units_page.dart` 顶部 DropdownButton 选择类别
- [x] 两个 DropdownButton 选 from/to 单位
- [x] TextField 输入数值，实时显示结果
- [x] 底部 ListView 展示物理常数库（symbol、value、unit）
- [x] 点击常数可复制到剪贴板

## 高级计算页面
- [x] `lib/ui/advanced/advanced_page.dart` 使用 `DefaultTabController` + 4 个 Tab
- [x] 复数 Tab：两个 TextField 输入复数，按钮选运算，显示结果
- [x] 矩阵 Tab：输入 2 个矩阵（最多 3×3），按钮选运算
- [x] 方程 Tab：一元二次 + 二元一次输入
- [x] 分布 Tab：正态 + t 分布
- [x] 错误输入用 SnackBar 提示，不崩溃

## AI 报告对话框
- [x] `lib/ui/report/report_dialog.dart` 使用 `SelectableText` 展示 LaTeX
- [x] 等宽字体，可滚动
- [x] "复制全部"按钮写入剪贴板
- [x] "关闭"按钮关闭对话框

## 历史页面集成
- [x] `lib/ui/history/history_page.dart` 启用"导出图片"按钮
- [x] 新增"导出 CSV"按钮（`Icons.table_view`）
- [x] 新增"生成报告"按钮（`Icons.description`）
- [x] AppBar 按钮顺序：PDF、图片、CSV、报告、清空
- [x] 空历史时各导出按钮提示 SnackBar
- [x] RepaintBoundary 包裹 ListView，GlobalKey 供 ImageExporter 使用

## 编译验收
- [x] `flutter analyze` 输出 0 issues
- [x] `flutter test` 全部通过（原有 148 + 新增）
- [x] `flutter build apk --debug` 成功生成 APK
- [x] APK 文件大小合理（与 P0 比较增量不超过 5 MB）
