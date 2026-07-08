# CalcLab P2 加分功能验收清单

## LaTeX → 表达式转换
- [x] `lib/core/calculator/latex_to_expression.dart` 实现 `convert(String)` 静态方法
- [x] `\frac{1}{2}` → `1/2`
- [x] `\sqrt{2}` → `sqrt(2)`
- [x] `x^{2}` → `x^2`
- [x] `\pi \times 2` → `pi*2`
- [x] `\left(1+2\right)` → `(1+2)`
- [x] `\div` → `/`，`\cdot` → `*`
- [x] 不支持的命令（如 `\begin{matrix}`）抛 `FormatException`
- [x] `test/latex_to_expression_test.dart` 覆盖以上场景

## 公式识别接口
- [x] `lib/core/ai/formula_recognizer.dart` 定义 `FormulaRecognitionResult` 与 `FormulaRecognizer` 抽象类
- [x] `LocalFormulaRecognizer` 实现抽象接口，调用 `LatexToExpression.convert`
- [x] `recognize(r'\frac{1}{2}')` 返回 expression=`1/2`，confidence > 0
- [x] 空输入抛 `ArgumentError`
- [x] 不支持的 LaTeX 返回 confidence=0 与 explanation
- [x] `createDefaultRecognizer()` 工厂返回 `LocalFormulaRecognizer`
- [x] `sampleFormulas` 列表至少 5 条
- [x] `test/formula_recognizer_test.dart` 全部通过

## 自然语言查询引擎
- [x] `lib/core/ai/nl_query_engine.dart` 定义 `NlQueryResult` 与 `NlQueryEngine`
- [x] `NlQueryOperation` 枚举：`stats`、`calculate`、`unknown`
- [x] 数据提取：`"1.2 1.3 1.4"` → `[1.2, 1.3, 1.4]`
- [x] 统计关键词：均值/平均值/mean、标准差/std、方差/variance、中位数/median、A 类不确定度/typeA、极差/range
- [x] 表达式识别：`"sin(30)+cos(60)"` → operation=calculate，expression=`sin(30)+cos(60)`
- [x] 阶乘识别：`"5的阶乘"` → expression=`fact(5)`，result=`120`
- [x] 数据+关键词组合：`"1.2 1.3 1.4 的标准差与 A 类不确定度"` → operation=stats，result 含 sampleStd 与 typeA
- [x] 无法识别：`"今天天气怎么样"` → operation=unknown
- [x] `test/nl_query_engine_test.dart` 全部通过

## 分享服务
- [x] `lib/core/share/share_service.dart` 实现 `encodeShareCode`、`decodeShareCode`、`formatEntryAsText`、`formatEntriesAsText`
- [x] 编码：3 条记录 → base64 字符串
- [x] 解码：base64 字符串 → 3 条记录，字段一致
- [x] 非法码抛 `FormatException`
- [x] 空列表编码后可解码回空列表
- [x] `formatEntryAsText` 输出包含时间戳、类型名、表达式、结果
- [x] `formatEntriesAsText` 输出包含多条记录与序号
- [x] `test/share_service_test.dart` 全部通过

## 公式识别页面
- [x] `lib/ui/formula/formula_recognition_page.dart` 实现 StatefulWidget
- [x] 顶部 TextField 供粘贴 LaTeX
- [x] 示例公式按钮列表（Wrap 布局）
- [x] 中部 `MathRenderer.buildWidget` 渲染预览
- [x] 下部 SelectableText 显示转换后的表达式
- [x] "送入计算器"按钮通过 `Navigator.pop(context, expression)` 返回
- [x] 错误状态用 SnackBar 提示

## 自然语言查询页面
- [x] `lib/ui/ai/nl_query_page.dart` 实现 StatefulWidget
- [x] 顶部输入框 + "执行"按钮
- [x] 示例查询按钮（Wrap 布局）
- [x] 中部展示 operation、data/expression
- [x] 下部展示执行结果（Key-value 形式）
- [x] "保存到历史"按钮调用 `HistoryStore.add`
- [x] 错误状态用 SnackBar 提示

## 分享对话框
- [x] `lib/ui/share/share_dialog.dart` 实现 `static Future<void> show(BuildContext, List<HistoryEntry>)`
- [x] 使用 Dialog + DefaultTabController(length: 3) + TabBar
- [x] 文本 Tab：SelectableText + "复制全部"按钮（Clipboard.setData）
- [x] 分享码 Tab：SelectableText 展示 base64 + "复制分享码"按钮
- [x] 解码 Tab：TextField + "解码预览" + "导入到我的历史"按钮
- [x] 空列表时文本/分享码 Tab 显示提示
- [x] 所有 await 后使用 context 前加 `if (!mounted) return;`

## 计算器页面集成
- [x] `lib/ui/calculator/calculator_page.dart` AppBar 菜单新增 3 项
- [x] 菜单项：公式识别（Icons.camera_alt）、自然语言（Icons.record_voice_over）、协作分享（Icons.share）
- [x] 点击"公式识别"跳转 `FormulaRecognitionPage`，接收返回的表达式填入显示区
- [x] 点击"自然语言"跳转 `NlQueryPage`
- [x] 点击"协作分享"调用 `ShareDialog.show`
- [x] 保留现有 P0/P1 功能不变

## 历史页面集成
- [x] `lib/ui/history/history_page.dart` AppBar 新增"分享"按钮
- [x] 按钮位置在"生成报告"与"清空"之间
- [x] AppBar 按钮顺序：PDF、图片、CSV、报告、分享、清空
- [x] 空历史时提示 SnackBar

## 编译验收
- [x] `flutter analyze` 输出 0 issues
- [x] `flutter test` 全部通过（原有 306 + 新增）
- [x] `flutter build apk --debug` 成功生成 APK
